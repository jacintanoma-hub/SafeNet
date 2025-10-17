
SafeNet is a blockchain-based community policing system that enables verified neighborhood watch programs through tokenized incentives. Community members can report incidents, verify reports, and earn SAFE tokens for their participation in keeping neighborhoods secure.

## System Overview

SafeNet creates a decentralized network where:
- **Community members** can report suspicious activities or safety incidents
- **Verified watchers** validate and confirm reports
- **Token rewards** incentivize active participation in community safety
- **Transparency** ensures all activities are recorded on-chain

## Core Features

### 🏘️ Neighborhood Watch
- Register as a community watcher with stake requirement
- Submit incident reports with location and description
- Verify reports from other community members
- Track safety statistics for neighborhoods

### 🪙 SAFE Token Rewards
- Earn tokens for submitting verified reports
- Receive rewards for accurate report verification
- Stake tokens to become a verified community watcher
- Token-based governance for system parameters

### 📊 Safety Metrics
- Track incident counts by neighborhood
- Monitor community watcher participation rates
- Transparent reporting history
- Community safety scores

## Smart Contracts

### 1. Community Watch Contract (`community-watch.clar`)
The main contract handling:
- Watcher registration and management
- Incident report submission
- Report verification system
- Safety statistics tracking

### 2. SAFE Token Contract (`safe-token.clar`)
Token contract managing:
- SAFE token minting and transfers
- Reward distribution for community participation
- Staking mechanism for watcher verification
- Token-based incentive system

## How It Works

1. **Registration**: Community members stake SAFE tokens to become verified watchers
2. **Reporting**: Any member can submit incident reports with details and location
3. **Verification**: Multiple verified watchers confirm report accuracy
4. **Rewards**: Participants earn SAFE tokens for valid reports and verifications
5. **Governance**: Token holders influence system parameters and improvements

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testnet interactions

### Installation
```bash
# Clone the project
git clone <repository-url>
cd SafeNet

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to devnet
clarinet deploy --devnet
```

### Usage Examples

```clarity
;; Register as a community watcher
(contract-call? .community-watch register-watcher)

;; Submit an incident report
(contract-call? .community-watch submit-report 
  "Downtown Park" 
  "Suspicious activity near playground" 
  u1)

;; Verify a report (for registered watchers)
(contract-call? .community-watch verify-report u1 true)

;; Check SAFE token balance
(contract-call? .safe-token get-balance tx-sender)
```

## Token Economics

- **Initial Supply**: 1,000,000 SAFE tokens
- **Watcher Stake**: 100 SAFE tokens required
- **Report Reward**: 10 SAFE tokens for verified reports
- **Verification Reward**: 5 SAFE tokens for accurate verifications
- **Penalty**: 20 SAFE tokens deducted for false reports/verifications

## Community Guidelines

1. **Accuracy First**: Only report genuine safety concerns
2. **Respectful Communication**: Maintain professional incident descriptions
3. **Active Participation**: Regular engagement strengthens community safety
4. **Verification Integrity**: Honest assessment of reported incidents
5. **Privacy Protection**: No personal information in public reports

## Development

Built with:
- **Clarity**: Smart contract language for Stacks blockchain
- **Clarinet**: Development and testing framework
- **Stacks**: Bitcoin-secured blockchain for smart contracts

## License

This project is open-source and available under the MIT License.

## Contributing

We welcome community contributions! Please read our contributing guidelines and submit pull requests for improvements.

---

*Making communities safer through blockchain technology and collective action.*