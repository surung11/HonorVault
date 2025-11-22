# HonorVault

A merit-based voting smart contract for industry honors and professional achievement recognition on the Stacks blockchain. HonorVault enables communities to create nomination pools, nominate candidates, and conduct transparent voting to select winners for various professional achievements and honors.

## Overview

HonorVault provides a decentralized platform for recognizing professional excellence through community-driven voting. Pool creators can establish honor categories, community members can nominate deserving candidates, and stakeholders can vote to determine winners through a transparent, blockchain-based process.

## Features

- **Nomination Pool Creation**: Create custom honor categories with configurable voting durations
- **Candidate Nomination**: Community-driven nomination process allowing multiple nominees per pool
- **Transparent Voting**: One vote per address per pool, with immutable on-chain records
- **Time-Bound Voting Periods**: Configurable voting windows with block-height based deadlines
- **Winner Selection**: Pool creators determine winners based on voting results after periods close
- **Pool Management**: Creators and contract owners can deactivate pools when necessary
- **Vote Tracking**: Comprehensive vote history and nominee statistics
- **Double-Vote Prevention**: Built-in safeguards against duplicate voting
- **Multi-Pool Support**: Unlimited concurrent nomination pools for different categories

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Contract Name**: HonorVault
- **Version**: 1.0.0

### Data Structures

#### Nomination Pools
Stores honor category information including name, description, creator, voting period, active status, total votes, and winner.

#### Pool Nominees
Tracks nominated candidates within each pool with their details, nominator, timestamp, and vote counts.

#### Votes
Records individual votes to prevent double voting and maintain voting history.

#### Nominee Pools
Maps nominees to their respective pools for efficient lookup.

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or later
- [Node.js](https://nodejs.org/) v16 or later (for testing)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd HonorVault
```

2. Navigate to the contract directory:
```bash
cd HonorVault_contract
```

3. Install dependencies for testing:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

## Usage Examples

### Creating a Nomination Pool

```clarity
;; Create a pool for "Developer of the Year" with 1000 block voting duration
(contract-call? .HonorVault create-nomination-pool
    "Developer of the Year"
    u"Recognizing outstanding contributions to software development"
    u1000)
;; Returns: (ok u0) - pool ID 0
```

### Nominating a Candidate

```clarity
;; Nominate a candidate for pool 0
(contract-call? .HonorVault nominate-candidate
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u"Jane Doe"
    u"Exceptional open-source contributor with 50+ merged PRs")
;; Returns: (ok true)
```

### Voting for a Nominee

```clarity
;; Vote for a nominee in pool 0
(contract-call? .HonorVault vote-for-nominee
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

### Closing a Pool and Declaring Winner

```clarity
;; Pool creator closes pool and declares winner (after voting period ends)
(contract-call? .HonorVault close-pool
    u0
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

### Querying Pool Information

```clarity
;; Get pool details
(contract-call? .HonorVault get-nomination-pool u0)

;; Get nominee information
(contract-call? .HonorVault get-nominee u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if user has voted
(contract-call? .HonorVault has-voted u0 tx-sender)

;; Check if pool is active
(contract-call? .HonorVault is-pool-active u0)

;; Get pool winner
(contract-call? .HonorVault get-pool-winner u0)
```

## Contract Functions Documentation

### Public Functions

#### create-nomination-pool
Creates a new nomination pool for an honor category.

**Parameters:**
- `name` (string-ascii 100): Pool name
- `description` (string-utf8 500): Pool description
- `voting-duration` (uint): Number of blocks for voting period

**Returns:** `(response uint uint)` - Pool ID on success

**Errors:**
- `err-owner-only` (u100): Invalid voting duration

---

#### nominate-candidate
Nominates a candidate for a specific pool.

**Parameters:**
- `pool-id` (uint): Target pool ID
- `nominee` (principal): Nominee's principal address
- `nominee-name` (string-utf8 100): Nominee's name
- `nominee-description` (string-utf8 500): Nominee's description/achievements

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Pool doesn't exist
- `err-already-exists` (u102): Nominee already in pool
- `err-pool-closed` (u104): Pool is closed or voting period ended

---

#### vote-for-nominee
Casts a vote for a nominee in a pool.

**Parameters:**
- `pool-id` (uint): Target pool ID
- `nominee` (principal): Nominee to vote for

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Pool doesn't exist
- `err-pool-closed` (u104): Pool is closed or voting period ended
- `err-already-voted` (u106): Voter already voted in this pool
- `err-invalid-nominee` (u107): Nominee not in pool

---

#### close-pool
Closes a pool and declares the winner (pool creator only, after voting period).

**Parameters:**
- `pool-id` (uint): Target pool ID
- `winner` (principal): Winner's principal address

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Pool doesn't exist
- `err-unauthorized` (u103): Caller is not pool creator
- `err-pool-closed` (u104): Pool already closed
- `err-invalid-nominee` (u107): Winner is not a nominee
- `err-pool-active` (u108): Voting period not yet ended

---

#### deactivate-pool
Deactivates a pool (pool creator or contract owner only).

**Parameters:**
- `pool-id` (uint): Target pool ID

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Pool doesn't exist
- `err-unauthorized` (u103): Caller is not pool creator or contract owner
- `err-pool-closed` (u104): Pool already closed

---

### Read-Only Functions

#### get-nomination-pool
Returns pool details.

**Parameters:** `pool-id` (uint)
**Returns:** `(response (optional pool-data) uint)`

---

#### get-nominee
Returns nominee details.

**Parameters:** `pool-id` (uint), `nominee` (principal)
**Returns:** `(response (optional nominee-data) uint)`

---

#### get-vote
Returns vote details for a voter in a pool.

**Parameters:** `pool-id` (uint), `voter` (principal)
**Returns:** `(response (optional vote-data) uint)`

---

#### has-voted
Checks if a user has voted in a pool.

**Parameters:** `pool-id` (uint), `voter` (principal)
**Returns:** `(response bool uint)`

---

#### is-nominee-in-pool
Checks if a principal is nominated in a pool.

**Parameters:** `pool-id` (uint), `nominee` (principal)
**Returns:** `(response bool uint)`

---

#### get-pool-nonce
Returns the next pool ID to be created.

**Returns:** `(response uint uint)`

---

#### get-pool-winner
Returns the winner of a pool (if closed).

**Parameters:** `pool-id` (uint)
**Returns:** `(response (optional principal) uint)`

---

#### is-pool-active
Checks if a pool is active and accepting votes.

**Parameters:** `pool-id` (uint)
**Returns:** `(response bool uint)`

---

## Testing

The project includes comprehensive unit tests using Vitest and the Clarinet SDK.

### Run Tests

```bash
cd HonorVault_contract
npm test
```

### Run Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .HonorVault get-pool-nonce)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review and update deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

**Warning:** Ensure thorough testing on devnet and testnet before mainnet deployment.

## Security Notes

### Access Control
- **Pool Creation**: Open to any principal
- **Nomination**: Open to any principal for active pools
- **Voting**: One vote per principal per pool
- **Pool Closure**: Only pool creator can close and declare winner
- **Pool Deactivation**: Only pool creator or contract owner

### Security Considerations

1. **Immutability**: Votes and nominations cannot be changed once recorded
2. **Time-Based Validation**: Voting periods enforced via block height
3. **Double-Vote Prevention**: Built-in checks prevent duplicate voting
4. **Creator Authority**: Pool creators have exclusive rights to close pools and declare winners
5. **No Fund Custody**: Contract does not handle tokens or assets
6. **Transparent Results**: All votes and nominations are publicly visible on-chain

### Known Limitations

1. **Winner Selection**: Pool creator manually selects winner; requires trust in creator's integrity
2. **No Automatic Winner**: Contract doesn't automatically calculate highest vote count
3. **No Vote Changes**: Votes cannot be modified after submission
4. **Block Height Dependency**: Voting periods based on block height, not absolute time
5. **No Weighted Voting**: All votes have equal weight regardless of stake or reputation

### Best Practices

- Carefully verify nominee addresses before voting
- Pool creators should transparently declare winners based on vote counts
- Consider voting duration based on expected block production times
- Review pool details before participating
- Verify pool creator's reputation before trusting results
- Keep records of pool IDs and transaction hashes for reference

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Invalid operation or parameter |
| u101 | err-not-found | Pool or resource not found |
| u102 | err-already-exists | Nominee already exists in pool |
| u103 | err-unauthorized | Caller lacks required permissions |
| u104 | err-pool-closed | Pool is closed or inactive |
| u105 | err-pool-not-closed | Pool is still active (unused) |
| u106 | err-already-voted | Voter already voted in this pool |
| u107 | err-invalid-nominee | Nominee not found in pool |
| u108 | err-pool-active | Voting period has not ended |

## License

This project is open source. Please review the license file for details.

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `npm test`
5. Submit a pull request

## Support

For issues, questions, or contributions, please open an issue in the repository.

---

Built with Clarity on the Stacks blockchain.