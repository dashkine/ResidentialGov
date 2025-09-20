# ResidentialGov

A digital democracy platform for apartment complex governance and tenant decisions built on the Stacks blockchain using Clarity smart contracts.

## Overview

ResidentialGov enables apartment tenants to participate in collective governance through a transparent, decentralized voting system. The platform allows tenants to register, create proposals, vote on community decisions, and track the outcomes of residential governance matters.

## Features

- **Tenant Registration**: Secure registration system linking residents to specific apartment units
- **Proposal Creation**: Any registered tenant can create governance proposals
- **Democratic Voting**: One-tenant, one-vote system with configurable voting periods
- **Quorum Requirements**: Minimum participation thresholds ensure legitimate decision-making
- **Multiple Proposal Types**: Support for different categories of governance decisions
- **Transparent Results**: Public visibility of all votes and proposal outcomes
- **Time-bound Voting**: Automatic voting period enforcement (7-day default)
- **Anti-fraud Measures**: Prevention of double voting and duplicate registrations

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Voting Period**: 1,008 blocks (approximately 7 days)
- **Minimum Quorum**: 30% of registered tenants
- **Maximum Proposal Title**: 64 characters
- **Maximum Proposal Description**: 500 characters
- **Maximum Unit Number**: 10 characters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a command line tool
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ResidentialGov
```

2. Navigate to the contract directory:
```bash
cd ResidentialGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Start development environment:
```bash
clarinet console
```

## Usage Examples

### Initialize Complex

Only the contract owner can initialize the apartment complex:

```clarity
(contract-call? .ResidentialGov initialize-complex "Sunset Apartments")
```

### Register as Tenant

Tenants register with their unit number:

```clarity
(contract-call? .ResidentialGov register-tenant "101")
```

### Create Proposal

Registered tenants can create governance proposals:

```clarity
(contract-call? .ResidentialGov create-proposal
  "Install Security Cameras"
  "Proposal to install security cameras in common areas for enhanced safety and security of all residents."
  "security")
```

### Vote on Proposal

Cast votes on active proposals:

```clarity
;; Vote YES on proposal ID 1
(contract-call? .ResidentialGov vote u1 true)

;; Vote NO on proposal ID 1
(contract-call? .ResidentialGov vote u1 false)
```

### Finalize Proposal

Anyone can finalize a proposal after the voting period ends:

```clarity
(contract-call? .ResidentialGov finalize-proposal u1)
```

## Contract Functions

### Public Functions

#### `initialize-complex (name)`
- **Access**: Contract owner only
- **Purpose**: Set the apartment complex name
- **Parameters**: `name` (string-ascii 64)

#### `register-tenant (unit-number)`
- **Access**: Anyone
- **Purpose**: Register as a tenant for a specific unit
- **Parameters**: `unit-number` (string-ascii 10)
- **Restrictions**: One tenant per unit, no duplicate registrations

#### `deactivate-tenant (tenant)`
- **Access**: Contract owner only
- **Purpose**: Deactivate a tenant's voting rights
- **Parameters**: `tenant` (principal)

#### `create-proposal (title, description, proposal-type)`
- **Access**: Active tenants only
- **Purpose**: Create a new governance proposal
- **Parameters**:
  - `title` (string-ascii 64)
  - `description` (string-ascii 500)
  - `proposal-type` (string-ascii 20)

#### `vote (proposal-id, vote-yes)`
- **Access**: Active tenants only
- **Purpose**: Vote on an active proposal
- **Parameters**:
  - `proposal-id` (uint)
  - `vote-yes` (bool)
- **Restrictions**: One vote per tenant per proposal, only during voting period

#### `finalize-proposal (proposal-id)`
- **Access**: Anyone
- **Purpose**: Finalize proposal results after voting period ends
- **Parameters**: `proposal-id` (uint)

### Read-Only Functions

#### `get-tenant-info (tenant)`
Returns tenant registration information and status.

#### `get-proposal (proposal-id)`
Returns complete proposal details including vote counts.

#### `get-vote (proposal-id, voter)`
Returns specific vote information for a tenant on a proposal.

#### `is-active-tenant (tenant)`
Checks if an address is a registered and active tenant.

#### `get-total-tenants()`
Returns the total number of active tenants.

#### `get-complex-name()`
Returns the apartment complex name.

#### `get-proposal-results (proposal-id)`
Returns detailed voting results and statistics for a proposal.

## Error Codes

- `u100` - Unauthorized access
- `u101` - Not a registered tenant
- `u102` - Already registered
- `u103` - Proposal not found
- `u104` - Voting period ended
- `u105` - Already voted
- `u106` - Proposal not active
- `u107` - Insufficient votes
- `u108` - Invalid unit number

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test functions:
```clarity
::get_contracts
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Control
- Only contract owner can initialize complex and deactivate tenants
- Only registered, active tenants can create proposals and vote
- Public finalization ensures transparency

### Anti-Fraud Measures
- One registration per unit prevents duplicate voting power
- Vote tracking prevents double voting on same proposal
- Time-bound voting periods prevent indefinite manipulation

### Data Integrity
- All votes and proposals are permanently recorded on blockchain
- Immutable vote history ensures audit transparency
- Quorum requirements prevent minority control

### Best Practices
- Always verify tenant status before allowing governance actions
- Implement proper front-end validation before contract calls
- Monitor for unusual voting patterns or proposal spam
- Consider implementing proposal deposit requirements for spam prevention

## Testing

Run the test suite:

```bash
npm test
```

Generate coverage report:

```bash
npm run test:report
```

Watch for changes:

```bash
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions, please open an issue in the project repository.