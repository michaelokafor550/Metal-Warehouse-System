# Tokenized Physical Metal Custody Smart Contract

## Overview

This smart contract enables the tokenization of physically stored precious metals including gold, silver, platinum, and palladium. Each token represents fractional ownership of audited physical reserves held in certified storage facilities. The contract provides a comprehensive system for managing metal-backed digital assets with full audit trails and role-based access control.

## Key Features

### Multi-Metal Support
- Support for four precious metal types: Gold, Silver, Platinum, and Palladium
- Each metal type can have different purity levels, token decimals, and spot prices
- Independent trading controls for each metal type

### Vault Management
- Register and manage physical storage vault facilities
- Track metal reserves, custody providers, and location details
- Audit certificate storage with blockchain-based verification
- Granular access control for vault operations

### Role-Based Access Control
- Contract Administrator: Full governance privileges
- Authorized Minters: Can mint tokens backed by physical reserves
- Authorized Auditors: Can perform and record vault audits
- Vault-Specific Access: Per-facility permissions for users

### Token Operations
- Mint tokens with automatic platform fee deduction
- Burn tokens to remove from circulation
- Transfer tokens between accounts
- Approve spending allowances for delegated transfers
- Vault-backed minting linked to physical reserves

### Safety Features
- Emergency pause mechanism to halt all operations
- Trading suspension per metal type
- Comprehensive input validation
- Protection against common vulnerabilities

## Contract Constants

### Metal Type Identifiers
- `metal-category-gold`: u1
- `metal-category-silver`: u2
- `metal-category-platinum`: u3
- `metal-category-palladium`: u4

### Platform Limits
- Maximum platform fee: 10% (1000 basis points)
- Minimum purity level: 50% (5000 basis points)
- Maximum purity level: 100% (10000 basis points)
- Maximum token decimals: 8
- Certificate hash size: 32 bytes

## Error Codes

### Permission Errors (100-104)
- ERR-OWNER-ONLY (u100): Administrator privileges required
- ERR-UNAUTHORIZED-ACCESS (u101): Unauthorized operation
- ERR-MINTER-PERMISSION-REQUIRED (u102): Minting authorization required
- ERR-AUDITOR-PERMISSION-REQUIRED (u103): Auditing authorization required
- ERR-VAULT-ACCESS-DENIED (u104): Vault access permission required

### Balance and Transaction Errors (200-204)
- ERR-INSUFFICIENT-TOKEN-BALANCE (u200): Insufficient token balance
- ERR-INSUFFICIENT-VAULT-RESERVES (u201): Insufficient physical reserves
- ERR-TRANSFER-TO-SELF-PROHIBITED (u202): Cannot transfer to self
- ERR-TRANSFER-OPERATION-FAILED (u203): Transfer operation failed
- ERR-ALLOWANCE-EXCEEDED (u204): Spending allowance exceeded

### Validation Errors (300-306)
- ERR-INVALID-AMOUNT-SPECIFIED (u300): Invalid amount value
- ERR-INVALID-RECIPIENT-ADDRESS (u301): Invalid recipient address
- ERR-INVALID-PRINCIPAL-ADDRESS (u302): Invalid principal address
- ERR-INVALID-STRING-INPUT (u303): Invalid string input
- ERR-INVALID-BUFFER-LENGTH (u304): Invalid buffer length
- ERR-INVALID-PRICE-VALUE (u305): Invalid price value
- ERR-INVALID-VAULT-IDENTIFIER (u306): Invalid vault ID

### Resource Errors (400-405)
- ERR-METAL-TYPE-NOT-FOUND (u400): Metal type not registered
- ERR-VAULT-NOT-FOUND (u401): Vault facility not found
- ERR-RESOURCE-ALREADY-EXISTS (u402): Resource already exists
- ERR-METAL-TYPE-SUSPENDED (u403): Metal type trading suspended
- ERR-VAULT-INACTIVE-STATUS (u404): Vault facility inactive
- ERR-CONTRACT-PAUSED-STATE (u405): Contract in emergency pause

## Core Functions

### Administrative Functions

#### activate-emergency-pause
Activates emergency pause to halt all contract operations.
- Caller: Contract administrator only
- Effect: Sets contract to paused state

#### deactivate-emergency-pause
Deactivates emergency pause to resume normal operations.
- Caller: Contract administrator only
- Effect: Removes paused state

#### update-platform-fee
Updates the platform minting fee rate.
- Parameters: `new-fee-bps` (uint) - Fee in basis points
- Maximum: 1000 basis points (10%)
- Caller: Contract administrator only

#### authorize-minter / revoke-minter-authorization
Manages minting privileges for addresses.
- Parameters: `minter-principal` (principal)
- Caller: Contract administrator only

#### authorize-auditor / revoke-auditor-authorization
Manages auditing privileges for addresses.
- Parameters: `auditor-principal` (principal)
- Caller: Contract administrator only

### Metal Type Management

#### register-metal-asset
Registers a new tokenized precious metal type.
- Parameters:
  - `asset-name` (string-ascii 50): Metal name
  - `trading-symbol` (string-ascii 10): Trading symbol
  - `metal-category` (uint): Metal type identifier
  - `purity-percentage` (uint): Purity in basis points
  - `token-decimals` (uint): Decimal places
  - `initial-spot-price` (uint): Initial price per gram
- Returns: New asset type ID
- Caller: Contract administrator only

#### update-spot-price
Updates the spot price per gram for a metal type.
- Parameters: `asset-type-id` (uint), `new-spot-price` (uint)
- Caller: Contract administrator only

#### suspend-metal-trading / resume-metal-trading
Controls trading status for a metal type.
- Parameters: `asset-type-id` (uint)
- Caller: Contract administrator only

### Vault Management

#### register-vault-facility
Registers a new physical storage vault.
- Parameters:
  - `facility-id` (uint): Unique vault identifier
  - `stored-metal-type` (uint): Metal type stored
  - `available-metal-grams` (uint): Physical reserves in grams
  - `vault-location` (string-ascii 100): Physical location
  - `custody-provider` (string-ascii 100): Custody company
  - `audit-certificate-hash` (buff 32): Audit certificate hash
- Caller: Administrator or authorized minter

#### record-vault-audit
Records completion of a vault audit.
- Parameters: `facility-id` (uint)
- Effect: Updates last audit block height
- Caller: Authorized auditor only

#### grant-vault-access / revoke-vault-access
Manages user access to vault facilities.
- Parameters: `user-principal` (principal), `facility-id` (uint)
- Caller: Contract administrator only

### Token Operations

#### mint-tokens
Mints new tokens with platform fee deduction.
- Parameters:
  - `asset-type-id` (uint): Metal type
  - `gross-mint-amount` (uint): Amount before fees
  - `recipient-principal` (principal): Recipient address
- Returns: Net amount minted after fees
- Caller: Administrator or authorized minter

#### burn-tokens
Burns tokens permanently from circulation.
- Parameters:
  - `asset-type-id` (uint): Metal type
  - `burn-amount` (uint): Amount to burn
- Caller: Token holder

#### transfer-tokens
Transfers tokens between accounts.
- Parameters:
  - `asset-type-id` (uint): Metal type
  - `transfer-amount` (uint): Amount to transfer
  - `recipient-principal` (principal): Recipient address
- Caller: Token holder

#### approve-spending
Approves a spender to transfer tokens on behalf of owner.
- Parameters:
  - `asset-type-id` (uint): Metal type
  - `authorized-spender` (principal): Spender address
  - `approved-amount` (uint): Allowance amount
- Caller: Token holder

#### transfer-from-allowance
Transfers tokens using a previously approved allowance.
- Parameters:
  - `asset-type-id` (uint): Metal type
  - `token-owner` (principal): Owner address
  - `recipient-principal` (principal): Recipient address
  - `transfer-amount` (uint): Amount to transfer
- Caller: Approved spender

#### mint-vault-backed-tokens
Mints tokens backed by physical metal reserves in a vault.
- Parameters:
  - `facility-id` (uint): Vault identifier
  - `mint-amount` (uint): Amount to mint
  - `recipient-principal` (principal): Recipient address
- Effect: Reduces vault reserves and mints tokens
- Caller: Administrator or user with vault access

## Read-Only Functions

### get-asset-details
Returns complete configuration for a metal type.
- Parameters: `asset-type-id` (uint)
- Returns: Asset details or none

### get-account-token-balance
Returns token balance for an account.
- Parameters: `asset-type-id` (uint), `account-owner` (principal)
- Returns: Balance (uint)

### get-spending-allowance
Returns approved spending allowance.
- Parameters: `asset-type-id` (uint), `token-owner` (principal), `authorized-spender` (principal)
- Returns: Allowance (uint)

### get-vault-details
Returns complete information about a vault facility.
- Parameters: `facility-id` (uint)
- Returns: Vault details or none

### get-circulating-token-supply
Returns total circulating supply for a metal type.
- Parameters: `asset-type-id` (uint)
- Returns: Supply (uint)

### check-if-paused
Returns current pause state.
- Returns: Boolean

### check-minting-authorization
Verifies if an address has minting privileges.
- Parameters: `user-principal` (principal)
- Returns: Boolean

### check-auditing-authorization
Verifies if an address has auditing privileges.
- Parameters: `user-principal` (principal)
- Returns: Boolean

### get-current-fee-rate
Returns current platform fee rate.
- Returns: Fee in basis points (uint)

### compute-minting-fee
Calculates platform fee for a mint amount.
- Parameters: `mint-amount` (uint)
- Returns: Fee amount (uint)

### check-vault-access-permission
Checks if a user has access to a vault.
- Parameters: `user-principal` (principal), `facility-id` (uint)
- Returns: Boolean

### get-registered-metal-count
Returns total number of registered metal types.
- Returns: Count (uint)

## Usage Examples

### Registering a New Metal Type

```clarity
(contract-call? .metal-custody register-metal-asset
  "Gold 99.99%"
  "GOLD"
  u1
  u9999
  u8
  u6000000
)
```

### Registering a Vault Facility

```clarity
(contract-call? .metal-custody register-vault-facility
  u1
  u1
  u100000000
  "Zurich, Switzerland"
  "SecureVault AG"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Minting Vault-Backed Tokens

```clarity
(contract-call? .metal-custody mint-vault-backed-tokens
  u1
  u1000000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

### Transferring Tokens

```clarity
(contract-call? .metal-custody transfer-tokens
  u1
  u500000
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

## Security Considerations

### Access Control
- All privileged operations require specific role authorization
- Vault access is managed independently per facility
- Emergency pause available for critical situations

### Validation
- Comprehensive input validation on all parameters
- Protection against zero-address transfers
- Prevention of self-transfers
- Reserve checking for vault-backed minting

### Audit Trail
- All significant operations emit detailed event logs
- Vault audits tracked on-chain with block heights
- Certificate hashes stored for verification

### Best Practices
- Always verify metal type exists before operations
- Check trading status before token transfers
- Ensure sufficient balances before transfers
- Validate vault reserves before minting
- Regular audit updates for vault facilities

## Maintenance

### Regular Operations
- Update spot prices based on market conditions
- Record vault audits periodically
- Monitor vault reserve levels
- Review and update platform fees as needed

### Emergency Procedures
- Activate emergency pause if security issue detected
- Suspend trading for specific metal types if needed
- Revoke compromised minter or auditor privileges
- Investigate and resolve issues before resuming