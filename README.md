# VeridiaCore

## Sovereign Identity & Trust Infrastructure

[![License](https://img.shields.io/badge/license-ISC-blue.svg)](LICENSE)
[![Clarity Version](https://img.shields.io/badge/clarity-v3-purple.svg)](https://docs.stacks.co/clarity)
[![Stacks](https://img.shields.io/badge/stacks-blockchain-orange.svg)](https://stacks.co)

VeridiaCore is a comprehensive decentralized identity management protocol built for the Stacks ecosystem, providing zero-knowledge proof verification, credential issuance, and reputation scoring with complete user sovereignty over digital credentials.

## 🚀 Features

### Core Identity Management

- **Self-Sovereign Identity Registration**: Users maintain complete control over their digital identity
- **Secure Account Recovery**: Optional recovery mechanisms through designated recovery addresses
- **Dynamic Status Tracking**: Real-time identity status monitoring (ACTIVE, RECOVERED)

### Zero-Knowledge Proof System

- **Privacy-Preserving Authentication**: Submit cryptographic proofs without revealing sensitive data
- **Tamper-Proof Verification**: Administrative verification of zero-knowledge proofs
- **Proof Data Integrity**: Comprehensive validation of proof submissions

### Verifiable Credentials

- **Tamper-Proof Issuance**: Cryptographically secure credential creation
- **Expiration Management**: Time-bound credentials with automatic expiry
- **Revocation Support**: Issuer-controlled credential revocation
- **Rich Metadata**: UTF-8 encoded metadata support up to 256 characters

### Dynamic Reputation System

- **Reputation Scoring**: Granular reputation management (0-1000 scale)
- **Overflow Protection**: Secure score calculations with bounds checking
- **Administrative Control**: Centralized reputation adjustments

## 🏗️ Architecture

### Data Structures

```clarity
;; Core Identity Registry
(define-map identities principal {
  hash: (buff 32),
  credentials: (list 10 principal),
  reputation-score: uint,
  recovery-address: (optional principal),
  last-updated: uint,
  status: (string-ascii 20)
})

;; Verifiable Credentials Store
(define-map credentials {issuer: principal, nonce: uint} {
  subject: principal,
  claim-hash: (buff 32),
  expiration: uint,
  revoked: bool,
  metadata: (string-utf8 256)
})

;; Zero-Knowledge Proof Registry
(define-map zero-knowledge-proofs (buff 32) {
  prover: principal,
  verified: bool,
  timestamp: uint,
  proof-data: (buff 1024)
})
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | `ERR-NOT-AUTHORIZED` | Unauthorized access attempt |
| 1001 | `ERR-ALREADY-REGISTERED` | Identity already exists |
| 1002 | `ERR-NOT-REGISTERED` | Identity not found |
| 1003 | `ERR-INVALID-PROOF` | Invalid zero-knowledge proof |
| 1004 | `ERR-INVALID-CREDENTIAL` | Invalid credential reference |
| 1005 | `ERR-EXPIRED-CREDENTIAL` | Credential has expired |
| 1006 | `ERR-REVOKED-CREDENTIAL` | Credential has been revoked |
| 1007 | `ERR-INVALID-SCORE` | Invalid reputation score |
| 1008 | `ERR-INVALID-INPUT` | Invalid input parameters |
| 1009 | `ERR-INVALID-EXPIRATION` | Invalid expiration time |
| 1010 | `ERR-INVALID-RECOVERY-ADDRESS` | Invalid recovery address |
| 1011 | `ERR-INVALID-PROOF-DATA` | Invalid proof data format |

## 📋 Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) v2.0+
- [Node.js](https://nodejs.org/) v18+
- [Stacks CLI](https://docs.stacks.co/stacks-cli) (optional)

## 🛠️ Installation

1. **Clone the repository**

   ```bash
   git clone https://github.com/esther-bodun/veridia-core.git
   cd veridia-core
   ```

2. **Install dependencies**

   ```bash
   npm install
   ```

3. **Verify installation**

   ```bash
   clarinet check
   ```

## 🧪 Testing

### Run Test Suite

```bash
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode for Development

```bash
npm run test:watch
```

### Manual Contract Verification

```bash
clarinet check
```

## 🚀 Usage

### Identity Registration

```clarity
;; Register a new sovereign identity
(contract-call? .veridia-core register-identity 
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  (some 'SP2RECOVERY123456789ABCDEF))
```

### Zero-Knowledge Proof Submission

```clarity
;; Submit a privacy-preserving proof
(contract-call? .veridia-core submit-proof
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
  0x789abcdef123456789abcdef123456789abcdef...)
```

### Credential Issuance

```clarity
;; Issue a verifiable credential
(contract-call? .veridia-core issue-credential
  'SP2SUBJECT123456789ABCDEF
  0xfedcba0987654321fedcba0987654321fedcba0987654321fedcba0987654321
  u1000000  ;; expiration block
  u"Educational Certificate - Computer Science Degree")
```

### Credential Verification

```clarity
;; Verify credential validity
(contract-call? .veridia-core verify-credential
  'SP2ISSUER123456789ABCDEF
  u42)  ;; credential nonce
```

## 📖 API Reference

### Public Functions

#### Identity Management

- `register-identity(identity-hash, recovery-addr)` - Register new identity
- `initiate-recovery(identity, new-hash)` - Recover compromised identity

#### Zero-Knowledge Proofs

- `submit-proof(proof-hash, proof-data)` - Submit ZK proof
- `verify-proof(proof-hash)` - Verify submitted proof (admin only)

#### Credentials

- `issue-credential(subject, claim-hash, expiration, metadata)` - Issue credential
- `revoke-credential(issuer, nonce)` - Revoke credential

#### Reputation System

- `update-reputation(subject, score-change)` - Update reputation (admin only)

#### Administration

- `set-admin(new-admin)` - Transfer admin privileges

### Read-Only Functions

- `get-identity(identity)` - Retrieve identity profile
- `get-credential(issuer, nonce)` - Get credential details
- `verify-credential(issuer, nonce)` - Check credential validity
- `get-proof(proof-hash)` - Retrieve proof data

## 🔧 Configuration

### Network Settings

The contract supports deployment across multiple Stacks networks:

- **Devnet**: Local development environment
- **Testnet**: Public testing network
- **Mainnet**: Production Bitcoin-secured network

Configuration files are located in the `settings/` directory.

### Constants

```clarity
;; Reputation bounds
MIN-REPUTATION-SCORE: u0
MAX-REPUTATION-SCORE: u1000

;; Security constraints
MIN-EXPIRATION-BLOCKS: u1
MAX-METADATA-LENGTH: u256
MINIMUM-PROOF-SIZE: u64
```

## 🔒 Security Considerations

### Access Control

- Administrative functions restricted to contract admin
- Recovery requires designated recovery address
- Credential revocation limited to original issuer

### Input Validation

- Comprehensive parameter validation on all public functions
- Hash non-nullity checks
- Expiration time validation
- Metadata length constraints

### Overflow Protection

- Safe arithmetic operations for reputation scoring
- Bounds checking on all numeric operations
- Type-safe conversions between signed and unsigned integers

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- Follow Clarity best practices
- Write comprehensive tests for new features
- Maintain backward compatibility
- Document all public functions
- Include error handling for edge cases

## 📚 Documentation

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Stacks Blockchain Documentation](https://docs.stacks.co)
- [Clarinet Testing Guide](https://docs.hiro.so/clarinet-js-sdk)

## 🔮 Roadmap

- [ ] Multi-signature credential issuance
- [ ] Batch proof verification
- [ ] Cross-chain identity bridges
- [ ] Advanced reputation algorithms
- [ ] Mobile SDK integration
- [ ] Enterprise API gateway

## 📄 License

This project is licensed under the ISC License - see the [LICENSE](LICENSE) file for details.

## 🏆 Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for development tooling
- Bitcoin community for security inspiration
- Zero-knowledge proof research community

---

### Built with ❤️ for the decentralized future
