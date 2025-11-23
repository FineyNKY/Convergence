# Convergence Protocol

A Bitcoin-powered protocol for decentralized coordination and transparent collective decision-making built on Stacks.

## Overview

Convergence is a smart contract system that enables communities to manage collaborative governance through a transparent, lock-weighted decision mechanism. Stakeholders can submit governance initiatives, lock STX tokens for voting weight, and participate in collective decisions that shape resource allocation and community direction.

## Features

- **Governance Initiatives**: Stakeholders with sufficient locks can submit governance initiatives
- **Lock-Weighted Voting**: Voting weight is proportional to STX tokens locked in the contract
- **Multiple Initiative Classes**: Support for community grants, development funds, and ecosystem support initiatives
- **Time-Bound Voting**: Initiatives have a defined duration (~7 days)
- **Transparent Results**: All actions and outcomes are recorded on-chain
- **Flexible Locking**: Stakeholders can lock and withdraw tokens while managing voting weight

## Key Constants

- `INITIATIVE-DURATION`: 1008 blocks (~7 days)
- `MIN-STAKEHOLDER-LOCK`: 1,000,000 microSTX (1 STX) minimum to submit initiatives

## Core Functions

### Public Functions

#### `submit-governance-initiative`
Submit a new governance initiative with a name, details, and class.

```clarity
(submit-governance-initiative 
  (name (string-ascii 256)) 
  (details (string-ascii 1024)) 
  (class (string-ascii 32)))
```

**Initiative Classes**: `community-grant`, `development-fund`, `ecosystem-support`

#### `register-stakeholder-lock`
Lock STX tokens to gain voting weight in the protocol.

```clarity
(register-stakeholder-lock (amount uint))
```

#### `take-action`
Take action on a pending initiative with either "endorse" or "reject".

```clarity
(take-action (initiative-id uint) (action-stance (string-ascii 8)))
```

#### `finalize-initiative-duration`
Close an initiative after the duration expires and determine the outcome.

```clarity
(finalize-initiative-duration (initiative-id uint))
```

#### `withdraw-stakeholder-lock`
Withdraw locked tokens from the protocol.

```clarity
(withdraw-stakeholder-lock (amount uint))
```

### Read-Only Functions

- `get-initiative-info`: Retrieve full details of a governance initiative
- `get-stakeholder-action`: Check how a stakeholder acted on a specific initiative
- `get-stakeholder-lock`: View a stakeholder's current locked voting weight
- `get-aggregate-locked`: See total STX locked in the protocol
- `get-total-initiatives`: Get the total number of initiatives submitted

## Initiative Lifecycle

1. **Submission**: A stakeholder with ≥1 STX locked submits a governance initiative
2. **Action Period**: Stakeholders take actions during the ~7 day duration
3. **Finalization**: After expiration, anyone can finalize to determine adoption/decline
4. **Outcome**: Initiatives are marked as "adopted" or "declined" based on action totals

## Error Codes

- `u100`: Permission denied
- `u101`: Initiative not found
- `u102`: Duration expired
- `u103`: Stakeholder already acted
- `u104`: Insufficient stakeholder lock
- `u105`: Invalid initiative class

## Security Considerations

- Voting weight is locked during the staking period
- One action per stakeholder per initiative
- Initiatives cannot be modified after submission
- Time-based restrictions prevent premature finalization
- All token transfers are secured through Clarity's built-in STX transfer mechanism

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node or testnet access

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

### Local Development
```bash
clarinet console
```

## Architecture

Convergence uses an efficient architecture for scalable governance:

- **Governance Initiatives**: Core mechanism for collective decision-making
- **Lock System**: STX-backed voting weight ensuring stakeholder alignment
- **Action Tracking**: Immutable record of all stakeholder actions
- **Pool Integration**: Foundation for community-managed resources

## Use Cases

### Community Coordination
- **Grant Distribution**: Allocate funds to community-driven projects
- **Development Planning**: Vote on protocol development priorities
- **Ecosystem Expansion**: Coordinate resources for ecosystem growth
- **Strategic Alignment**: Make collective decisions on protocol direction

### Resource Management
- **Budget Approvals**: Approve spending from community pool
- **Partnership Votes**: Decide on strategic partnerships
- **Incentive Design**: Create and approve reward structures
- **Emergency Response**: Coordinate rapid action on critical issues

## Integration Examples

### Querying Initiative Status
```clarity
(contract-call? .convergence get-initiative-info u1)
```

### Checking Stakeholder Lock
```clarity
(contract-call? .convergence get-stakeholder-lock 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Submitting an Initiative
```clarity
(contract-call? .convergence submit-governance-initiative 
  "Community Marketing Campaign" 
  "Proposal to fund Q1 2026 marketing initiatives with 30,000 STX" 
  "community-grant")
```

## Contributing

We welcome contributions! Please follow these guidelines:
