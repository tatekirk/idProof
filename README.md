# idProof

A non-transferable NFT smart contract for self-sovereign identity verification on the Stacks blockchain. idProof mints unique tokens that serve as on-chain zero-knowledge proofs of government-issued document validity, enabling decentralized identity verification while preserving user privacy.

## Overview

idProof implements a soulbound token (non-transferable NFT) system where authorized issuers can mint identity tokens for users after verifying their government-issued documents. The contract stores cryptographic hashes of verified documents on-chain without revealing sensitive information, creating a privacy-preserving identity verification system.

## Features

- **Non-Transferable Tokens**: Identity tokens are bound to the recipient's address and cannot be transferred
- **Zero-Knowledge Proof Architecture**: Stores document hashes instead of sensitive data
- **Authorized Issuer System**: Only approved entities can mint identity tokens
- **One Identity Per User**: Each principal can only hold one identity token
- **Revocation Capability**: Issuers and contract owner can revoke compromised identities
- **Emergency Pause**: Contract owner can pause minting operations in emergencies
- **Document Hash Verification**: On-chain verification of document authenticity
- **Metadata Tracking**: Records issuer, issuance time, and revocation status

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Token Standard**: Non-Fungible Token (NFT)
- **Token Type**: Soulbound (Non-Transferable)

### Token Structure

Each identity token contains:
- `document-hash`: 32-byte buffer containing the cryptographic hash of the verified document
- `issued-at`: Block height at time of issuance
- `issuer`: Principal address of the authorized issuer who minted the token
- `revoked`: Boolean flag indicating revocation status

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Operation requires contract owner or authorized issuer |
| u101 | `err-already-has-identity` | Principal already has an identity token |
| u102 | `err-not-token-owner` | Caller is not the token owner |
| u103 | `err-transfer-not-allowed` | Transfer operations are disabled |
| u104 | `err-identity-not-found` | Identity token does not exist |
| u105 | `err-invalid-hash` | Document hash is invalid or empty |
| u106 | `err-identity-revoked` | Identity has been revoked |
| u107 | (inline) | Contract is paused |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- Node.js v18 or higher
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd idProof
```

2. Install dependencies:
```bash
cd idProof_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Run tests in watch mode:
```bash
npm run test:watch
```

## Usage Examples

### Minting an Identity Token

Only authorized issuers can mint identity tokens. The document hash should be generated off-chain using a cryptographic hash function (e.g., SHA-256).

```clarity
;; Mint an identity token for a user
(contract-call? .idProof mint-identity
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Verifying an Identity

Check if a principal has a valid (non-revoked) identity:

```clarity
;; Returns (ok true) if identity exists and is not revoked
(contract-call? .idProof verify-identity
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Verifying Document Hash

Verify that a submitted document hash matches the stored hash for a principal:

```clarity
;; Returns (ok true) if hash matches and identity is valid
(contract-call? .idProof verify-document-hash
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Retrieving Identity Metadata

Get the full metadata for a token:

```clarity
;; Get metadata by token ID
(contract-call? .idProof get-identity-metadata u1)

;; Get token ID for a principal
(contract-call? .idProof get-token-id-by-owner
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `mint-identity`
Mints a new identity proof token for a recipient.

**Parameters:**
- `recipient` (principal): The address receiving the identity token
- `document-hash` (buff 32): Cryptographic hash of the verified document

**Returns:** `(response uint uint)` - Token ID on success

**Requirements:**
- Caller must be an authorized issuer
- Contract must not be paused
- Recipient must not already have an identity token
- Document hash must not be empty

#### `revoke-identity`
Marks an identity token as revoked without burning it.

**Parameters:**
- `token-id` (uint): The token ID to revoke

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the original issuer or contract owner

#### `add-authorized-issuer`
Adds a new authorized issuer who can mint identity tokens.

**Parameters:**
- `issuer` (principal): The address to authorize

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

#### `remove-authorized-issuer`
Removes authorization from an issuer.

**Parameters:**
- `issuer` (principal): The address to deauthorize

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

#### `pause-contract`
Pauses all minting operations (emergency stop).

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

#### `unpause-contract`
Resumes minting operations.

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be the contract owner

#### `transfer`
Disabled function that always returns an error. Prevents token transfers.

**Parameters:**
- `token-id` (uint): The token ID
- `sender` (principal): The sender address
- `recipient` (principal): The recipient address

**Returns:** `(response bool uint)` - Always returns `err-transfer-not-allowed`

### Read-Only Functions

#### `get-token-id-by-owner`
Retrieves the token ID owned by a principal.

**Parameters:**
- `owner` (principal): The principal to look up

**Returns:** `(optional uint)` - Token ID if exists, none otherwise

#### `get-identity-metadata`
Retrieves all metadata for a token ID.

**Parameters:**
- `token-id` (uint): The token ID to query

**Returns:** `(optional {...})` - Metadata tuple if exists

#### `get-owner`
Gets the owner of a specific token.

**Parameters:**
- `token-id` (uint): The token ID to query

**Returns:** `(response (optional principal) uint)`

#### `verify-identity`
Checks if a principal has a valid, non-revoked identity.

**Parameters:**
- `owner` (principal): The principal to verify

**Returns:** `(response bool uint)` - True if identity is valid

#### `is-authorized-issuer`
Checks if a principal is an authorized issuer.

**Parameters:**
- `issuer` (principal): The principal to check

**Returns:** `bool` - True if authorized

#### `get-token-id-nonce`
Returns the current token ID counter.

**Returns:** `(response uint uint)` - Current nonce value

#### `is-paused`
Checks if the contract is paused.

**Returns:** `(response bool uint)` - True if paused

#### `verify-document-hash`
Verifies that a submitted hash matches the stored document hash.

**Parameters:**
- `owner` (principal): The principal whose identity to verify
- `submitted-hash` (buff 32): The hash to verify

**Returns:** `(response bool uint)` - True if hash matches and identity is valid

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
cd idProof_contract
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .idProof mint-identity tx-sender 0x...)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your-mnemonic-phrase-here"
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Review and audit the contract code thoroughly
2. Configure mainnet deployment settings
3. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized issuers:
```clarity
(contract-call? .idProof add-authorized-issuer 'SP...)
```

2. Test minting on testnet before mainnet operations
3. Set up monitoring for contract events
4. Document issuer onboarding procedures

## Security Notes

### Security Features

- **Non-Transferability**: Tokens are permanently bound to recipient addresses, preventing identity theft through token transfer
- **Access Control**: Multi-level authorization system (contract owner vs. authorized issuers)
- **Emergency Stop**: Pause mechanism allows immediate halt of minting in case of security issues
- **One Identity Per User**: Prevents identity farming and duplicate identities
- **Revocation System**: Compromised identities can be marked as invalid without burning tokens
- **Immutable Ownership**: Once minted, the contract owner designation cannot be changed

### Best Practices

1. **Document Hash Generation**:
   - Use SHA-256 or stronger cryptographic hash functions
   - Never store raw document data on-chain
   - Implement off-chain verification processes before minting

2. **Issuer Management**:
   - Conduct thorough due diligence before authorizing issuers
   - Regularly audit authorized issuer list
   - Implement issuer key rotation policies
   - Monitor issuer activity for suspicious patterns

3. **Operational Security**:
   - Secure contract owner private keys using hardware wallets
   - Implement multi-signature requirements for critical operations
   - Maintain off-chain backup of document hash mappings
   - Establish clear revocation criteria and procedures

4. **Privacy Considerations**:
   - Document hashes should be salted with user-specific data
   - Consider using zero-knowledge proof systems for enhanced privacy
   - Avoid correlating on-chain data with off-chain personal information
   - Implement data minimization principles

5. **Audit and Monitoring**:
   - Conduct regular security audits by qualified third parties
   - Monitor contract interactions for unusual patterns
   - Maintain incident response procedures
   - Keep emergency contact information for the contract owner

### Known Limitations

- Once minted, token ownership cannot be transferred even if the user loses access to their address
- Revoked identities remain in the contract state (tokens are not burned)
- Document hash verification requires off-chain coordination
- No built-in mechanism for identity updates or renewals
- Contract owner is set at deployment and cannot be changed

### Vulnerability Reporting

If you discover a security vulnerability, please report it responsibly:
- Do not disclose publicly until a fix is available
- Contact the contract owner through secure channels
- Provide detailed reproduction steps
- Allow reasonable time for patch development and deployment

## License

ISC

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation
- Check the Stacks developer community forums

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for decentralized identity verification.
