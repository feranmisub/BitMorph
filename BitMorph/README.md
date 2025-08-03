# BitMorph Smart Contract

A comprehensive morphing system for digital assets built on the Stacks blockchain using Clarity smart contracts. BitMorph allows users to create, transform, and trade morphable digital assets with progressive evolution mechanics.

## Overview

BitMorph introduces a novel approach to digital asset evolution on the Stacks blockchain. Users can create base assets and transform them through a sophisticated morphing system that combines probability mechanics, cooldown periods, and progressive difficulty scaling.

### Key Concepts

- **Assets**: Unique digital entities with type, level, and power attributes
- **Morphing**: The process of transforming one asset type into another
- **Recipes**: Predefined transformation paths with specific requirements and costs
- **Cooldowns**: Time-based restrictions to prevent excessive morphing
- **Power Scaling**: Assets gain power through successful morphs, affecting future success rates

## Features

### 🎯 Core Functionality
- **Asset Creation**: Generate new morphable assets with customizable initial power
- **Asset Morphing**: Transform assets using recipe-based system with probability mechanics
- **Asset Transfer**: Secure peer-to-peer asset transfers
- **Power Progression**: Assets gain power and levels through successful morphs

### 🛡️ Security & Access Control
- **Owner Authorization**: Multi-level permission system
- **Payment Validation**: STX-based transaction fees and morph costs
- **Cooldown Management**: Prevents spam and maintains game balance
- **Input Sanitization**: Comprehensive validation for all user inputs

### ⚙️ Administrative Tools
- **Recipe Management**: Create and modify morph transformation paths
- **Fee Configuration**: Adjustable contract fees and morph costs
- **Contract Control**: Enable/disable functionality for maintenance
- **Cooldown Tuning**: Configurable time restrictions

### 📊 Query Interface
- **Asset Inspection**: Detailed asset information retrieval
- **User Portfolio**: View all assets owned by a specific user
- **Recipe Discovery**: Browse available transformation paths
- **Contract Status**: Monitor contract health and configuration

## Contract Architecture

### Data Structures

#### Assets Map
```clarity
{
  asset-id: uint,
  owner: principal,
  asset-type: string-ascii,
  morph-level: uint,
  morph-power: uint,
  created-at: uint,
  last-morph: uint,
  is-morphable: bool
}
```

#### Morph Recipes Map
```clarity
{
  from-type: string-ascii,
  to-type: string-ascii,
  cost: uint,
  min-level: uint,
  success-rate: uint,
  enabled: bool
}
```

#### User Assets Map
```clarity
{
  user: principal,
  asset-ids: list
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-OWNER-ONLY | Action restricted to contract owner |
| 101 | ERR-NOT-FOUND | Requested asset or recipe not found |
| 102 | ERR-ALREADY-EXISTS | Asset or recipe already exists |
| 103 | ERR-INSUFFICIENT-FUNDS | Insufficient STX balance |
| 104 | ERR-INVALID-MORPH | Invalid morph parameters or recipe |
| 105 | ERR-UNAUTHORIZED | User not authorized for this action |
| 106 | ERR-MORPH-COOLDOWN | Asset is still in cooldown period |

## Installation & Deployment

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli)
- Node.js (for testing utilities)

### Local Development

1. **Clone and Setup**
```bash
git clone <repository-url>
cd bitmorph-contract
clarinet new bitmorph
```

2. **Add Contract**
```bash
# Copy the contract to contracts/bitmorph.clar
cp bitmorph.clar contracts/
```

3. **Configure Clarinet.toml**
```toml
[contracts.bitmorph]
path = "contracts/bitmorph.clar"
```

4. **Test Locally**
```bash
clarinet test
clarinet console
```

### Testnet Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Verify deployment
stx call_read_only_function <testnet-address> bitmorph get-contract-info
```

### Mainnet Deployment

```bash
# Deploy to mainnet (ensure thorough testing first)
clarinet deploy --mainnet
```

## Usage Guide

### Creating Your First Asset

```clarity
;; Create a basic asset with 10 initial power
(contract-call? .bitmorph create-asset "basic" u10)
```

### Morphing an Asset

```clarity
;; Morph asset #1 from "basic" to "enhanced"
(contract-call? .bitmorph morph-asset u1 "enhanced")
```

### Transferring Assets

```clarity
;; Transfer asset #1 to another user
(contract-call? .bitmorph transfer-asset u1 'SP1EXAMPLE...)
```

### Querying Asset Information

```clarity
;; Get detailed asset information
(contract-call? .bitmorph get-asset u1)

;; Get all assets owned by a user
(contract-call? .bitmorph get-user-assets 'SP1EXAMPLE...)

;; Check if asset can be morphed
(contract-call? .bitmorph can-asset-morph u1)
```

## API Reference

### Public Functions

#### `create-asset`
Creates a new morphable asset.

**Parameters:**
- `asset-type` (string-ascii 50): Initial asset type
- `initial-power` (uint): Starting power level

**Returns:** `(response uint uint)` - Asset ID on success

**Cost:** Current morph fee in STX

#### `morph-asset`
Attempts to transform an asset to a new type.

**Parameters:**
- `asset-id` (uint): ID of asset to morph
- `target-type` (string-ascii 50): Desired asset type

**Returns:** `(response {success: bool, new-type: string-ascii} uint)`

**Requirements:**
- Must own the asset
- Recipe must exist and be enabled
- Asset must meet minimum level requirement
- Must be past cooldown period
- Must pay recipe cost

#### `transfer-asset`
Transfers asset ownership to another user.

**Parameters:**
- `asset-id` (uint): ID of asset to transfer
- `new-owner` (principal): Recipient address

**Returns:** `(response bool uint)`

### Read-Only Functions

#### `get-asset`
Retrieves complete asset information.

**Parameters:**
- `asset-id` (uint): Asset identifier

**Returns:** Asset data or none

#### `get-user-assets`
Gets all assets owned by a user.

**Parameters:**
- `user` (principal): User address

**Returns:** List of asset IDs

#### `get-morph-recipe`
Retrieves morph recipe details.

**Parameters:**
- `from-type` (string-ascii 50): Source asset type
- `to-type` (string-ascii 50): Target asset type

**Returns:** Recipe data or none

#### `get-contract-info`
Returns current contract configuration.

**Returns:** Contract status and settings

#### `can-asset-morph`
Checks if an asset is eligible for morphing.

**Parameters:**
- `asset-id` (uint): Asset to check

**Returns:** Boolean eligibility status

### Admin Functions

#### `set-morph-recipe`
Creates or updates a morph recipe.

**Parameters:**
- `from-type` (string-ascii 50): Source type
- `to-type` (string-ascii 50): Target type  
- `cost` (uint): STX cost in microSTX
- `min-level` (uint): Minimum asset level required
- `success-rate` (uint): Base success percentage (0-100)
- `enabled` (bool): Recipe availability

**Access:** Contract owner only

#### `set-contract-enabled`
Enables or disables contract functionality.

**Parameters:**
- `enabled` (bool): Contract state

**Access:** Contract owner only

#### `set-morph-fee`
Updates the asset creation fee.

**Parameters:**
- `new-fee` (uint): Fee in microSTX

**Access:** Contract owner only

#### `set-morph-cooldown`
Adjusts the cooldown period between morphs.

**Parameters:**
- `new-cooldown` (uint): Cooldown in blocks

**Access:** Contract owner only

## Economic Model

### Fee Structure

- **Asset Creation**: 1 STX (configurable)
- **Basic Morph**: 2 STX (basic → enhanced)
- **Advanced Morph**: 5 STX (enhanced → legendary)
- **Elite Morph**: 10 STX (legendary → mythic)

### Success Rate Mechanics

Base success rates are enhanced by asset power:
```
Final Success Rate = Base Rate + (Asset Power / 10)
Maximum Success Rate = 100%
```

### Cooldown System

- **Default Cooldown**: 144 blocks (~24 hours)
- **Purpose**: Prevents spam and maintains economic balance
- **Configurable**: Adjustable by contract owner

### Power Progression

- **Initial Power**: Set at asset creation
- **Morph Bonus**: +5 power per successful morph
- **Level Increase**: +1 level per successful morph
- **Failure Penalty**: None (only cooldown applied)

## Security Considerations

### Access Control
- **Owner Permissions**: Critical functions restricted to contract deployer
- **User Authorization**: Asset operations limited to owners
- **Input Validation**: Comprehensive parameter checking

### Economic Security
- **Payment Verification**: All transactions validated before execution
- **Balance Checking**: Insufficient funds properly handled
- **Fee Collection**: Automatic transfer to contract owner

### Operational Security
- **Cooldown Enforcement**: Prevents rapid-fire morphing attempts
- **State Consistency**: Atomic updates prevent partial state changes
- **Error Handling**: Graceful failure with descriptive error codes

### Best Practices
1. **Test Thoroughly**: Use testnet extensively before mainnet deployment
2. **Monitor Activity**: Track contract usage and fee collection
3. **Backup Plans**: Maintain emergency disable functionality
4. **Community Communication**: Announce changes and maintenance windows

## Development

### Testing Strategy

```bash
# Run all tests
clarinet test

# Test specific function
clarinet test --filter test-create-asset

# Integration testing
clarinet console
```

### Local Testing Examples

```clarity
;; Test asset creation
(contract-call? .bitmorph create-asset "basic" u10)

;; Test morphing
(contract-call? .bitmorph morph-asset u1 "enhanced")

;; Test admin functions
(contract-call? .bitmorph set-morph-fee u2000000)
```

### Debugging Tips

1. **Use Console**: `clarinet console` for interactive testing
2. **Check Balances**: Monitor STX balances during testing
3. **Verify State**: Query contract state after operations
4. **Error Analysis**: Review error codes for failure diagnosis

## Contributing

### Development Guidelines

1. **Code Style**: Follow Clarity best practices
2. **Testing**: Include comprehensive test coverage
3. **Documentation**: Update README for any API changes
4. **Security**: Consider security implications of all changes

### Contribution Process

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit pull request with detailed description
5. Address review feedback

### Reporting Issues

- **Security Issues**: Contact maintainers privately
- **Bug Reports**: Use GitHub issues with reproduction steps
- **Feature Requests**: Discuss in community channels first