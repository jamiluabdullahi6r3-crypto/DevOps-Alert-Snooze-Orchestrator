# DevOps-Alert-Snooze-Orchestrator

A decentralized smart contract system that coordinates and manages DevOps alerting workflows with intelligent filtering and runbook selection capabilities.

## Overview

The DevOps Alert Snooze Orchestrator is a Clarity-based smart contract suite designed to help teams manage incident alerts and operational runbooks in a blockchain-native way. It provides a transparent, immutable record of alert processing decisions and runbook executions while enabling sophisticated filtering and selection logic.

## Purpose

In modern DevOps environments, teams are often overwhelmed with alerts and notifications. This system addresses the following challenges:

- **Alert Fatigue**: Intelligently filters and classifies incidents based on severity, timing, and context
- **Runbook Management**: Maintains a decentralized registry of operational runbooks with automatic selection logic
- **Accountability**: Creates an immutable audit trail of all alert processing decisions
- **Coordination**: Enables teams to collaborate on incident response through on-chain state management

## Architecture

The system consists of two core smart contracts:

### 1. Pager-Duty-Denial-Filter Contract

This contract manages the intelligent classification and filtering of incoming incidents. It evaluates alerts based on:

- Incident severity levels
- Time-based conditions (business hours, weekends, holidays)
- Alert frequency and patterns
- Custom filtering rules defined by the team

**Key Features:**
- Multi-level severity classification system
- Time-aware filtering with configurable rules
- Snooze functionality for temporary suppression
- Alert history and pattern tracking
- Administrative controls for rule management

### 2. Runbook-Russian-Roulette Contract

This contract manages operational runbooks and implements intelligent selection logic for incident response procedures. It provides:

- Decentralized runbook registry with versioning
- Weighted random selection for runbook assignment
- Runbook execution tracking and history
- Age-based weighting to surface outdated documentation
- Usage statistics and effectiveness metrics

**Key Features:**
- On-chain runbook metadata storage
- Last-updated tracking for documentation freshness
- Execution history with timestamps and outcomes
- Configurable selection algorithms
- Owner-based access controls

## Smart Contracts

### Contract: `pager-duty-denial-filter`

Classifies incidents as vibes until sunrise - intelligently filters alerts based on severity, timing, and custom rules to reduce alert fatigue and ensure critical issues receive immediate attention.

### Contract: `runbook-russian-roulette`

Randomly selects a doc last updated three CTOs ago - manages operational runbooks with intelligent selection logic that accounts for documentation age and usage patterns.

## Use Cases

1. **24/7 Operations Teams**: Filter non-critical alerts during off-hours while ensuring P0/P1 incidents always trigger notifications
2. **SRE Teams**: Track runbook usage and identify outdated documentation that needs updating
3. **Incident Response**: Maintain transparent, auditable records of how alerts were handled and which runbooks were used
4. **Process Improvement**: Analyze alert patterns and runbook effectiveness over time

## Technical Stack

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Testing Framework**: Clarinet Test Suite

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Familiarity with DevOps and incident management concepts

### Installation

```bash
git clone <repository-url>
cd DevOps-Alert-Snooze-Orchestrator
clarinet check
```

### Testing

Run the test suite:

```bash
clarinet test
```

### Deployment

Deploy to Stacks blockchain:

```bash
clarinet deploy
```

## Configuration

Both contracts include configurable parameters that can be adjusted based on your team's needs:

- Alert severity thresholds
- Time-based filtering rules
- Runbook selection weights
- Administrative permissions

## Security Considerations

- All state-changing functions include proper authorization checks
- Owner-only administrative functions prevent unauthorized modifications
- Input validation on all public functions
- No cross-contract dependencies to minimize attack surface

## Contributing

Contributions are welcome! Please ensure:

- All tests pass with `clarinet test`
- Code follows Clarity best practices
- Documentation is updated for any new features

## License

MIT License - See LICENSE file for details

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Roadmap

- [ ] Integration with popular monitoring tools (Datadog, PagerDuty, etc.)
- [ ] Advanced machine learning-based alert classification
- [ ] Multi-signature administrative controls
- [ ] Runbook effectiveness scoring algorithms
- [ ] Real-time dashboard and analytics

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem.
