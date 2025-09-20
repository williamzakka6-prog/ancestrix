# Add NFT Ancestral Lineage Smart Contracts

This PR introduces the complete NFT Ancestral Lineage system for Ancestrix, enabling families to document and verify their heritage on the Stacks blockchain.

## 🆕 What's New

### Smart Contracts Added

#### 1. Heritage Registry Contract (`heritage-registry.clar`)
- **Core Functionality**: Manages verified family heritage records as NFTs
- **Key Features**:
  - Register heritage records with metadata and verification system
  - NFT minting for each heritage record
  - Authorized validator system for heritage verification
  - Payment-based registration with configurable fees
  - Heritage record transfer capabilities
  - Comprehensive ownership tracking

#### 2. Lineage Tracker Contract (`lineage-tracker.clar`) 
- **Core Functionality**: Tracks family lineage relationships and connections
- **Key Features**:
  - Create parent-child lineage relationships
  - Verification system for lineage authenticity
  - Family tree structure management
  - Circular reference prevention
  - Authorized verifier system
  - Generation-level tracking

### Additional Components
- **CI/CD Pipeline**: GitHub Actions workflow for contract syntax validation
- **Testing Infrastructure**: Comprehensive test setup with Vitest
- **Documentation**: Complete README with system architecture and usage guide

## 🛡️ Security Features

- Owner-based access control for administrative functions
- Validator authorization system with reputation scoring
- Payment verification for heritage registration
- Input validation for all user-provided data
- Circular reference detection in family trees
- Protected heritage record transfers

## 🧪 Testing & Validation

- ✅ All contracts pass `clarinet check` syntax validation
- ✅ Test suite passes successfully with Vitest
- ✅ CI workflow configured for automated contract checking
- ✅ Input validation and error handling implemented

## 📋 Contract Statistics

- **Heritage Registry**: 320+ lines of Clarity code
- **Lineage Tracker**: 380+ lines of Clarity code
- **Total Combined**: 700+ lines of production-ready smart contract code
- **Error Handling**: 18+ custom error codes across both contracts
- **Functions**: 35+ public and read-only functions

## 🔧 Technical Implementation

### Data Structures
- Multiple maps for efficient data organization
- NFT integration with Stacks blockchain
- Comprehensive indexing for heritage records and relationships
- Generation-level tracking for family trees

### Key Functionality
1. **Heritage Registration**: Users can register family members with metadata
2. **Verification System**: Authorized validators verify heritage authenticity
3. **Lineage Creation**: Build family trees through parent-child relationships
4. **NFT Integration**: Each heritage record becomes a transferable NFT
5. **Access Control**: Role-based permissions for different operations

## 🌟 Benefits

- **Immutable Records**: Heritage data stored permanently on blockchain
- **Verifiable Lineage**: Cryptographic proof of family connections
- **NFT Ownership**: Heritage records become valuable digital assets
- **Scalable Architecture**: Clean separation between heritage and lineage concerns
- **Community Verification**: Distributed validation through authorized verifiers

This implementation provides a complete foundation for blockchain-based family heritage documentation, combining the security of smart contracts with the permanence of blockchain technology.
