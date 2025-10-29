# Orchestration Dashboard

**Status**: Complete
**Version**: 1.0

## Overview

The orchestration dashboard provides real-time visibility into multi-issue orchestration status, accessible via the `/issue` command. It displays active orchestrations, capacity utilization, progress metrics, and actionable recommendations.

**Purpose**: Enable at-a-glance understanding of orchestration health and next actions.

## Accessing the Dashboard

### Via `/issue` Command

```bash
/issue
```

**Output**: Dashboard showing orchestration status, active issues, queue, and recommendations.

### Via `orchestrator-manager.sh`

```bash
./scripts/orchestrator-manager.sh status
```

**Output**: Detailed status report with metrics.

### Via `compute-state.py`

```bash
python3 scripts/compute-state.py --level=project
```

**Output**: JSON representation of current state.

## Dashboard Sections

### 1. Orchestration Status Section

**Purpose**: Show active orchestrations with real-time progress.

**Example Output**:

```
========================================
Orchestration Status
========================================

Active Orchestrations: 2 / 3
  #67 [critical] Fix authentication bug
    Phase: execute
    Progress: 60% (3/5 tasks)
    Current: Implement OAuth2 token refresh
    Started: 2025-10-17T20:00:00Z (3h 30m ago)
    Worktree: worktrees/issue-67-fix-auth-bug
    Session Log: .context/session-log.xml

  #68 [high] Add search feature
    Phase: discussion
    Progress: 40% (spec finalization)
    Current: Resolving DEBATE markers
    Started: 2025-10-17T20:05:00Z (3h 25m ago)
    Worktree: worktrees/issue-68-add-search
    Session Log: .context/session-log.xml

Queued Issues: 3
  #70 [high] User preferences (priority score: 138, blocks #71, #72)
  #71 [medium] Dashboard redesign (priority score: 76)
  #72 [low] Performance tuning (priority score: 30)

Capacity: 1 available (2/3 active)
========================================
```

### 2. Capacity Indicator

**Purpose**: Visualize resource utilization.

#### Capacity Bar

```
Capacity: [██████░░] 2/3 (67% utilized)

Resource Limits:
  Memory: [████████░░] 1536 MB / 2048 MB (75%)
  Disk:   [█████████░] 9 GB / 10 GB (90%)
  CPU:    [█████░░░░░] 45% / 80% (56% of limit)
```

#### Interpretation

| Status | Indicator | Meaning | Action |
|--------|-----------|---------|--------|
| Green | `[███░░]` 1/3 | Low utilization | Spawn more if queue has issues |
| Yellow | `[██████░░]` 2/3 | Moderate utilization | Healthy state |
| Orange | `[█████████]` 3/3 | Full capacity | Monitor, prepare for completion |
| Red | `[██████████]` 3/3 + blocked | Over capacity or stuck | Investigate blockers |

### 3. Progress Bars

**Purpose**: Show completion status for each orchestration.

#### Per-Orchestration Progress

```
Issue #67: Fix authentication bug
  Phase Progress:
    [✓] discussion (100%)
    [▓▓▓▓▓▓░░░░] execute (60% - 3/5 tasks)
    [░░░░░░░░░░] validate (0%)
    [░░░░░░░░░░] compact (0%)
    [░░░░░░░░░░] complete (0%)

  Overall: [▓▓▓░░░░░░░] 35% complete
  Estimated time remaining: 2h 15m
```

#### Phase Indicators

| Symbol | Meaning |
|--------|---------|
| `[✓]` | Phase complete |
| `[▓▓▓▓▓▓▓▓▓▓]` | Phase in progress (filled = % complete) |
| `[░░░░░░░░░░]` | Phase not started |
| `[⚠]` | Phase has errors/warnings |
| `[⏸]` | Phase paused/blocked |

### 4. Phase Indicators

**Purpose**: Show current phase for each orchestration.

#### Phase Status

```
Active Orchestrations by Phase:
  discussion: 1 orchestration (#68)
  execute:    1 orchestration (#67)
  validate:   0 orchestrations
  compact:    0 orchestrations
  complete:   0 orchestrations
```

#### Phase Health

| Phase | Status | Duration | Health |
|-------|--------|----------|--------|
| discussion | Active | 3h 25m | ✅ Normal |
| execute | Active | 3h 30m | ✅ Normal |
| validate | - | - | - |
| compact | - | - | - |
| complete | - | - | - |

**Health Indicators**:
- ✅ **Normal**: Progressing as expected
- 🟡 **Slow**: Taking longer than average
- 🔴 **Stuck**: No progress for >1 hour
- ⚠️ **Error**: Errors encountered in phase

### 5. State Visualization

**Purpose**: Show the complete orchestration state tree.

#### Hierarchical View

```
Project: claude-code-repo
├── Active Orchestrations (2/3)
│   ├── Issue #67 [critical] Fix auth bug
│   │   ├── Phase: execute (60%)
│   │   ├── Worktree: worktrees/issue-67-fix-auth-bug
│   │   ├── Tasks: 3/5 complete
│   │   │   ├── [✓] Setup OAuth2 client
│   │   │   ├── [✓] Implement token request
│   │   │   ├── [▶] Implement token refresh (current)
│   │   │   ├── [ ] Add token expiry handling
│   │   │   └── [ ] Update tests
│   │   └── Started: 3h 30m ago
│   │
│   └── Issue #68 [high] Add search
│       ├── Phase: discussion (40%)
│       ├── Worktree: worktrees/issue-68-add-search
│       ├── Current: Resolving DEBATE markers
│       └── Started: 3h 25m ago
│
├── Queue (3 issues)
│   ├── #70 [high] User preferences (score: 138) - blocks #71, #72
│   ├── #71 [medium] Dashboard redesign (score: 76)
│   └── #72 [low] Performance tuning (score: 30)
│
├── History (5 completed)
│   └── Last 3:
│       ├── #65 → PR #66 (success, 4.5h cycle time)
│       ├── #66 → PR #67 (success, 3.2h cycle time)
│       └── #69 → PR #70 (success, 5.1h cycle time)
│
└── Errors (1 recent)
    └── #68 - validation_failed (resolved, 2h ago)
```

## Metrics Interpretation

### Orchestration Metrics

#### Volume Metrics

**Tracked Values**:
- `total_spawned`: Total issue-orchestrators ever spawned
- `total_completed`: Successfully completed orchestrations
- `total_failed`: Failed orchestrations
- `currently_active`: Currently running orchestrations

**Example Display**:
```
Volume Metrics (Last 30 Days):
  Total Spawned: 25
  Completed: 20 (80% success rate)
  Failed: 2 (8% failure rate)
  Abandoned: 3 (12% abandoned)
  Currently Active: 2
```

**Interpretation**:
- **Success Rate > 75%**: ✅ Healthy
- **Success Rate 50-75%**: 🟡 Review failure patterns
- **Success Rate < 50%**: 🔴 Investigate root causes

#### Performance Metrics

**Tracked Values**:
- `average_cycle_time_minutes`: Average time from spawn to PR
- `median_cycle_time_minutes`: Median cycle time (more robust to outliers)
- `p95_cycle_time_minutes`: 95th percentile cycle time

**Example Display**:
```
Performance Metrics (Last 7 Days):
  Average Cycle Time: 3.8 hours ✅ (target: <8h)
  Median Cycle Time: 3.2 hours
  P95 Cycle Time: 7.5 hours (95% complete within this)
  Fastest Completion: 1.5 hours (#72 - Simple refactor)
  Slowest Completion: 9.2 hours (#65 - Complex feature)
```

**Interpretation**:
- **Cycle Time < 8h average**: ✅ Excellent performance
- **Cycle Time 8-16h average**: 🟡 Review bottlenecks
- **Cycle Time > 16h average**: 🔴 Process improvement needed

#### Capacity Metrics

**Tracked Values**:
- `capacity_utilization`: Percentage of max capacity in use
- `average_concurrent`: Average concurrent orchestrations over time
- `idle_time_percent`: Percentage of time with capacity available

**Example Display**:
```
Capacity Metrics (Last 7 Days):
  Average Utilization: 77% (2.3 / 3 concurrent)
  Peak Utilization: 100% (3 / 3)
  Idle Time: 15% of period
  Time at Full Capacity: 35% of period
```

**Interpretation**:
- **Utilization > 80%**: ✅ Good throughput
- **Utilization 50-80%**: 🟡 Moderate, consider queuing more
- **Utilization < 50%**: 🔴 Underutilized, queue more issues or reduce max_concurrent

#### Throughput Metrics

**Tracked Values**:
- `issues_per_day`: Average issues completed per day
- `tasks_per_hour`: Average micro-tasks completed per hour
- `throughput_trend`: Increasing, stable, or decreasing

**Example Display**:
```
Throughput Metrics (Last 7 Days):
  Issues Per Day: 1.4 (10 issues / 7 days)
  Tasks Per Hour: 0.8 (average across all orchestrations)
  Throughput Trend: ↗ +15% vs previous week
```

**Interpretation**:
- **Trend ↗**: ✅ Improving efficiency
- **Trend →**: 🟡 Stable, investigate optimization opportunities
- **Trend ↘**: 🔴 Declining efficiency, investigate causes

### Quality Metrics

#### Validation Metrics

**Tracked Values**:
- `validation_pass_rate_first_attempt`: % passing validation on first try
- `average_validation_iterations`: Average times validation is retried
- `spec_mismatch_rate`: % of implementations not matching spec

**Example Display**:
```
Quality Metrics (Last 7 Days):
  First-Attempt Validation Pass: 75% (15/20)
  Average Validation Iterations: 1.3
  Spec Mismatch Rate: 20% (4/20)

  Common Validation Issues:
  1. Missing acceptance criteria (35%)
  2. Incomplete testing (25%)
  3. Spec ambiguity (20%)
  4. Implementation bugs (20%)
```

**Interpretation**:
- **Pass Rate > 80%**: ✅ High quality specs and implementation
- **Pass Rate 60-80%**: 🟡 Room for improvement
- **Pass Rate < 60%**: 🔴 Review spec creation and implementation processes

#### Error Recovery Metrics

**Tracked Values**:
- `auto_recovery_success_rate`: % of errors auto-recovered
- `human_intervention_rate`: % requiring human help
- `error_frequency`: Errors per orchestration

**Example Display**:
```
Error Recovery Metrics (Last 7 Days):
  Total Errors: 12
  Auto-Recovered: 10 (83%)
  Human Intervention Required: 2 (17%)
  Error Frequency: 0.6 errors/orchestration

  Top Error Types:
  1. validation_failed (5 occurrences, 100% auto-recovered)
  2. worktree_exists (3 occurrences, 100% auto-recovered)
  3. spec_mismatch (2 occurrences, 0% auto-recovered)
  4. network_timeout (2 occurrences, 100% auto-recovered)
```

**Interpretation**:
- **Auto-Recovery > 80%**: ✅ Robust error handling
- **Auto-Recovery 60-80%**: 🟡 Expand error pattern library
- **Auto-Recovery < 60%**: 🔴 Improve error patterns and recovery workflows

## Actionable Recommendations

### Based on Capacity

#### Capacity Available

```
🟢 Capacity Available

Status: 1 / 3 orchestrations active (33% utilized)
Action: Spawn more orchestrations

Recommendation:
  Queue has 3 high-priority issues ready to spawn.
  Run `/roadmap orchestrate` to fill capacity.

  Next Issues to Spawn:
  1. #70 [high] User preferences (score: 138)
  2. #71 [medium] Dashboard redesign (score: 76)
  3. #72 [low] Performance tuning (score: 30)
```

#### All Busy

```
🟡 All Busy

Status: 3 / 3 orchestrations active (100% utilized)
Action: Wait or manually intervene to free capacity

Recommendation:
  All orchestrations are actively progressing:
  - #67: 60% complete, estimated 2h remaining
  - #68: 40% complete, estimated 4h remaining
  - #69: 85% complete, estimated 30m remaining

  Suggestion: Wait for #69 to complete (next 30m), then auto-spawn next issue.

  Or: Manually complete stuck orchestrations:
  - Check if any are blocked/stuck
  - Run: ./scripts/orchestrator-manager.sh complete <issue> --outcome=success
```

#### Capacity Exceeded (Error)

```
🔴 Capacity Exceeded

Status: 4 / 3 orchestrations active (OVER CAPACITY!)
Action: Investigate corruption or manual spawning

Recommendation:
  ERROR: More orchestrations active than max_concurrent allows.

  Possible causes:
  1. State file corruption
  2. Manual spawn bypassed capacity check
  3. Race condition in spawning

  Action Required:
  1. Verify state file: cat .orchestration/active-orchestrations.xml
  2. Identify orphaned orchestrations: git worktree list
  3. Manually abort excess orchestrations
  4. Restore state consistency
```

### Based on Progress

#### Issue Stuck (No Progress)

```
⚠️ Issue Stuck

Status: #67 has not progressed in 2 hours
Current Phase: execute (60% complete)
Last Activity: 2025-10-17T21:30:00Z

Action: Investigate and intervene

Recommendation:
  Issue #67 appears stuck. Possible causes:
  1. Blocking action requires approval
  2. Agent encountered error not logged
  3. Waiting for external dependency

  Investigate:
  1. Check session log: cat worktrees/issue-67/.context/session-log.xml
  2. Look for blocking_actions or errors
  3. Manually advance if safe:
     cd worktrees/issue-67
     # Review state and manually complete task
```

#### Issue Near Completion

```
✅ Issue Near Completion

Status: #69 is 95% complete
Current Phase: compact
Action: Monitor for PR creation

Recommendation:
  Issue #69 is in compact phase and nearly complete.
  Expected actions:
  1. Organizational learning extraction (in progress)
  2. PR creation (next step)
  3. Automatic completion and capacity freed

  Estimated time to PR: 15 minutes

  After completion:
  - Capacity will free (2/3 → 1/3 active)
  - Next issue (#70) can be spawned automatically
```

### Based on Errors

#### Error Detected

```
🔴 Error Detected

Status: Issue #68 encountered validation error
Error Type: validation_failed
Severity: medium
Time: 2025-10-17T22:00:00Z (1h ago)

Action: Review validation report and approve fixes

Details:
  Error: Spec mismatch in AC3: Missing search pagination
  Auto-Recovery: NOT ATTEMPTED (pattern requires human intervention)

Recommendation:
  1. Review validation report in worktree/issue-68
  2. Approve fixes to implementation
  3. Re-run validation
  4. Update error pattern if novel recovery needed

  Commands:
    cd worktrees/issue-68
    cat .context/validation-report.md
    # Review and approve fixes
```

#### Repeated Errors

```
🔴 Repeated Errors

Status: Issue #67 has encountered 3 errors in last hour
Error Types: validation_failed (3x)

Action: Investigate root cause

Recommendation:
  Issue #67 is experiencing repeated validation failures.
  This suggests:
  1. Spec may be unclear or ambiguous
  2. Implementation approach may be flawed
  3. Validation criteria may be too strict

  Suggested Actions:
  1. Review spec for clarity
  2. Review implementation approach
  3. Consider manual takeover for this issue
  4. Update error patterns with findings

  Consider:
    Aborting this orchestration and retrying with improved spec
```

### Based on Metrics

#### High Success Rate

```
✅ High Success Rate

Performance: 92% success rate (23/25 completed)
Action: Continue current approach

Recommendation:
  Orchestration system is performing excellently.

  Key Success Factors:
  1. Clear specifications
  2. Effective task decomposition
  3. Robust error recovery
  4. Good capacity management

  Suggestion:
  - Consider increasing max_concurrent to 4 or 5
  - Document successful patterns for organizational learning
  - Share metrics with team
```

#### Declining Throughput

```
🟡 Declining Throughput

Performance: Throughput down 25% vs last week (1.4 → 1.05 issues/day)
Action: Investigate bottlenecks

Recommendation:
  Throughput has declined over past week.

  Potential causes:
  1. More complex issues being tackled
  2. Increased validation failures
  3. Resource constraints
  4. Capacity underutilization

  Investigate:
  1. Review average cycle time trend
  2. Check validation pass rate
  3. Analyze error frequency
  4. Review capacity utilization

  Commands:
    ./scripts/orchestrator-manager.sh metrics --period=14days --compare
```

## Dashboard Customization

### Filtering

```bash
# Show only active orchestrations
./scripts/orchestrator-manager.sh status --filter=active

# Show only completed (history)
./scripts/orchestrator-manager.sh status --filter=history

# Show only errors
./scripts/orchestrator-manager.sh status --filter=errors

# Show specific priority
./scripts/orchestrator-manager.sh status --priority=critical,high
```

### Sorting

```bash
# Sort by priority (default)
./scripts/orchestrator-manager.sh status --sort=priority

# Sort by progress (most complete first)
./scripts/orchestrator-manager.sh status --sort=progress

# Sort by age (oldest first)
./scripts/orchestrator-manager.sh status --sort=age

# Sort by phase
./scripts/orchestrator-manager.sh status --sort=phase
```

### Formatting

```bash
# Compact view (one line per orchestration)
./scripts/orchestrator-manager.sh status --format=compact

# Detailed view (default)
./scripts/orchestrator-manager.sh status --format=detailed

# JSON output (for scripting)
./scripts/orchestrator-manager.sh status --format=json

# Markdown output (for documentation)
./scripts/orchestrator-manager.sh status --format=markdown
```

## Integration with IDE

### VS Code Integration

**Extension**: (Future enhancement)
- Real-time orchestration status in status bar
- Notifications on error/completion
- Quick actions (complete, abort, inspect)

### Terminal Dashboard

**tmux/zellij Integration**:

```bash
# Create persistent dashboard pane
zellij --layout orchestration-dashboard.kdl

# Layout:
# ┌─────────────────────┬──────────────────────┐
# │                     │                      │
# │  Code Editor        │  Orchestration       │
# │                     │  Dashboard           │
# │                     │  (auto-refresh)      │
# │                     │                      │
# ├─────────────────────┴──────────────────────┤
# │  Terminal                                  │
# └────────────────────────────────────────────┘
```

**Auto-Refresh Dashboard**:

```bash
# Watch mode (refresh every 10s)
watch -n 10 './scripts/orchestrator-manager.sh status'
```

## Metrics Export

### CSV Export

```bash
# Export metrics to CSV
./scripts/orchestrator-manager.sh metrics --export=csv --output=metrics.csv
```

**Output** (metrics.csv):
```csv
timestamp,active,completed,failed,success_rate,avg_cycle_time_min,capacity_util
2025-10-17T00:00:00Z,2,18,1,0.95,185,0.67
2025-10-17T06:00:00Z,3,19,1,0.95,190,1.00
2025-10-17T12:00:00Z,2,20,1,0.95,187,0.67
...
```

### JSON Export

```bash
# Export full state to JSON
python3 scripts/compute-state.py --level=project --format=json > state.json
```

**Output** (state.json):
```json
{
  "timestamp": "2025-10-17T23:45:00Z",
  "active_count": 2,
  "max_concurrent": 3,
  "capacity_available": 1,
  "queued_count": 3,
  "active_orchestrations": [...],
  "queued_issues": [...],
  "history": [...],
  "metrics": {...}
}
```

### Grafana Integration

**(Future Enhancement)**

Dashboard panels:
1. Capacity utilization over time
2. Throughput (issues/day) trend
3. Cycle time distribution
4. Error rate and auto-recovery success
5. Phase distribution (pie chart)

## See Also

- [/roadmap orchestrate Reference](roadmap-orchestrate-reference.md)
- [Hierarchical Orchestration Architecture](hierarchical-orchestration.md)
- [Integration Testing Guide](testing-orchestration.md)
- [Usage Examples](USAGE.md)
