// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {Upgrades} from "openzeppelin-foundry-upgrades/Upgrades.sol";
import {TheWall, ITheWall} from "../src/TheWall.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract TheWallTest is Test {
    TheWall public theWall;
    address public deployer;
    address public user1;
    address public user2;
    address public moderator;
    address public governor;

    bytes32 constant TEST_CONTENT_HASH = keccak256("Test content");
    bytes32 constant TEST_REPLY_HASH = keccak256("Test reply");

    // Errors
    error InsufficientReputation();
    error AlreadyVoted();
    error PostNotFound();
    error ReplyNotFound();
    error InvalidContent();
    error NotAuthorized();
    error ContractPaused();

    function setUp() public {
        deployer = address(this);
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        moderator = makeAddr("moderator");
        governor = makeAddr("governor");

        // Deploy implementation
        TheWall implementation = new TheWall();

        // Deploy proxy
        bytes memory initData = abi.encodeCall(TheWall.initialize, ());
        address proxy = address(new ERC1967Proxy(address(implementation), initData));

        theWall = TheWall(proxy);

        // Setup roles
        theWall.grantRole(theWall.MODERATOR_ROLE(), moderator);
        theWall.grantRole(theWall.GOVERNOR_ROLE(), governor);

        // Give users some reputation
        vm.prank(deployer);
        theWall.grantRole(theWall.DEFAULT_ADMIN_ROLE(), deployer);
        // Note: In real scenario, reputation is earned through activity
        // For testing, we'll manipulate storage directly
        vm.store(address(theWall), keccak256(abi.encode(user1, uint256(9))), bytes32(uint256(10))); // userReputation[user1] = 10
        vm.store(address(theWall), keccak256(abi.encode(user2, uint256(9))), bytes32(uint256(10))); // userReputation[user2] = 10
    }

    function test_Initialization() public {
        assertEq(theWall.postCount(), 0);
        assertEq(theWall.replyCount(), 0);
        assertTrue(theWall.hasRole(theWall.DEFAULT_ADMIN_ROLE(), deployer));
        assertTrue(theWall.hasRole(theWall.MODERATOR_ROLE(), deployer));
        assertTrue(theWall.hasRole(theWall.GOVERNOR_ROLE(), deployer));
    }

    function test_CreatePost_Success() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        assertEq(postId, 1);
        assertEq(theWall.postCount(), 1);

        TheWall.Post memory post = theWall.getPost(postId);
        assertEq(post.id, 1);
        assertEq(post.author, user1);
        assertEq(post.contentHash, TEST_CONTENT_HASH);
        assertEq(uint256(post.category), uint256(ITheWall.Category.General));
        assertEq(uint256(post.status), uint256(ITheWall.PostStatus.Active));
        assertFalse(post.isAnonymous);
    }

    function test_CreatePost_Anonymous() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.Loneliness, true);

        TheWall.Post memory post = theWall.getPost(postId);
        assertEq(post.author, address(0));
        assertTrue(post.isAnonymous);
    }

    function test_CreatePost_InsufficientReputation() public {
        address lowRepUser = makeAddr("lowRep");
        vm.prank(lowRepUser);
        vm.expectRevert(InsufficientReputation.selector);
        theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);
    }

    function test_CreatePost_InvalidContent() public {
        vm.prank(user1);
        vm.expectRevert(InvalidContent.selector);
        theWall.createPost(bytes32(0), ITheWall.Category.General, false);
    }

    function test_CreatePost_DuplicateContent() public {
        vm.prank(user1);
        theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        vm.expectRevert(InvalidContent.selector);
        theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);
    }

    function test_CreateReply_Success() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        uint256 replyId = theWall.createReply(postId, TEST_REPLY_HASH, false);

        assertEq(replyId, 1);
        assertEq(theWall.replyCount(), 1);

        TheWall.Reply[] memory replies = theWall.getReplies(postId, 0, 10);
        assertEq(replies.length, 1);
        assertEq(replies[0].id, 1);
        assertEq(replies[0].postId, postId);
        assertEq(replies[0].author, user2);
        assertEq(replies[0].contentHash, TEST_REPLY_HASH);
        assertEq(uint256(replies[0].status), uint256(ITheWall.PostStatus.Active));
        assertFalse(replies[0].isAnonymous);
    }

    function test_CreateReply_PostNotFound() public {
        vm.prank(user1);
        vm.expectRevert(PostNotFound.selector);
        theWall.createReply(999, TEST_REPLY_HASH, false);
    }

    function test_UpvotePost() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        theWall.upvotePost(postId);

        TheWall.Post memory post = theWall.getPost(postId);
        assertEq(post.upvotes, 10); // user2 has 10 reputation
    }

    function test_DownvotePost() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        theWall.downvotePost(postId);

        TheWall.Post memory post = theWall.getPost(postId);
        assertEq(post.downvotes, 10);
    }

    function test_VoteTwice_Revert() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.startPrank(user2);
        theWall.upvotePost(postId);
        vm.expectRevert(AlreadyVoted.selector);
        theWall.downvotePost(postId);
        vm.stopPrank();
    }

    function test_UpvoteReply() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user1);
        uint256 replyId = theWall.createReply(postId, TEST_REPLY_HASH, false);

        vm.prank(user2);
        theWall.upvoteReply(replyId);

        TheWall.Reply[] memory replies = theWall.getReplies(postId, 0, 10);
        assertEq(replies[0].upvotes, 10);
    }

    function test_ModeratePost() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(moderator);
        theWall.moderatePost(postId, ITheWall.PostStatus.Hidden);

        TheWall.Post memory post = theWall.getPost(postId);
        assertEq(uint256(post.status), uint256(ITheWall.PostStatus.Hidden));
    }

    function test_ModeratePost_Unauthorized() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        vm.expectRevert(NotAuthorized.selector);
        theWall.moderatePost(postId, ITheWall.PostStatus.Hidden);
    }

    function test_ModerateReply() public {
        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        uint256 replyId = theWall.createReply(postId, TEST_REPLY_HASH, false);

        vm.prank(moderator);
        theWall.moderateReply(replyId, ITheWall.PostStatus.Deleted);

        TheWall.Reply[] memory replies = theWall.getReplies(postId, 0, 10);
        assertEq(uint256(replies[0].status), uint256(ITheWall.PostStatus.Deleted));
    }

    function test_GetPosts_ByCategory() public {
        vm.prank(user1);
        theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(user2);
        theWall.createPost(keccak256("Another post"), ITheWall.Category.Loneliness, false);

        TheWall.Post[] memory generalPosts = theWall.getPosts(ITheWall.Category.General, 0, 10);
        assertEq(generalPosts.length, 1);

        TheWall.Post[] memory lonelinessPosts = theWall.getPosts(ITheWall.Category.Loneliness, 0, 10);
        assertEq(lonelinessPosts.length, 1);
    }

    function test_GetUserReputation() public {
        assertEq(theWall.getUserReputation(user1), 10);
        assertEq(theWall.getUserReputation(user2), 10);
    }

    function test_Pause_Unpause() public {
        vm.prank(deployer);
        (bool success,) = address(theWall).call(abi.encodeWithSignature("pause()"));
        require(success, "Pause failed");

        vm.prank(user1);
        vm.expectRevert(ContractPaused.selector);
        theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);

        vm.prank(deployer);
        (success,) = address(theWall).call(abi.encodeWithSignature("unpause()"));
        require(success, "Unpause failed");

        vm.prank(user1);
        uint256 postId = theWall.createPost(TEST_CONTENT_HASH, ITheWall.Category.General, false);
        assertEq(postId, 1);
    }

    function test_Version() public {
        assertEq(theWall.version(), "1.0.0");
    }
}
