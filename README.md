# PowerCell

Tokenizes battery life cycle data, tracking manufacturing origin and recycling metrics on-chain for environmental derivatives.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

PowerCell is a Clarity smart contract built on the Stacks blockchain that creates a comprehensive on-chain registry for battery lifecycle management. The contract enables manufacturers to tokenize batteries at production, track usage metrics throughout the battery's operational life, and record recycling data when batteries reach end-of-life. This creates an immutable audit trail that can be used for environmental derivatives, carbon credit calculations, and supply chain transparency.

## Features

### Battery Tokenization
- Each registered battery is represented by a fungible token (PCELL)
- Unique battery IDs with complete manufacturing provenance
- Support for various battery types and capacities

### Lifecycle Tracking
- Four-stage status tracking: Manufactured, In-Use, End-of-Life, Recycled
- Usage metrics including charge cycles, energy delivered, and battery health
- Complete ownership history with transfer capabilities

### Manufacturing Metrics
- Raw materials sourcing documentation
- Carbon footprint tracking (kg CO2)
- Energy and water consumption during production
- Sustainability certification status

### Recycling Management
- Authorized recycler network
- Material recovery tracking (lithium, cobalt, nickel)
- Automated carbon credit calculation based on recycling efficiency
- Global recycling statistics

### Environmental Scoring
- Composite environmental score (0-100) for each battery
- Lifecycle summary reports for environmental derivatives
- Aggregated carbon offset tracking

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-010 Fungible Token |
| Token Name | PowerCell Token |
| Token Symbol | PCELL |
| Contract Version | 1.0.0 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-BATTERY-NOT-FOUND | Battery ID does not exist |
| u102 | ERR-BATTERY-ALREADY-EXISTS | Battery ID already registered |
| u103 | ERR-INVALID-STATUS | Invalid status transition |
| u104 | ERR-BATTERY-ALREADY-RECYCLED | Battery has already been recycled |
| u105 | ERR-INVALID-METRICS | Metrics values out of valid range |
| u106 | ERR-NOT-BATTERY-OWNER | Caller is not the battery owner |

### Battery Status Values

| Status | Value | Description |
|--------|-------|-------------|
| STATUS-MANUFACTURED | u1 | Newly manufactured |
| STATUS-IN-USE | u2 | Active operational use |
| STATUS-END-OF-LIFE | u3 | No longer operational |
| STATUS-RECYCLED | u4 | Fully recycled |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/PowerCell.git
cd PowerCell
```

2. Install dependencies:
```bash
cd PowerCell_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

Or using vitest:
```bash
npm test
```

## Usage Examples

### Authorize a Manufacturer (Contract Owner Only)

```clarity
(contract-call? .PowerCell authorize-manufacturer 'ST1MANUFACTURER...)
```

### Register a New Battery

```clarity
(contract-call? .PowerCell register-battery
    "Li-Ion 18650"              ;; battery-type
    u100                         ;; capacity-kwh
    "USA"                        ;; origin-country
    "Domestic Mining Co."        ;; raw-materials-source
    u500                         ;; carbon-footprint-kg
    u1000                        ;; energy-used-kwh
    u5000                        ;; water-used-liters
    true                         ;; certified-sustainable
)
```

### Transfer Battery Ownership

```clarity
(contract-call? .PowerCell transfer-battery
    u1                           ;; battery-id
    'ST1NEWOWNER...              ;; new-owner
)
```

### Update Usage Metrics

```clarity
(contract-call? .PowerCell update-usage-metrics
    u1                           ;; battery-id
    u50                          ;; cycles-added
    u200                         ;; energy-delivered-kwh
    u95                          ;; current-health (percent)
)
```

### Recycle a Battery (Authorized Recyclers Only)

```clarity
(contract-call? .PowerCell recycle-battery
    u1                           ;; battery-id
    u25                          ;; materials-recovered-kg
    u5                           ;; lithium-recovered-kg
    u3                           ;; cobalt-recovered-kg
    u4                           ;; nickel-recovered-kg
    u85                          ;; recycling-efficiency-percent
)
```

### Query Battery Information

```clarity
;; Get battery details
(contract-call? .PowerCell get-battery u1)

;; Get manufacturing metrics
(contract-call? .PowerCell get-manufacturing-metrics u1)

;; Get complete lifecycle summary
(contract-call? .PowerCell get-battery-lifecycle-summary u1)

;; Get environmental score
(contract-call? .PowerCell get-environmental-score u1)

;; Get global statistics
(contract-call? .PowerCell get-total-batteries)
(contract-call? .PowerCell get-total-recycled)
(contract-call? .PowerCell get-total-carbon-offset)
```

## Contract Functions

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `authorize-manufacturer` | Owner | Authorize a principal to register batteries |
| `revoke-manufacturer` | Owner | Revoke manufacturer authorization |
| `authorize-recycler` | Owner | Authorize a principal to recycle batteries |
| `revoke-recycler` | Owner | Revoke recycler authorization |

### Public Functions

| Function | Access | Description |
|----------|--------|-------------|
| `register-battery` | Authorized Manufacturers | Register a new battery with manufacturing metrics |
| `transfer-battery` | Battery Owner | Transfer battery ownership to another principal |
| `update-battery-status` | Battery Owner | Update battery status (1-3 only) |
| `update-usage-metrics` | Battery Owner | Record usage data (cycles, energy, health) |
| `recycle-battery` | Authorized Recyclers | Record recycling metrics and earn carbon credits |

### Read-Only Functions

| Function | Returns |
|----------|---------|
| `get-battery` | Battery core information |
| `get-manufacturing-metrics` | Manufacturing data for a battery |
| `get-recycling-metrics` | Recycling data for a battery |
| `get-usage-history` | Usage tracking data |
| `get-total-batteries` | Total registered batteries count |
| `get-total-recycled` | Total recycled batteries count |
| `get-total-carbon-offset` | Cumulative carbon credits earned |
| `is-manufacturer-authorized` | Check manufacturer authorization status |
| `is-recycler-authorized` | Check recycler authorization status |
| `get-battery-lifecycle-summary` | Complete lifecycle data bundle |
| `get-environmental-score` | Calculated environmental score (0-100) |
| `get-balance` | Token balance for an address |
| `get-token-name` | Returns "PowerCell Token" |
| `get-token-symbol` | Returns "PCELL" |

## Data Structures

### Battery Record

```clarity
{
    manufacturer: principal,
    owner: principal,
    manufacture-date: uint,
    battery-type: (string-ascii 50),
    capacity-kwh: uint,
    status: uint,
    origin-country: (string-ascii 3)
}
```

### Manufacturing Metrics

```clarity
{
    raw-materials-source: (string-ascii 100),
    carbon-footprint-kg: uint,
    energy-used-kwh: uint,
    water-used-liters: uint,
    certified-sustainable: bool
}
```

### Recycling Metrics

```clarity
{
    recycler: principal,
    recycle-date: uint,
    materials-recovered-kg: uint,
    lithium-recovered-kg: uint,
    cobalt-recovered-kg: uint,
    nickel-recovered-kg: uint,
    carbon-credits-earned: uint,
    recycling-efficiency-percent: uint
}
```

### Usage History

```clarity
{
    total-cycles: uint,
    total-energy-delivered-kwh: uint,
    current-health-percent: uint,
    last-update: uint
}
```

## Deployment Guide

### Local Development (Devnet)

1. Start the local Stacks network:
```bash
clarinet devnet start
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet account in `settings/Devnet.toml`

2. Ensure you have testnet STX for deployment fees

3. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet account credentials

2. Generate the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Authorize initial manufacturers:
```clarity
(contract-call? .PowerCell authorize-manufacturer 'SP1MANUFACTURER...)
```

2. Authorize initial recyclers:
```clarity
(contract-call? .PowerCell authorize-recycler 'SP1RECYCLER...)
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address becomes the permanent contract owner with exclusive rights to authorize/revoke manufacturers and recyclers
- **Authorized Manufacturers**: Can only register new batteries; cannot modify existing records
- **Authorized Recyclers**: Can only process batteries marked for recycling
- **Battery Owners**: Can transfer ownership and update usage metrics for their batteries only

### Important Considerations

1. **Immutable Ownership**: The CONTRACT-OWNER is set at deployment and cannot be changed. Ensure the deploying wallet is properly secured.

2. **No Upgrade Path**: Once deployed, the contract cannot be upgraded. Thoroughly test all functionality before mainnet deployment.

3. **Status Transitions**: Battery status can only move forward (Manufactured -> In-Use -> End-of-Life -> Recycled). Recycled batteries cannot be modified.

4. **Input Validation**: The contract validates:
   - Capacity must be greater than zero
   - Health percentage must be <= 100
   - Recycling efficiency must be <= 100
   - Only valid status values (u1-u3) can be set by owners

5. **Token Security**: Each battery mints exactly 1 PCELL token. Token transfers are tied to battery ownership transfers.

### Audit Recommendations

Before production deployment:
- Conduct a professional smart contract audit
- Test all edge cases on testnet
- Verify authorization logic with multiple accounts
- Test token transfer scenarios thoroughly

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions or support, please open an issue in the repository.
