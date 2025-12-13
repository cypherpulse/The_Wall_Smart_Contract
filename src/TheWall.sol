// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// Imports
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";
import "@openzeppelin/contracts-upgradeable/utils/PausableUpgradeable.sol";

// Errors
error InsufficientReputation();
error AlreadyVoted();
error PostNotFound();
error ReplyNotFound();
error InvalidContent();
error NotAuthorized();
error ContractPaused();

// Interfaces
interface ITheWall {
    enum Category {
        General,      // 0
        Loneliness,   // 1
        Career,       // 2
        Anxiety,      // 3
        Relationships,// 4
        Identity,     // 5
        Loss          // 6
    }

    enum PostStatus {
        Active,       // 0
        Hidden,       // 1
        Deleted,      // 2
        Pinned        // 3
    }

    struct Post {
        uint256 id;
        address author;
        bytes32 contentHash;
        Category category;
        uint256 timestamp;
        uint256 replyCount;
        uint256 upvotes;
        uint256 downvotes;
        PostStatus status;
        uint256 parentId;
        uint256 reputation;
        bool isAnonymous;
    }

    struct Reply {
        uint256 id;
        uint256 postId;
        address author;
        bytes32 contentHash;
        uint256 timestamp;
        uint256 upvotes;
        uint256 downvotes;
        PostStatus status;
        uint256 reputation;
        bool isAnonymous;
    }

    function createPost(bytes32 contentHash, Category category, bool isAnonymous) external returns (uint256);
    function createReply(uint256 postId, bytes32 contentHash, bool isAnonymous) external returns (uint256);
    function upvotePost(uint256 postId) external;
    function downvotePost(uint256 postId) external;
    function upvoteReply(uint256 replyId) external;
    function downvoteReply(uint256 replyId) external;
    function moderatePost(uint256 postId, PostStatus newStatus) external;
    function moderateReply(uint256 replyId, PostStatus newStatus) external;
    function getPost(uint256 postId) external view returns (Post memory);
    function getPosts(Category category, uint256 offset, uint256 limit) external view returns (Post[] memory);
    function getReplies(uint256 postId, uint256 offset, uint256 limit) external view returns (Reply[] memory);
    function getUserReputation(address user) external view returns (uint256);
    function setUserReputation(address user, uint256 reputation) external;
    function batchSetReputation(address[] calldata users, uint256[] calldata reputations) external;
}

// Libraries (none additional needed)

// Contract
contract TheWall is
    Initializable,
    UUPSUpgradeable,
    AccessControlUpgradeable,
    PausableUpgradeable,
    ITheWall
{
    // Type declarations
    struct Vote {
        bool hasVoted;
        bool isUpvote;
        uint256 timestamp;
        uint256 weight;
    }

    // State variables
    bytes32 public constant MODERATOR_ROLE = keccak256("MODERATOR_ROLE");
    bytes32 public constant GOVERNOR_ROLE = keccak256("GOVERNOR_ROLE");

    mapping(uint256 => Post) public posts;
    mapping(uint256 => Reply[]) public postReplies;
    mapping(address => uint256[]) public userPosts;
    mapping(address => uint256[]) public userReplies;
    mapping(uint256 => mapping(address => Vote)) public postVotes;
    mapping(uint256 => mapping(uint256 => mapping(address => Vote))) public replyVotes;
    mapping(Category => uint256[]) public categoryPosts;
    mapping(address => uint256) public userReputation;
    mapping(bytes32 => bool) public contentExists;

    uint256 public postCount;
    uint256 public replyCount;

    uint256 public constant MIN_REPUTATION_TO_POST = 1;
    uint256 public constant MIN_REPUTATION_TO_REPLY = 1;
    uint256 public constant MIN_REPUTATION_TO_MODERATE = 100;

    // Events
    event PostCreated(
        uint256 indexed postId,
        address indexed author,
        bytes32 contentHash,
        Category category,
        uint256 timestamp
    );
    event ReplyCreated(
        uint256 indexed replyId,
        uint256 indexed postId,
        address indexed author,
        bytes32 contentHash,
        uint256 timestamp
    );
    event VoteCast(
        uint256 indexed targetId,
        address indexed voter,
        bool indexed isUpvote,
        uint256 weight
    );
    event PostModerated(
        uint256 indexed postId,
        PostStatus newStatus,
        address moderator
    );
    event ReputationUpdated(address indexed user, uint256 newReputation);

    // Modifiers
    modifier canPost() {
        // Give initial reputation to new users
        if (userReputation[msg.sender] == 0) {
            userReputation[msg.sender] = 1;
            emit ReputationUpdated(msg.sender, 1);
        }
        if (userReputation[msg.sender] < MIN_REPUTATION_TO_POST) {
            revert InsufficientReputation();
        }
        _;
    }

    modifier canReply() {
        // Give initial reputation to new users
        if (userReputation[msg.sender] == 0) {
            userReputation[msg.sender] = 1;
            emit ReputationUpdated(msg.sender, 1);
        }
        if (userReputation[msg.sender] < MIN_REPUTATION_TO_REPLY) {
            revert InsufficientReputation();
        }
        _;
    }

    modifier onlyModerator() {
        if (!hasRole(MODERATOR_ROLE, msg.sender)) {
            revert NotAuthorized();
        }
        _;
    }

    modifier onlyGovernor() {
        if (!hasRole(GOVERNOR_ROLE, msg.sender)) {
            revert NotAuthorized();
        }
        _;
    }

    modifier whenNotPausedCustom() {
        if (paused()) {
            revert ContractPaused();
        }
        _;
    }

    modifier validContent(bytes32 contentHash) {
        if (contentHash == bytes32(0)) {
            revert InvalidContent();
        }
        if (contentExists[contentHash]) {
            revert InvalidContent();
        }
        _;
    }

    // Constructor (initializer for upgradeable)
    function initialize() public initializer {
        __AccessControl_init();
        __Pausable_init();

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MODERATOR_ROLE, msg.sender);
        _grantRole(GOVERNOR_ROLE, msg.sender);

        postCount = 0;
        replyCount = 0;
    }

    // Receive function (none)

    // Fallback function (none)

    // External functions
    function createPost(
        bytes32 contentHash,
        Category category,
        bool isAnonymous
    ) external canPost whenNotPausedCustom validContent(contentHash) returns (uint256) {
        postCount++;
        uint256 postId = postCount;

        posts[postId] = Post({
            id: postId,
            author: isAnonymous ? address(0) : msg.sender,
            contentHash: contentHash,
            category: category,
            timestamp: block.timestamp,
            replyCount: 0,
            upvotes: 0,
            downvotes: 0,
            status: PostStatus.Active,
            parentId: 0,
            reputation: userReputation[msg.sender],
            isAnonymous: isAnonymous
        });

        contentExists[contentHash] = true;
        userPosts[msg.sender].push(postId);
        categoryPosts[category].push(postId);

        emit PostCreated(postId, msg.sender, contentHash, category, block.timestamp);

        return postId;
    }

    function createReply(
        uint256 postId,
        bytes32 contentHash,
        bool isAnonymous
    ) external canReply whenNotPausedCustom validContent(contentHash) returns (uint256) {
        if (posts[postId].id == 0) {
            revert PostNotFound();
        }

        replyCount++;
        uint256 replyId = replyCount;

        Reply memory newReply = Reply({
            id: replyId,
            postId: postId,
            author: isAnonymous ? address(0) : msg.sender,
            contentHash: contentHash,
            timestamp: block.timestamp,
            upvotes: 0,
            downvotes: 0,
            status: PostStatus.Active,
            reputation: userReputation[msg.sender],
            isAnonymous: isAnonymous
        });

        postReplies[postId].push(newReply);
        posts[postId].replyCount++;
        contentExists[contentHash] = true;
        userReplies[msg.sender].push(replyId);

        emit ReplyCreated(replyId, postId, msg.sender, contentHash, block.timestamp);

        return replyId;
    }

    function upvotePost(uint256 postId) external whenNotPausedCustom {
        _voteOnPost(postId, true);
    }

    function downvotePost(uint256 postId) external whenNotPausedCustom {
        _voteOnPost(postId, false);
    }

    function upvoteReply(uint256 replyId) external whenNotPausedCustom {
        _voteOnReply(replyId, true);
    }

    function downvoteReply(uint256 replyId) external whenNotPausedCustom {
        _voteOnReply(replyId, false);
    }

    function moderatePost(uint256 postId, PostStatus newStatus) external onlyModerator {
        if (posts[postId].id == 0) {
            revert PostNotFound();
        }
        posts[postId].status = newStatus;
        emit PostModerated(postId, newStatus, msg.sender);
    }

    function moderateReply(uint256 replyId, PostStatus newStatus) external onlyModerator {
        bool found = false;
        for (uint256 p = 1; p <= postCount && !found; p++) {
            for (uint256 i = 0; i < postReplies[p].length && !found; i++) {
                if (postReplies[p][i].id == replyId) {
                    postReplies[p][i].status = newStatus;
                    found = true;
                }
            }
        }
        if (!found) {
            revert ReplyNotFound();
        }
    }

    // Public functions (none additional)

    // Internal functions
    function _voteOnPost(uint256 postId, bool isUpvote) internal {
        if (posts[postId].id == 0) {
            revert PostNotFound();
        }
        if (postVotes[postId][msg.sender].hasVoted) {
            revert AlreadyVoted();
        }

        uint256 weight = userReputation[msg.sender] > 0 ? userReputation[msg.sender] : 1;
        postVotes[postId][msg.sender] = Vote({
            hasVoted: true,
            isUpvote: isUpvote,
            timestamp: block.timestamp,
            weight: weight
        });

        if (isUpvote) {
            posts[postId].upvotes += weight;
        } else {
            posts[postId].downvotes += weight;
        }

        emit VoteCast(postId, msg.sender, isUpvote, weight);
    }

    function _voteOnReply(uint256 replyId, bool isUpvote) internal {
        // Find the reply and post
        bool found = false;
        uint256 postId;
        for (uint256 p = 1; p <= postCount; p++) {
            for (uint256 i = 0; i < postReplies[p].length; i++) {
                if (postReplies[p][i].id == replyId) {
                    postId = p;
                    found = true;
                    break;
                }
            }
            if (found) break;
        }
        if (!found) {
            revert ReplyNotFound();
        }

        if (replyVotes[postId][replyId][msg.sender].hasVoted) {
            revert AlreadyVoted();
        }

        uint256 weight = userReputation[msg.sender] > 0 ? userReputation[msg.sender] : 1;
        replyVotes[postId][replyId][msg.sender] = Vote({
            hasVoted: true,
            isUpvote: isUpvote,
            timestamp: block.timestamp,
            weight: weight
        });

        if (isUpvote) {
            postReplies[postId][replyId - 1].upvotes += weight; // Adjust index
        } else {
            postReplies[postId][replyId - 1].downvotes += weight;
        }

        emit VoteCast(replyId, msg.sender, isUpvote, weight);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyGovernor {}

    // Private functions (none)

    // View & pure functions
    function getPost(uint256 postId) external view returns (Post memory) {
        if (posts[postId].id == 0) {
            revert PostNotFound();
        }
        return posts[postId];
    }

    function getPosts(
        Category category,
        uint256 offset,
        uint256 limit
    ) external view returns (Post[] memory) {
        uint256[] memory postIds = categoryPosts[category];
        uint256 totalPosts = postIds.length;

        if (offset >= totalPosts) return new Post[](0);

        uint256 endIndex = offset + limit;
        if (endIndex > totalPosts) endIndex = totalPosts;

        uint256 resultLength = endIndex - offset;
        Post[] memory result = new Post[](resultLength);

        for (uint256 i = 0; i < resultLength; i++) {
            result[i] = posts[postIds[offset + i]];
        }

        return result;
    }

    function getReplies(
        uint256 postId,
        uint256 offset,
        uint256 limit
    ) external view returns (Reply[] memory) {
        Reply[] memory allReplies = postReplies[postId];
        uint256 totalReplies = allReplies.length;

        if (offset >= totalReplies) return new Reply[](0);

        uint256 endIndex = offset + limit;
        if (endIndex > totalReplies) endIndex = totalReplies;

        uint256 resultLength = endIndex - offset;
        Reply[] memory result = new Reply[](resultLength);

        for (uint256 i = 0; i < resultLength; i++) {
            result[i] = allReplies[offset + i];
        }

        return result;
    }

    function getUserReputation(address user) external view returns (uint256) {
        return userReputation[user];
    }

    // Admin functions
    function setUserReputation(address user, uint256 reputation) external onlyGovernor {
        userReputation[user] = reputation;
        emit ReputationUpdated(user, reputation);
    }

    function batchSetReputation(address[] calldata users, uint256[] calldata reputations) external onlyGovernor {
        require(users.length == reputations.length, "Arrays length mismatch");
        for (uint256 i = 0; i < users.length; i++) {
            userReputation[users[i]] = reputations[i];
            emit ReputationUpdated(users[i], reputations[i]);
        }
    }

    function version() external pure returns (string memory) {
        return "1.0.2";
    }
}
