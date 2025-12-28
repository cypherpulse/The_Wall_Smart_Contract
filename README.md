# The Wall - Decentralized Social Platform

[![Solidity](https://img.shields.io/badge/Solidity-^0.8.19-blue.svg)](https://soliditylang.org/)
[![Foundry](https://img.shields.io/badge/Built%20with-Foundry-FF6933.svg)](https://getfoundry.sh/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![OpenZeppelin](https://img.shields.io/badge/OpenZeppelin-5.0.0-green.svg)](https://openzeppelin.com/)

A secure, upgradeable decentralized social platform built on Base, where anyone can post their thoughts anonymously and engage in community discussions through threaded replies and reputation-based voting.

## 📋 Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Architecture](#architecture)
- [Smart Contract Interface](#smart-contract-interface)
- [Installation & Setup](#installation--setup)
- [Deployment](#deployment)
- [Testing](#testing)
- [Security](#security)
- [API Reference](#api-reference)
- [Contributing](#contributing)
- [License](#license)
- [Support](#support)

## 🌟 Overview

The Wall is a decentralized social platform built on Base where anyone can post their thoughts anonymously and others can reply. It provides a censorship-resistant space for community discussions, featuring threaded conversations, reputation-based voting, and community moderation.

### Core Principles

- **Decentralization**: No central authority can censor or control content
- **Privacy**: Optional anonymity for users
- **Community Governance**: Reputation-based moderation and voting
- **Upgradeability**: UUPS proxy pattern for seamless contract upgrades
- **Security**: Comprehensive access controls and input validation

## ✨ Key Features

### 📝 Anonymous Posting
- Users can post anonymously or with their identity
- Content is stored as IPFS hashes for efficiency
- Category-based organization (General, Loneliness, Career, etc.)

### 🗨️ Threaded Discussions
- Hierarchical reply system
- Unlimited nesting depth
- Reply voting and moderation

### 🏆 Reputation System
- Earn reputation through community participation
- Reputation-weighted voting
- Minimum reputation requirements for actions

### 👮 Community Moderation
- Role-based access control (Admin, Moderator, Governor)
- Content moderation (hide, delete, pin posts)
- Emergency pause functionality

### 🔄 Upgradeable Architecture
- UUPS proxy pattern for seamless upgrades
- Storage layout validation
- Governor-controlled upgrade process

## 🏗️ Architecture

### Smart Contract Structure

```
TheWall (UUPS Upgradeable)
├── Core Functionality
│   ├── Post Management
│   ├── Reply System
│   ├── Voting Mechanism
│   └── Reputation System
├── Access Control
│   ├── Role-Based Permissions
│   └── Emergency Controls
└── Security Features
    ├── Input Validation
    ├── Reentrancy Protection
    └── Gas Optimization
```

### Technology Stack

- **Language**: Solidity ^0.8.19
- **Framework**: Foundry
- **Libraries**: OpenZeppelin Contracts Upgradeable
- **Network**: Base (Sepolia Testnet & Mainnet)
- **Proxy Pattern**: UUPS (Universal Upgradeable Proxy Standard)

## � Diagrams

### Contract Design

```mermaid
classDiagram
    class TheWall {
        +createPost(bytes32 contentHash, Category category, bool isAnonymous) uint256
        +createReply(uint256 postId, bytes32 contentHash, bool isAnonymous) uint256
        +upvotePost(uint256 postId)
        +downvotePost(uint256 postId)
        +upvoteReply(uint256 replyId)
        +downvoteReply(uint256 replyId)
        +moderatePost(uint256 postId, PostStatus newStatus)
        +moderateReply(uint256 replyId, PostStatus newStatus)
        +getPost(uint256 postId) Post
        +getPosts(Category category, uint256 offset, uint256 limit) Post[]
        +getReplies(uint256 postId, uint256 offset, uint256 limit) Reply[]
        +getUserReputation(address user) uint256
    }
    class AccessControlUpgradeable {
        +grantRole(bytes32 role, address account)
        +revokeRole(bytes32 role, address account)
        +hasRole(bytes32 role, address account) bool
    }
    class UUPSUpgradeable {
        +upgradeTo(address newImplementation)
        +upgradeToAndCall(address newImplementation, bytes data)
    }
    TheWall --> AccessControlUpgradeable : inherits
    TheWall --> UUPSUpgradeable : inherits
```

### System Flow

```mermaid
flowchart TD
    A[User Connects Wallet] --> B[Select Category]
    B --> C[Create Anonymous Post]
    C --> D[Post Stored on Base Blockchain]
    D --> E[Community Views Post]
    E --> F[User Creates Reply]
    F --> G[Reply Linked to Post]
    G --> H[Users Vote on Post/Reply]
    H --> I[Reputation Updated]
    I --> J[Moderators Review Content]
    J --> K[Content Moderated if Needed]
    K --> L[Threaded Discussion Continues]
```

## �🔌 Smart Contract Interface

### Core Functions

#### Posting
```solidity
function createPost(bytes32 contentHash, Category category, bool isAnonymous) external returns (uint256)
function createReply(uint256 postId, bytes32 contentHash, bool isAnonymous) external returns (uint256)
```

#### Voting
```solidity
function upvotePost(uint256 postId) external
function downvotePost(uint256 postId) external
function upvoteReply(uint256 replyId) external
function downvoteReply(uint256 replyId) external
```

#### Moderation
```solidity
function moderatePost(uint256 postId, PostStatus newStatus) external
function moderateReply(uint256 replyId, PostStatus newStatus) external
```

#### Queries
```solidity
function getPost(uint256 postId) external view returns (Post memory)
function getPosts(Category category, uint256 offset, uint256 limit) external view returns (Post[] memory)
function getReplies(uint256 postId, uint256 offset, uint256 limit) external view returns (Reply[] memory)
function getUserReputation(address user) external view returns (uint256)
```

## 🚀 Installation & Setup

### Prerequisites

- [Foundry](https://getfoundry.sh/) (latest version)
- [Node.js](https://nodejs.org/) (v16+)
- [Git](https://git-scm.com/)

### Clone Repository

```bash
git clone https://github.com/your-org/the-wall-contract.git
cd the-wall-contract
```

### Install Dependencies

```bash
forge install
npm install
```

### Environment Setup

Create a `.env` file with your configuration:

```env
# Private key for deployment (never commit to version control)
PRIVATE_KEY=your_private_key_here

# RPC URLs
BASE_SEPOLIA_RPC=https://sepolia.base.org
BASE_MAINNET_RPC=https://mainnet.base.org

# API Keys
BASESCAN_API_KEY=your_basescan_api_key
```

### Build Contracts

```bash
forge build
```

## 📦 Deployment

### Local Development

Start a local Anvil node:

```bash
anvil
```

Deploy to local network:

```bash
forge script script/DeployTheWall.s.sol --rpc-url http://localhost:8545 --private-key $PRIVATE_KEY --broadcast
```

### Testnet Deployment (Base Sepolia)

```bash
forge script script/DeployTheWall.s.sol --rpc-url $BASE_SEPOLIA_RPC --private-key $PRIVATE_KEY --broadcast --verify
```

### Mainnet Deployment (Base)

```bash
forge script script/DeployTheWall.s.sol --rpc-url $BASE_MAINNET_RPC --private-key $PRIVATE_KEY --broadcast --verify
```

### Contract Addresses

| Network | Proxy Address | Implementation | Deployment Date |
|---------|---------------|----------------|-----------------|
| Base Sepolia | `0x...` | `0x...` | YYYY-MM-DD |
| Base Mainnet | `0x...` | `0x...` | YYYY-MM-DD |

## 🧪 Testing

### Run Full Test Suite

```bash
forge test
```

### Run Specific Tests

```bash
forge test --match-test test_CreatePost_Success
```

### Test Coverage

```bash
forge coverage
```

### Gas Usage Analysis

```bash
forge snapshot
```

## 🔒 Security

### Security Measures

- **Access Control**: Role-based permissions with OpenZeppelin AccessControl
- **Input Validation**: Comprehensive checks for all user inputs
- **Reentrancy Protection**: OpenZeppelin ReentrancyGuard
- **Upgrade Safety**: UUPS proxy with storage layout validation
- **Emergency Controls**: Circuit breaker pattern with pause functionality

### Audit Status

- [ ] External Security Audit (Planned)
- [x] Internal Code Review
- [x] Automated Testing
- [x] Gas Optimization

### Known Limitations

- Content is stored as hashes; actual content must be managed off-chain
- Reputation system requires community participation to be effective
- Gas costs scale with content volume

## 📚 API Reference

### Data Structures

#### Post
```solidity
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
```

#### Reply
```solidity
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
```

#### Enums
```solidity
enum Category { General, Loneliness, Career, Anxiety, Relationships, Identity, Loss }
enum PostStatus { Active, Hidden, Deleted, Pinned }
```

### Events

```solidity
event PostCreated(uint256 indexed postId, address indexed author, bytes32 contentHash, Category category, uint256 timestamp);
event ReplyCreated(uint256 indexed replyId, uint256 indexed postId, address indexed author, bytes32 contentHash, uint256 timestamp);
event VoteCast(uint256 indexed targetId, address indexed voter, bool indexed isUpvote, uint256 weight);
event PostModerated(uint256 indexed postId, PostStatus newStatus, address moderator);
event ReputationUpdated(address indexed user, uint256 newReputation);
```

## 🤝 Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Workflow

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Make your changes and add tests
4. Run the test suite: `forge test`
5. Submit a pull request

### Code Standards

- Follow Solidity style guide
- Write comprehensive tests for new features
- Update documentation for API changes
- Ensure gas efficiency

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

### Documentation

- [Technical Documentation](./docs/)
- [API Reference](./docs/api.md)
- [Deployment Guide](./DEPLOYMENT.md)
- [Upgrade Guide](./HOWTOUPGRADE.md)

### Community

- [Discord](https://discord.gg/thewall)
- [Twitter](https://twitter.com/thewall_dapp)
- [GitHub Discussions](https://github.com/your-org/the-wall-contract/discussions)

### Bug Reports

Please report bugs via [GitHub Issues](https://github.com/your-org/the-wall-contract/issues) with:
- Detailed description
- Steps to reproduce
- Expected vs. actual behavior
- Environment details

### Security Issues

For security vulnerabilities, please email security@thewall.com instead of creating public issues.

---

**Built with ❤️ for the decentralized future**
