# Ancestrix - NFT Ancestral Lineage Contracts 🗂️

Ancestrix is a blockchain-based system for documenting and verifying family heritage through NFTs on the Stacks blockchain. This project enables families to create immutable records of their ancestral lineage, complete with verification mechanisms and lineage tracking.

## Overview

Ancestrix consists of two main smart contracts that work together to create a comprehensive family heritage documentation system:

### 1. Heritage Registry Contract
- **Core Functionality**: Manages verified family heritage records
- **Key Features**:
  - Register family heritage records with metadata
  - Verify heritage authenticity through authorized validators
  - Track heritage verification status
  - Maintain heritage record ownership

### 2. Lineage Tracker Contract
- **Core Functionality**: Tracks family lineage relationships and connections
- **Key Features**:
  - Create parent-child lineage relationships
  - Maintain family tree structures
  - Query ancestral connections
  - Validate lineage authenticity

## System Architecture

The Ancestrix system employs a dual-contract architecture to separate concerns:

- **Heritage Registry**: Focuses on individual heritage records and their verification
- **Lineage Tracker**: Manages the relationships between heritage records to form family trees

This separation ensures scalability and maintainability while providing comprehensive family heritage documentation.

## Key Features

### 🔐 Verified Heritage Records
- Each heritage record is cryptographically secured on the blockchain
- Verification system with authorized validators
- Immutable heritage documentation

### 🌳 Family Tree Management
- Track parent-child relationships
- Build comprehensive family lineages
- Query ancestral connections across generations

### 📋 Heritage Metadata
- Store detailed heritage information
- Support for multimedia references
- Flexible metadata schema

### 🛡️ Security & Authentication
- Owner-based access control
- Validator authorization system
- Secure lineage verification

## Contract Structure

```
contracts/
├── heritage-registry.clar      # Heritage record management
└── lineage-tracker.clar        # Family lineage tracking
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js for testing
- Stacks blockchain development environment

### Installation

1. Clone the repository
2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### Registering Heritage Records
Heritage records can be registered through the Heritage Registry contract with metadata about family heritage, verification status, and ownership information.

### Creating Lineage Connections
Family relationships are established through the Lineage Tracker contract, creating verifiable connections between heritage records.

### Verification Process
Authorized validators can verify the authenticity of heritage records and lineage connections, ensuring the integrity of family documentation.

## Development

This project uses Clarinet for smart contract development and testing. The contracts are written in Clarity, Stacks' native smart contract language.

### Contract Testing
Tests are implemented to ensure contract functionality and security. Run the test suite to verify all features work as expected.

### Deployment
Contracts can be deployed to Stacks testnet and mainnet using Clarinet's deployment tools.

## Contributing

We welcome contributions to improve the Ancestrix system. Please ensure all contributions include proper tests and documentation.

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please create an issue in the project repository.

---

**Ancestrix - Preserving Family Heritage on the Blockchain** 🗂️
