# FuelFlow

A hydrogen economy protocol built on the Stacks blockchain providing synthetic exposure to fuel cell proliferation, clean fuel infrastructure, and hydrogen adoption through tokenized assets and staking mechanisms.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

FuelFlow is a decentralized finance (DeFi) protocol that enables users to gain synthetic exposure to the growing hydrogen economy. The protocol tracks three key sectors of the hydrogen industry through a weighted composite index:

- **Fuel Cell Technology (40%)** - Exposure to fuel cell manufacturing and innovation
- **Infrastructure Development (35%)** - Exposure to hydrogen fueling stations and distribution networks
- **Hydrogen Adoption (25%)** - Exposure to market adoption metrics and industry growth

## Features

### Dual Token System

- **FLOW Token**: The primary protocol token used for staking, governance participation, and purchasing synthetic index positions
- **H2-INDEX Token**: A synthetic token representing weighted exposure to the hydrogen economy composite index

### Staking Mechanism

- Stake FLOW tokens to earn rewards over time
- Minimum stake requirement: 1 FLOW token (1,000,000 micro-units)
- Lock period: Approximately 30 days (4,320 blocks at 10-minute block times)
- Configurable rewards rate per block

### Synthetic Index Trading

- Purchase H2-INDEX tokens with FLOW to gain hydrogen sector exposure
- Sell H2-INDEX tokens back for FLOW based on current index values
- Weighted average entry price tracking for user positions
- Protocol fee of 0.5% (50 basis points) on buy/sell transactions

### Protocol Administration

- Owner-controlled operator authorization system
- Protocol pause functionality for emergency situations
- Configurable reward emission rates
- Emergency treasury withdrawal capabilities

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity (Version 3) |
| Token Decimals | 6 |
| Max FLOW Supply | 100,000,000 tokens |
| Protocol Fee | 0.5% (50 BPS) |
| Minimum Stake | 1,000,000 micro-units (1 FLOW) |
| Lock Period | 4,320 blocks (~30 days) |
| Initial Exchange Rate | 1:1 (1,000,000 micro-units) |
| Base Rewards | 0.1 FLOW per block |

### Index Weights

| Sector | Weight |
|--------|--------|
| Fuel Cell Technology | 40% |
| Infrastructure | 35% |
| Hydrogen Adoption | 25% |

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INSUFFICIENT-BALANCE | Account balance too low |
| u102 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u103 | ERR-POOL-EMPTY | Treasury has insufficient funds |
| u104 | ERR-ALREADY-STAKED | Position already exists |
| u105 | ERR-NOT-STAKED | No staking position found |
| u106 | ERR-LOCK-PERIOD-ACTIVE | Tokens still in lock period |
| u107 | ERR-INVALID-PRICE | Invalid price value |
| u108 | ERR-PAUSED | Protocol is paused |
| u109 | ERR-ZERO-AMOUNT | Amount cannot be zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher) - For running scripts
- [Git](https://git-scm.com/) - Version control

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/FuelFlow.git
cd FuelFlow
```

2. Install Clarinet (if not already installed):

```bash
# macOS
brew install clarinet

# Windows
winget install clarinet

# Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v2.5.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/
```

3. Navigate to the contract directory:

```bash
cd FuelFlow_contract
```

4. Verify the installation:

```bash
clarinet check
```

## Usage Examples

### Console Interaction

Start the Clarinet console for local testing:

```bash
cd FuelFlow_contract
clarinet console
```

### Minting FLOW Tokens (Owner Only)

```clarity
;; Mint 1000 FLOW tokens to a recipient
(contract-call? .FuelFlow mint-flow u1000000000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Staking FLOW Tokens

```clarity
;; Stake 100 FLOW tokens
(contract-call? .FuelFlow stake-flow u100000000)

;; Check your staking position
(contract-call? .FuelFlow get-staking-position tx-sender)

;; Check pending rewards
(contract-call? .FuelFlow get-pending-rewards tx-sender)
```

### Claiming Rewards

```clarity
;; Claim all pending staking rewards
(contract-call? .FuelFlow claim-rewards)
```

### Unstaking Tokens

```clarity
;; Check if position is unlocked
(contract-call? .FuelFlow is-position-unlocked tx-sender)

;; Unstake 50 FLOW tokens (after lock period)
(contract-call? .FuelFlow unstake-flow u50000000)
```

### Trading H2-INDEX Tokens

```clarity
;; Buy H2-INDEX tokens with 100 FLOW
(contract-call? .FuelFlow buy-h2-index u100000000)

;; Check your index position
(contract-call? .FuelFlow get-index-position tx-sender)

;; Calculate value of your index tokens
(contract-call? .FuelFlow calculate-index-value u50000000)

;; Sell H2-INDEX tokens
(contract-call? .FuelFlow sell-h2-index u50000000)
```

### Querying Protocol State

```clarity
;; Get protocol statistics
(contract-call? .FuelFlow get-protocol-stats)

;; Get all index values
(contract-call? .FuelFlow get-all-indices)

;; Get token supplies
(contract-call? .FuelFlow get-token-supplies)

;; Get current composite index
(contract-call? .FuelFlow get-composite-index)
```

## Contract Functions

### Public Functions

#### Token Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-flow` | `(amount uint) (recipient principal)` | Mint FLOW tokens (owner only) |

#### Staking Operations

| Function | Parameters | Description |
|----------|------------|-------------|
| `stake-flow` | `(amount uint)` | Stake FLOW tokens to earn rewards |
| `unstake-flow` | `(amount uint)` | Withdraw staked FLOW tokens (after lock period) |
| `claim-rewards` | None | Claim accumulated staking rewards |

#### Index Trading

| Function | Parameters | Description |
|----------|------------|-------------|
| `buy-h2-index` | `(flow-amount uint)` | Purchase H2-INDEX tokens with FLOW |
| `sell-h2-index` | `(index-amount uint)` | Sell H2-INDEX tokens for FLOW |

#### Administration (Owner Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-indices` | `(fuel-cell uint) (infrastructure uint) (adoption uint)` | Update sector index values (authorized operators) |
| `add-operator` | `(operator principal)` | Add authorized operator |
| `remove-operator` | `(operator principal)` | Remove authorized operator |
| `set-rewards-per-block` | `(new-rate uint)` | Configure reward emission rate |
| `set-protocol-paused` | `(paused bool)` | Pause or unpause the protocol |
| `emergency-withdraw` | `(amount uint) (recipient principal)` | Emergency treasury withdrawal |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-flow-balance` | `(account principal)` | FLOW token balance |
| `get-h2-index-balance` | `(account principal)` | H2-INDEX token balance |
| `get-staking-position` | `(user principal)` | User's staking position details |
| `get-index-position` | `(user principal)` | User's index trading position |
| `get-pending-rewards` | `(user principal)` | Pending reward amount |
| `get-composite-index` | None | Current composite index value |
| `get-all-indices` | None | All sector index values |
| `get-protocol-stats` | None | Comprehensive protocol statistics |
| `get-token-supplies` | None | FLOW and H2-INDEX supplies |
| `is-operator` | `(account principal)` | Check if account is authorized |
| `calculate-index-value` | `(index-amount uint)` | Calculate FLOW value of index tokens |
| `get-unlock-block` | `(user principal)` | Get block number when stake unlocks |
| `is-position-unlocked` | `(user principal)` | Check if stake can be withdrawn |

## Deployment Guide

### Local Development

1. Run contract checks:

```bash
cd FuelFlow_contract
clarinet check
```

2. Run tests (if available):

```bash
clarinet test
```

3. Launch local devnet:

```bash
clarinet devnet start
```

### Testnet Deployment

1. Configure your testnet settings in `Clarinet.toml`:

```toml
[project]
name = "FuelFlow_contract"
```

2. Generate deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing has been completed on testnet

2. Generate mainnet deployment:

```bash
clarinet deployments generate --mainnet
```

3. Review and apply deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deploying the contract, the owner should:

1. **Mint initial FLOW supply** for distribution:
   ```clarity
   (contract-call? .FuelFlow mint-flow u10000000000000 'OWNER_ADDRESS)
   ```

2. **Add authorized operators** for index updates:
   ```clarity
   (contract-call? .FuelFlow add-operator 'OPERATOR_ADDRESS)
   ```

3. **Set initial index values**:
   ```clarity
   (contract-call? .FuelFlow update-indices u1000000 u1000000 u1000000)
   ```

4. **Configure rewards rate** if different from default:
   ```clarity
   (contract-call? .FuelFlow set-rewards-per-block u100000)
   ```

## Security Notes

### Access Control

- **Owner Functions**: Critical administrative functions are restricted to the contract owner (deployer)
- **Operator System**: Index updates can be delegated to authorized operators without granting full owner privileges
- **Protocol Pause**: Emergency pause functionality allows halting all user operations if vulnerabilities are discovered

### Token Security

- **Max Supply Cap**: FLOW tokens have a hard cap of 100 million to prevent unlimited minting
- **Lock Period**: Staked tokens are locked for approximately 30 days to prevent flash loan attacks
- **Minimum Stake**: Minimum staking amount prevents dust attacks

### Financial Considerations

- **Treasury Risk**: H2-INDEX redemptions depend on treasury liquidity; ensure adequate FLOW reserves
- **Index Manipulation**: Index values are set by authorized operators; use trusted oracles in production
- **Fee Collection**: Protocol fees accumulate separately from treasury for accounting clarity

### Recommended Practices

1. **Multi-sig Ownership**: Consider deploying with a multi-signature wallet as the contract owner
2. **Gradual Rollout**: Start with conservative parameters and adjust based on usage
3. **Monitor Treasury**: Ensure treasury balance can cover all outstanding H2-INDEX redemptions
4. **Oracle Integration**: Implement decentralized oracle feeds for production index values
5. **Audit**: Conduct a professional security audit before mainnet deployment
6. **Rate Limiting**: Monitor for unusual activity patterns that might indicate exploitation

### Known Limitations

- Index values are currently set manually by operators rather than automatically via oracles
- No slashing mechanism for stakers
- Lock period applies from initial stake time; additional stakes do not reset the timer
- Emergency withdrawal does not have a timelock

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

**Disclaimer**: This protocol involves financial risk. Users should understand the mechanics of synthetic assets and staking before participating. This software is provided "as is" without warranty of any kind.
