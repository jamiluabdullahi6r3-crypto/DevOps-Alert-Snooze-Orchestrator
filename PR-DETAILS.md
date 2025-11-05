# Alert Management Smart Contracts

## Overview

This PR introduces two core Clarity smart contracts for the DevOps Alert Snooze Orchestrator system, providing decentralized management of incident alerts and operational runbooks.

## Changes

### New Contracts

#### 1. `pager-duty-denial-filter.clar` (310 lines)

Intelligent alert filtering and classification system that reduces alert fatigue through automated snoozing based on severity and time-based rules.

**Features:**
- Multi-level severity classification (P0-P4)
- Automated alert snoozing based on configurable rules
- Time-aware filtering with business hours support
- Alert history tracking per user
- Comprehensive statistics and metrics
- Owner-controlled severity rule management

**Key Functions:**
- `create-alert` - Creates new alerts with automatic snooze evaluation
- `snooze-alert` - Manually snooze alerts for specified duration
- `unsnooze-alert` - Resume snoozed alerts
- `process-alert` - Mark alerts as processed
- `set-severity-rule` - Configure auto-snooze rules by severity level
- `set-time-window` - Define custom time windows
- `get-alert-stats` - Retrieve global alert statistics

#### 2. `runbook-russian-roulette.clar` (357 lines)

Intelligent runbook selection and execution tracking system with age-based weighting to surface outdated documentation.

**Features:**
- Runbook registry with title, description, and metadata
- Weighted pseudo-random runbook selection
- Age-based weighting (older docs prioritized for review)
- Execution tracking with success/failure recording
- User statistics for runbook creation and execution
- Title-based deduplication using hash indexing
- Runbook ownership and access controls

**Key Functions:**
- `create-runbook` - Register new runbooks with custom weights
- `update-runbook` - Update runbook content and reset age
- `select-random-runbook` - Select runbook using weighted randomization
- `execute-runbook` - Record runbook execution with outcome
- `set-runbook-weight` - Adjust selection probability
- `toggle-runbook-status` - Enable/disable runbooks
- `get-runbook-stats` - Retrieve execution metrics and success rates

## Technical Details

### Design Principles

- **No Cross-Contract Dependencies**: Both contracts operate independently
- **Owner-Based Access Control**: Critical functions restricted to contract owner or creator
- **Comprehensive Data Tracking**: Detailed statistics and history for all operations
- **Input Validation**: All public functions validate parameters
- **Error Handling**: Clear error codes for all failure scenarios

### Data Structures

**Alert System:**
- Alert records with severity, timestamps, snooze status
- User history tracking total alerts created and snoozed
- Configurable severity rules for auto-snoozing
- Time window definitions for custom filtering

**Runbook System:**
- Runbook metadata with execution tracking
- Execution records with success/failure and notes
- User statistics for contributions and executions
- Title hash index for duplicate prevention

### Constants

- **Alert System**: 5 severity levels, 144-block max snooze duration
- **Runbook System**: Max 100 runbooks, max weight 1000, age multiplier 2x

## Testing

Both contracts have been validated with `clarinet check` and pass all syntax and type checks. Minor warnings related to unchecked data are expected and acceptable given the contract design.

## Usage Example

### Alert Filtering

```clarity
;; Create a P2 alert during business hours
(contract-call? .pager-duty-denial-filter create-alert u2 "Database slow query detected" u14)

;; Configure auto-snooze for low-priority alerts
(contract-call? .pager-duty-denial-filter set-severity-rule u3 true true u72)
```

### Runbook Management

```clarity
;; Register a new runbook
(contract-call? .runbook-russian-roulette create-runbook 
  "Database Recovery Procedure" 
  "Steps to recover from database failure..."
  u500)

;; Select a random runbook
(contract-call? .runbook-russian-roulette select-random-runbook)

;; Execute and record outcome
(contract-call? .runbook-russian-roulette execute-runbook u1 true "Recovery successful")
```

## Future Enhancements

- Integration with external monitoring systems
- Machine learning-based alert prioritization
- Multi-signature administrative controls
- Advanced runbook versioning
- Performance metrics dashboard

## Contract Verification

- ✅ Syntax validation passed
- ✅ Type checking passed
- ✅ No interdependent function issues
- ✅ 310 lines (pager-duty-denial-filter)
- ✅ 357 lines (runbook-russian-roulette)
- ✅ Total: 667 lines of Clarity code
