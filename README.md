# Vitamin Bottle Compliance Mirage

A blockchain-based system that monitors the eternal gap between purchased supplements and actual consumption, bringing transparency to the world's most optimistic purchase decisions.

## Overview

The Vitamin Bottle Compliance Mirage project leverages Clarity smart contracts on the Stacks blockchain to track and validate supplement purchasing behaviors against actual consumption patterns. This system provides immutable records of bottle purchases, expiration tracking, and consumption compliance monitoring.

## Project Description

This decentralized application addresses the universal phenomenon where vitamin bottles remain perpetually full despite the best intentions. By recording supplement purchases, expiration dates, and tracking the "I'll take them tonight" promises that convert to "never," the system creates a transparent, blockchain-verified record of supplement compliance.

## Smart Contracts

### 1. Expiration Date Pill Count Validator

This contract manages the lifecycle of vitamin bottle purchases and validates their state over time. Key features include:

- **Bottle Registration**: Records new vitamin bottle purchases with expiration dates and initial pill counts
- **Expiration Tracking**: Monitors bottles approaching and past their expiration dates
- **Pill Count Verification**: Validates that bottles remain suspiciously full years after purchase
- **Compliance Metrics**: Generates statistics on unopened vs. consumed supplements
- **Historical Records**: Maintains immutable purchase and consumption history

### 2. Morning Routine Supplement Skip Rate

This contract calculates and tracks the conversion rate of morning supplement intentions to actual consumption. Features include:

- **Intention Recording**: Logs daily commitments to take vitamins
- **Skip Detection**: Identifies when morning routines bypass supplement intake
- **Conversion Tracking**: Calculates the rate at which "I'll take them tonight" becomes "never"
- **Streak Management**: Monitors consecutive days of skipped supplements
- **Pattern Analysis**: Identifies user behavior patterns and compliance trends
- **Reminder Integration**: Stores data for potential reminder system integration

## Technical Architecture

### Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing Framework**: Vitest

### Contract Design Principles

- **Immutability**: All purchase and consumption records are permanently stored
- **Transparency**: Public verification of supplement compliance patterns
- **Privacy**: User-centric data ownership with optional anonymization
- **Simplicity**: Clean, straightforward implementation without unnecessary complexity
- **Extensibility**: Modular design allowing future feature additions

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Vitamin-Bottle-Compliance-Mirage

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development console
clarinet console
```

## Contract Interactions

### Registering a Vitamin Bottle

```clarity
(contract-call? .expiration-date-pill-count-validator register-bottle 
  bottle-id 
  expiration-date 
  initial-pill-count)
```

### Recording Morning Intention

```clarity
(contract-call? .morning-routine-supplement-skip-rate record-morning-intention 
  user-id 
  planned-supplements)
```

### Checking Compliance

```clarity
(contract-call? .morning-routine-supplement-skip-rate get-skip-rate user-id)
```

## Use Cases

1. **Personal Health Tracking**: Individual users monitoring their own supplement compliance
2. **Healthcare Provider Integration**: Doctors tracking patient adherence to supplement regimens
3. **Research Studies**: Academic research on supplement consumption patterns
4. **Accountability Systems**: Social accountability groups for health commitment
5. **Insurance Verification**: Proof of preventive health measure compliance

## Project Structure

```
Vitamin-Bottle-Compliance-Mirage/
├── contracts/
│   ├── expiration-date-pill-count-validator.clar
│   └── morning-routine-supplement-skip-rate.clar
├── tests/
│   ├── expiration-date-pill-count-validator.test.ts
│   └── morning-routine-supplement-skip-rate.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
# Run all tests
npm test

# Run specific contract tests
npm test -- expiration-date-pill-count-validator
```

## Deployment

### Local Deployment

```bash
clarinet integrate
```

### Testnet Deployment

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request with clear description

## Security Considerations

- All user data is stored on-chain and publicly visible
- Private health information should not be stored in contract calls
- Consider using principal addresses for user identification
- Validate all inputs to prevent invalid data storage

## Future Enhancements

- Integration with IoT smart pill bottles
- Mobile app for daily tracking
- Gamification features for compliance rewards
- Social sharing and accountability features
- Integration with health tracking platforms
- NFT badges for compliance milestones

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarity on Stacks blockchain, enabling transparent and immutable health tracking for the perpetually optimistic supplement purchaser.

---

*Remember: The blockchain never forgets your forgotten vitamins.*
