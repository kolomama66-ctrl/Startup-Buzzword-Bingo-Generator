# Startup Buzzword Bingo Generator

## Overview

The **Startup Buzzword Bingo Generator** is an AI-powered synergy platform disrupting the paradigm of vertical integration at scale. This Clarity smart contract system provides decentralized mechanisms for generating, validating, and scoring startup pitch buzzwords on the Stacks blockchain.

## Project Description

This project implements two core smart contracts that work together to create a gamified buzzword generation and validation system:

1. **pitch-deck-substance-ratio**: Analyzes pitch decks to calculate the ratio between visual flair (gradients, animations, fancy slides) and actual substance (what you're selling). This contract tracks slide counts, gradient usage, and substance scores to determine if a pitch is all style or has real content.

2. **revolutionary-idea-uniqueness-checker**: Validates whether your "revolutionary" idea is actually unique or just another "Uber for X" that already exists 47+ times. This contract maintains a registry of existing ideas, performs similarity checks, and provides uniqueness scores.

## Features

### Pitch Deck Substance Ratio Contract
- Submit pitch deck metrics (total slides, gradient count, substance indicators)
- Calculate substance-to-style ratios
- Track historical pitch deck submissions
- Identify overly stylized pitches with minimal content
- Leaderboard of most substantial vs. most style-heavy pitches

### Revolutionary Idea Uniqueness Checker Contract
- Register new startup ideas with descriptions
- Check similarity against existing ideas in the registry
- Calculate uniqueness scores based on concept overlap
- Identify "Uber for X" patterns and derivative concepts
- Maintain a historical database of startup ideas

## Smart Contract Architecture

The system consists of two independent Clarity smart contracts:

- `pitch-deck-substance-ratio.clar`: Manages pitch deck analysis and scoring
- `revolutionary-idea-uniqueness-checker.clar`: Handles idea validation and uniqueness checking

Both contracts operate independently without cross-contract calls, maintaining simplicity and gas efficiency.

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet's built-in testing framework

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Node.js (for development dependencies)

## Installation

1. Clone the repository:
```bash
git clone https://github.com/kolomama66-ctrl/Startup-Buzzword-Bingo-Generator.git
cd Startup-Buzzword-Bingo-Generator
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

## Usage

### Running Tests

```bash
clarinet test
```

### Deploying Contracts

1. Configure your deployment settings in `settings/Devnet.toml`, `settings/Testnet.toml`, or `settings/Mainnet.toml`

2. Deploy to devnet:
```bash
clarinet integrate
```

3. Deploy to testnet/mainnet using the Clarinet deployment plans

## Contract Interactions

### Pitch Deck Substance Ratio

**Submit a pitch deck for analysis:**
```clarity
(contract-call? .pitch-deck-substance-ratio submit-pitch-deck 
  u37  ;; total slides
  u37  ;; gradient count
  u0   ;; substance slides
)
```

**Get substance ratio:**
```clarity
(contract-call? .pitch-deck-substance-ratio get-substance-ratio tx-sender)
```

### Revolutionary Idea Uniqueness Checker

**Register your startup idea:**
```clarity
(contract-call? .revolutionary-idea-uniqueness-checker register-idea 
  "Uber for dog walking"
)
```

**Check idea uniqueness:**
```clarity
(contract-call? .revolutionary-idea-uniqueness-checker check-uniqueness 
  "Uber for dog walking"
)
```

## Development

### Project Structure

```
Startup-Buzzword-Bingo-Generator/
├── contracts/              # Smart contract files
├── tests/                  # Test files
├── settings/              # Network configuration
├── Clarinet.toml          # Clarinet configuration
├── package.json           # Node.js dependencies
└── README.md             # This file
```

### Adding New Features

1. Create a new branch from `development`
2. Implement your changes in the appropriate contract
3. Add corresponding tests
4. Run `clarinet check` to verify syntax
5. Submit a pull request to `development`

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch from `development`
3. Make your changes with appropriate tests
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

MIT License - feel free to use this project for learning and development purposes.

## Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet)
- Powered by [Stacks blockchain](https://www.stacks.co/)
- Inspired by the startup culture's love of buzzwords

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Disclaimer**: This project is satirical in nature and intended for educational purposes. Any resemblance to real startup pitch decks is purely coincidental (but probably accurate).
