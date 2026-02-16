# CarbonChain

A decentralized carbon policy voting platform built on the Stacks blockchain for greenhouse gas reduction strategies and environmental action prioritization using oracle-fed emission data and participatory governance.

## Overview

CarbonChain enables communities and organizations to democratically propose, vote on, and execute carbon reduction policies through a transparent blockchain-based governance system. The platform integrates real-world CO2 emission data from authorized oracles and rewards environmental participation through carbon credits and voting power mechanisms.

## Features

- **Decentralized Governance**: Community-driven proposal creation and voting for carbon reduction policies
- **Oracle Integration**: Authorized oracles submit verified regional emission data to inform decision-making
- **Participatory Rewards**: Users earn voting power through participation and carbon credits for successful proposals
- **Regional Tracking**: Monitor and track carbon footprints across different geographical regions
- **Weighted Voting**: Voting power increases with active participation, rewarding engaged community members
- **Transparent Execution**: Proposals are automatically executed when they pass community votes
- **Time-Based Voting**: Fixed 7-day voting periods (1008 blocks) ensure fair participation windows

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Clarity Version**: 3
**Contract Version**: 1.0.0

### Key Parameters

- **Voting Period**: 1008 blocks (approximately 7 days at 144 blocks/day)
- **Target Reduction Range**: 1-100% for proposal targets
- **Initial Voting Power**: 1 for new participants
- **Proposal Execution Reward**: 10 carbon credits

### Data Structures

**Proposals**
- Title and description
- Target reduction percentage
- Voting period timestamps
- Vote tallies (yes/no with weights)
- Execution status

**Emission Data**
- Regional CO2 levels
- Oracle verification
- Timestamp tracking

**Voting Power**
- User participation power
- Carbon credit balance

**Regional Footprint**
- Current emissions by region
- Reduction targets
- Last update tracking

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/CarbonChain.git
cd CarbonChain
```

2. Navigate to the contract directory:
```bash
cd CarbonChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Authorizing an Oracle

Only the contract owner can authorize oracles to submit emission data:

```clarity
(contract-call? .CarbonChain authorize-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Submitting Emission Data

Authorized oracles submit regional CO2 emission data:

```clarity
(contract-call? .CarbonChain submit-emission-data
    "North America"
    u450000  ;; CO2 level in parts per million or custom unit
    u1708051200)  ;; Unix timestamp
```

### Creating a Proposal

Any user can create a carbon reduction proposal:

```clarity
(contract-call? .CarbonChain create-proposal
    u"Renewable Energy Transition"
    u"Implement 40% renewable energy sources by 2027 through solar and wind investments"
    u40)  ;; 40% reduction target
```

### Casting a Vote

Users vote on active proposals with weighted voting power:

```clarity
(contract-call? .CarbonChain cast-vote
    u0  ;; proposal-id
    true)  ;; vote yes
```

### Executing a Proposal

After the voting period ends, passed proposals can be executed:

```clarity
(contract-call? .CarbonChain execute-proposal u0)
```

### Querying Proposal Information

Read-only function to check proposal details:

```clarity
(contract-call? .CarbonChain get-proposal u0)
```

### Checking Voting Power

View a user's current voting power and carbon credits:

```clarity
(contract-call? .CarbonChain get-voting-power 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Viewing Regional Footprint

Check current emissions for a specific region:

```clarity
(contract-call? .CarbonChain get-regional-footprint "North America")
```

## Contract Functions Documentation

### Public Functions

#### Oracle Management

**authorize-oracle**
```clarity
(define-public (authorize-oracle (oracle principal)))
```
Authorizes an oracle to submit emission data. Owner-only function.

**revoke-oracle**
```clarity
(define-public (revoke-oracle (oracle principal)))
```
Revokes oracle authorization. Owner-only function.

**submit-emission-data**
```clarity
(define-public (submit-emission-data
    (region (string-ascii 50))
    (co2-level uint)
    (timestamp uint)))
```
Allows authorized oracles to submit regional CO2 emission data.

#### Proposal Management

**create-proposal**
```clarity
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (target-reduction uint)))
```
Creates a new carbon reduction proposal. Target reduction must be 1-100%.

**cast-vote**
```clarity
(define-public (cast-vote (proposal-id uint) (vote-yes bool)))
```
Casts a weighted vote on an active proposal. Users can only vote once per proposal.

**execute-proposal**
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a passed proposal after the voting period ends. Awards 10 carbon credits to the proposer.

**close-proposal**
```clarity
(define-public (close-proposal (proposal-id uint)))
```
Closes a proposal without execution. Can be called by owner or proposer after voting period.

#### Rewards

**award-carbon-credits**
```clarity
(define-public (award-carbon-credits (recipient principal) (amount uint)))
```
Awards carbon credits to users for environmental actions. Owner-only function.

### Read-Only Functions

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete proposal information.

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote details for a specific user on a proposal.

**get-voting-power**
```clarity
(define-read-only (get-voting-power (user principal)))
```
Returns user's voting power and carbon credit balance.

**get-emission-data**
```clarity
(define-read-only (get-emission-data (region (string-ascii 50)) (timestamp uint)))
```
Returns emission data for a specific region and timestamp.

**get-regional-footprint**
```clarity
(define-read-only (get-regional-footprint (region (string-ascii 50))))
```
Returns current emissions and targets for a region.

**is-oracle-authorized**
```clarity
(define-read-only (is-oracle-authorized (oracle principal)))
```
Checks if a principal is an authorized oracle.

**get-proposal-nonce**
```clarity
(define-read-only (get-proposal-nonce))
```
Returns the next proposal ID to be created.

**get-total-carbon-credits**
```clarity
(define-read-only (get-total-carbon-credits))
```
Returns total carbon credits awarded across the platform.

**get-proposal-result**
```clarity
(define-read-only (get-proposal-result (proposal-id uint)))
```
Returns voting results and execution status for a proposal.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
(contract-call? .CarbonChain get-proposal-nonce)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production settings

2. Ensure thorough testing and security audits are complete

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Monitor deployment:
```bash
clarinet deployments check --mainnet
```

## Security Considerations

### Access Control

- **Owner Privileges**: The contract owner (deployer) has exclusive rights to:
  - Authorize and revoke oracles
  - Award carbon credits
  - Close proposals

- **Oracle Authorization**: Only authorized oracles can submit emission data to prevent data manipulation

- **Vote Integrity**: Each user can only vote once per proposal, enforced by the contract

### Validation

- **Target Reduction Limits**: Proposals require targets between 1-100% to prevent invalid values
- **Emission Data Validation**: CO2 levels must be greater than zero
- **Voting Period Enforcement**: Votes are only accepted during active voting periods
- **Double-Vote Prevention**: Contract prevents users from voting multiple times on the same proposal

### Best Practices

1. **Oracle Selection**: Choose reputable, trusted oracles with verified emission data sources
2. **Proposal Review**: Community members should thoroughly review proposals before voting
3. **Testing**: Always test on testnet before mainnet deployment
4. **Key Management**: Securely store private keys for contract owner and oracle accounts
5. **Monitoring**: Regularly monitor oracle data submissions for anomalies
6. **Upgrades**: This contract is immutable once deployed; plan upgrades through new contract versions

### Known Limitations

- Proposals cannot be modified after creation
- Voting power accumulation has no upper bound (unbounded growth)
- No mechanism to slash or penalize malicious oracle data
- Regional footprint updates overwrite previous data rather than maintaining history

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Proposal or data not found |
| u102 | err-already-voted | User has already voted on this proposal |
| u103 | err-voting-closed | Voting period has ended or proposal inactive |
| u104 | err-voting-active | Voting period still active, cannot execute |
| u105 | err-unauthorized | Caller not authorized for this action |
| u106 | err-invalid-proposal | Proposal parameters invalid or failed to pass |
| u107 | err-oracle-not-authorized | Oracle not authorized to submit data |
| u108 | err-invalid-data | Submitted data failed validation |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarinet documentation for development questions

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for environmental governance.
