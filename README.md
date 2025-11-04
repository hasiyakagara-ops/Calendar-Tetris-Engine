# Calendar-Tetris-Engine

> Optimizes meetings for perfect misalignment.

## Overview

Calendar-Tetris-Engine is a blockchain-based smart contract system built on the Stacks blockchain using Clarity. This innovative solution tackles the challenge of calendar optimization through decentralized logic that manages time zone randomization and focus gap management.

## Architecture

The system consists of two core smart contracts:

### 1. Time-Zone-Jumbler Contract
Randomizes time zone offsets hourly to create dynamic scheduling challenges. This contract maintains timezone configurations and applies randomization algorithms to shift meeting times across different offsets.

**Key Features:**
- Hourly offset randomization
- Configurable timezone ranges
- Persistent state management
- Admin controls for system parameters

### 2. Focus-Gap-Filler Contract
Intelligently inserts 15-minute 'sync' meetings between existing 15-minute 'syncs' to maximize calendar density and optimize meeting misalignment.

**Key Features:**
- Automated gap detection
- Dynamic meeting insertion
- Conflict resolution logic
- Meeting metadata tracking

## Technical Stack

- **Language:** Clarity
- **Blockchain:** Stacks
- **Development Tool:** Clarinet
- **Testing Framework:** Vitest

## Project Structure

```
Calendar-Tetris-Engine/
├── contracts/
│   ├── time-zone-jumbler.clar
│   └── focus-gap-filler.clar
├── tests/
│   ├── time-zone-jumbler.test.ts
│   └── focus-gap-filler.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (v16 or higher)
- Git

### Installation

```bash
git clone <repository-url>
cd Calendar-Tetris-Engine
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

### Contract Deployment

Deploy to Devnet:
```bash
clarinet integrate
```

Deploy to Testnet/Mainnet:
```bash
clarinet deploy --testnet
clarinet deploy --mainnet
```

## Smart Contract Interfaces

### Time-Zone-Jumbler

**Public Functions:**
- `initialize-jumbler` - Set up initial timezone parameters
- `randomize-offset` - Generate new hourly offset
- `get-current-offset` - Query active timezone offset
- `update-range` - Modify randomization boundaries

**Read-Only Functions:**
- `get-offset-history` - Retrieve historical offsets
- `get-configuration` - View current settings

### Focus-Gap-Filler

**Public Functions:**
- `schedule-sync` - Insert new sync meeting
- `fill-gaps` - Automatically populate calendar gaps
- `remove-sync` - Delete scheduled sync
- `update-sync-duration` - Modify meeting length

**Read-Only Functions:**
- `get-calendar-density` - Calculate meeting coverage
- `list-scheduled-syncs` - View all sync meetings

## Use Cases

1. **Calendar Chaos Engineering** - Test calendar system resilience
2. **Meeting Optimization Research** - Study scheduling patterns
3. **Time Management Experiments** - Explore alternative scheduling paradigms
4. **Blockchain-Based Scheduling** - Decentralized calendar management

## Security Considerations

- Contract ownership verification
- Input validation on all public functions
- Protected admin functions
- State consistency guarantees

## Testing

Comprehensive test coverage includes:
- Unit tests for individual functions
- Integration tests for contract interactions
- Edge case validation
- Performance benchmarks

Run full test suite:
```bash
npm test
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Contact

Project Link: [https://github.com/hasiyakagara-ops/Calendar-Tetris-Engine](https://github.com/hasiyakagara-ops/Calendar-Tetris-Engine)

## Acknowledgments

- Stacks Foundation
- Clarinet Development Team
- Clarity Language Community
