# CAVE - AI-Powered Web3 Wallet Extension

A comprehensive smart contract for secure wallet management, multi-signature transactions, and AI-driven DeFi insights on the Stacks blockchain.

## Overview

CAVE is a sophisticated wallet management system that combines traditional Web3 functionality with AI-powered insights and advanced security features. The contract provides a complete infrastructure for managing digital assets, executing transactions, and implementing multi-signature workflows.

## Core Features

### Wallet Management
- User wallet registration and configuration
- Customizable auto-approval limits
- AI insights integration toggle
- Risk scoring and monitoring
- Activity tracking and analytics

### Multi-Signature Support
- Configurable signature thresholds (1-10 signers)
- Authorized signer management
- Pending transaction workflow
- Collaborative transaction approval

### Asset Management
- Multi-asset balance tracking
- Deposit and withdrawal operations
- Transaction history logging
- Platform fee calculation
- NFT holdings registry

### AI Insights
- Risk level assessment
- Transaction recommendations
- Confidence scoring
- Insight tracking and analysis
- Action monitoring

### Security Features
- Rate limiting per user
- Address blacklisting
- Contract pause mechanism
- Trusted contract registry
- Input validation throughout

### Gas Optimization
- Configurable max gas price
- Auto-optimization settings
- Batch transaction support

## Contract Architecture

### Data Variables
- `contract-paused`: Global pause state
- `total-wallets`: Total registered wallets
- `total-transactions`: System-wide transaction count
- `platform-fee-rate`: Fee in basis points (default: 25 = 0.25%)

### Primary Data Maps
- `wallets`: Core wallet information and settings
- `wallet-balances`: Asset balances per user
- `authorized-signers`: Multi-sig signer authorization
- `transaction-history`: Complete transaction logs
- `ai-insights`: AI-generated recommendations
- `pending-transactions`: Multi-sig pending approvals
- `nft-holdings`: NFT ownership tracking
- `gas-optimization-settings`: User gas preferences

## Public Functions

### User Functions

#### register-wallet
```clarity
(register-wallet (ai-insights-enabled bool) (auto-approve-limit uint))
```
Registers a new wallet with initial settings. Returns wallet ID.

#### update-wallet-settings
```clarity
(update-wallet-settings (ai-insights-enabled bool) (auto-approve-limit uint))
```
Updates wallet configuration parameters.

#### enable-multi-sig
```clarity
(enable-multi-sig (threshold uint))
```
Activates multi-signature functionality with specified threshold (1-10).

#### add-authorized-signer
```clarity
(add-authorized-signer (wallet principal) (signer principal))
```
Adds an authorized signer to a wallet's multi-sig setup.

#### remove-authorized-signer
```clarity
(remove-authorized-signer (wallet principal) (signer principal))
```
Removes a signer from authorization list.

#### deposit-funds
```clarity
(deposit-funds (asset (string-ascii 12)) (amount uint))
```
Deposits funds into wallet balance for specified asset.

#### withdraw-funds
```clarity
(withdraw-funds (asset (string-ascii 12)) (amount uint))
```
Withdraws funds from wallet balance.

#### execute-transaction
```clarity
(execute-transaction (recipient principal) (amount uint) (asset (string-ascii 12)) (tx-type (string-ascii 20)))
```
Executes a standard transaction with platform fee deduction.

#### create-multi-sig-transaction
```clarity
(create-multi-sig-transaction (recipient principal) (amount uint))
```
Initiates a multi-signature transaction requiring threshold approvals.

#### sign-multi-sig-transaction
```clarity
(sign-multi-sig-transaction (wallet principal) (tx-id uint))
```
Signs a pending multi-sig transaction. Returns true when threshold reached.

#### record-ai-insight
```clarity
(record-ai-insight (insight-type (string-ascii 30)) (risk-level uint) (recommendation (string-utf8 256)) (confidence-score uint))
```
Records an AI-generated insight for the wallet.

#### update-risk-score
```clarity
(update-risk-score (new-score uint))
```
Updates the wallet's risk score (0-100).

#### register-nft
```clarity
(register-nft (nft-contract principal) (token-id uint) (valuation uint))
```
Registers an NFT holding with valuation.

#### set-gas-optimization
```clarity
(set-gas-optimization (max-gas-price uint) (auto-optimize bool) (batch-enabled bool))
```
Configures gas optimization preferences.

### Admin Functions

#### toggle-contract-pause
```clarity
(toggle-contract-pause)
```
Pauses or unpauses all contract operations. Owner only.

#### update-platform-fee
```clarity
(update-platform-fee (new-rate uint))
```
Updates platform fee rate (max 1000 basis points = 10%). Owner only.

#### add-trusted-contract
```clarity
(add-trusted-contract (contract-address principal))
```
Adds a contract to the trusted registry. Owner only.

#### blacklist-address
```clarity
(blacklist-address (address principal) (reason (string-utf8 128)))
```
Blacklists an address from transactions. Owner only.

#### remove-from-blacklist
```clarity
(remove-from-blacklist (address principal))
```
Removes an address from blacklist. Owner only.

## Read-Only Functions

- `get-wallet-info`: Retrieve wallet configuration
- `get-wallet-balance`: Query asset balance
- `get-transaction`: Fetch transaction details
- `get-ai-insight`: Retrieve AI insight data
- `is-signer-authorized`: Check signer authorization status
- `is-contract-paused`: Query pause state
- `is-address-blacklisted`: Check blacklist status
- `get-total-wallets`: System wallet count
- `get-total-transactions`: System transaction count
- `calculate-platform-fee`: Compute fee for amount
- `get-pending-transaction`: Fetch multi-sig pending transaction
- `get-nft-holding`: Query NFT holding information

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-WALLET-EXISTS | Wallet already registered |
| u102 | ERR-WALLET-NOT-FOUND | Wallet does not exist |
| u103 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u104 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u105 | ERR-TRANSACTION-FAILED | Transaction execution failed |
| u106 | ERR-RATE-LIMIT-EXCEEDED | Too many requests in time window |
| u107 | ERR-PAUSED | Contract is paused |
| u108 | ERR-INVALID-THRESHOLD | Invalid multi-sig threshold |
| u109 | ERR-SIGNER-EXISTS | Signer already authorized |
| u110 | ERR-SIGNER-NOT-FOUND | Signer not found in authorization |
| u111 | ERR-INSUFFICIENT-SIGNATURES | Not enough signatures collected |
| u112 | ERR-INVALID-RISK-SCORE | Risk score outside valid range |
| u113 | ERR-BLACKLISTED | Address is blacklisted |
| u114 | ERR-INVALID-INPUT | Invalid input parameter |