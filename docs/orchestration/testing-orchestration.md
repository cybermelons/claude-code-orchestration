# Orchestration Testing Guide

**Status**: Complete
**Version**: 1.0

## Overview

This guide provides comprehensive testing procedures for the hierarchical orchestration system, including end-to-end scenarios, manual testing procedures, automated test suite documentation, and validation checklists.

**Purpose**: Enable developers to test orchestration functionality without prior knowledge of the system.

## Test Scenarios

### Scenario 1: Fresh Orchestration (Empty State)

**Objective**: Test initial orchestration from clean state.

**Prerequisites**:
- No active orchestrations
- Empty `.orchestration/active-orchestrations.xml` (or default state)
- Roadmap with queued issues

**Steps**:

1. **Verify Initial State**:
   ```bash
   cd ~/my-project
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 0 / 3
   Queued Issues: 5
   Capacity Available: 3
   ```

2. **Invoke Orchestration**:
   ```bash
   /roadmap orchestrate
   ```
   **Expected Behavior**:
   - Project-orchestrator spawned
   - Computes state (0 active, 3 capacity)
   - Selects top 3 issues from roadmap
   - Requests user approval

3. **Review Selection Plan**:
   **Expected Output**:
   ```
   Selection Plan:
   - Issue #67: Fix auth bug (critical, score=148)
   - Issue #68: Add search (high, score=95)
   - Issue #69: Performance (medium, score=62)

   Rationale:
   - #67: Critical priority, blocks 2 issues
   - #68: High priority, in current roadmap focus
   - #69: Medium priority, has capacity

   Resource Impact:
   - Memory: +1536 MB (total: 1536 MB / 2048 MB)
   - Disk: +9 GB (total: 9 GB / 10 GB)
   - Concurrent: 3 / 3 (full capacity)

   Approve spawning? [y/n]:
   ```

4. **Approve Spawning**:
   ```bash
   y
   ```
   **Expected Behavior**:
   - Spawns 3 issue-orchestrators sequentially
   - Creates worktrees for each issue
   - Updates active-orchestrations.xml
   - Begins monitoring loop

5. **Verify Active State**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 3 / 3
     #67 [critical] Fix auth bug (discussion phase, 10% complete)
     #68 [high] Add search (discussion phase, 5% complete)
     #69 [medium] Performance (discussion phase, 5% complete)
   Queued Issues: 2
   Capacity Available: 0
   ```

6. **Verify Worktrees Created**:
   ```bash
   git worktree list
   ```
   **Expected Output**:
   ```
   /path/to/main                               [main]
   /path/to/worktrees/issue-67-fix-auth-bug    [issue-67-fix-auth-bug]
   /path/to/worktrees/issue-68-add-search      [issue-68-add-search]
   /path/to/worktrees/issue-69-performance     [issue-69-performance]
   ```

**Success Criteria**:
- ✅ 3 orchestrations active
- ✅ Worktrees created successfully
- ✅ Session logs initialized
- ✅ State file updated correctly
- ✅ Monitoring loop started

---

### Scenario 2: Resume Orchestration (Existing State)

**Objective**: Test resumption of paused/interrupted orchestration.

**Prerequisites**:
- 2 active orchestrations (from previous session)
- 1 capacity slot available
- Roadmap with 3 queued issues

**Steps**:

1. **Verify Initial State**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 2 / 3
     #67 [critical] Fix auth bug (execute phase, 60% complete)
     #68 [high] Add search (discussion phase, 40% complete)
   Queued Issues: 3
   Capacity Available: 1
   ```

2. **Invoke Orchestration**:
   ```bash
   /roadmap orchestrate
   ```
   **Expected Behavior**:
   - Detects 1 capacity available
   - Selects next highest-priority issue from queue
   - Requests approval for 1 issue

3. **Review Selection**:
   **Expected Output**:
   ```
   Selection Plan:
   - Issue #70: User preferences (high, score=138)

   Rationale:
   - #70: Blocks 2 other issues, high priority
   - Current capacity: 1 available

   Resource Impact:
   - Memory: +512 MB (total: 1536 MB / 2048 MB)
   - Disk: +3 GB (total: 9 GB / 10 GB)
   - Concurrent: 3 / 3 (full after spawn)

   Approve spawning? [y/n]:
   ```

4. **Approve and Verify**:
   ```bash
   y
   # Check status
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 3 / 3
     #67 [critical] Fix auth bug (execute phase, 65% complete)
     #68 [high] Add search (execute phase, 45% complete)
     #70 [high] User preferences (discussion phase, 5% complete)
   Queued Issues: 2
   Capacity Available: 0
   ```

**Success Criteria**:
- ✅ Existing orchestrations undisturbed
- ✅ New orchestration spawned
- ✅ Capacity correctly calculated
- ✅ State updated atomically

---

### Scenario 3: Capacity Enforcement (Max Concurrent)

**Objective**: Test max concurrent limit enforcement.

**Prerequisites**:
- 3 active orchestrations (max capacity)
- Roadmap with queued issues

**Steps**:

1. **Verify Full Capacity**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 3 / 3 (FULL CAPACITY)
   Queued Issues: 5
   Capacity Available: 0
   ```

2. **Attempt to Orchestrate**:
   ```bash
   /roadmap orchestrate
   ```
   **Expected Behavior**:
   - Detects no capacity available
   - Does NOT select issues
   - Reports capacity status
   - Enters monitoring-only mode

3. **Verify No New Spawns**:
   **Expected Output**:
   ```
   Capacity Check: FULL (3/3)

   No capacity available for new orchestrations.
   Entering monitoring mode...

   Active Orchestrations:
     #67 [critical] Fix auth bug (validate phase, 85% complete)
     #68 [high] Add search (execute phase, 70% complete)
     #69 [medium] Performance (execute phase, 55% complete)

   Monitoring progress... (press Ctrl+C to exit)
   ```

4. **Wait for Completion**:
   - Monitor until one orchestration completes
   - Verify auto-spawn when capacity freed

5. **Verify Auto-Spawn**:
   **Expected Behavior**:
   - Issue #67 completes (creates PR #72)
   - Capacity freed (2/3 active)
   - Project-orchestrator detects capacity
   - Automatically selects next issue
   - Requests approval for spawning

**Success Criteria**:
- ✅ No spawning when at max capacity
- ✅ Monitoring continues
- ✅ Auto-spawn on capacity freed
- ✅ No capacity violations

---

### Scenario 4: Priority Selection (Multiple Queued Issues)

**Objective**: Test priority-based selection algorithm.

**Prerequisites**:
- Empty state (0/3 capacity)
- Roadmap with 5+ issues of varying priorities

**Setup**:
Create test roadmap:
```markdown
## Queued Issues

1. Issue #70: User preferences (high, blocks #71, #72) - age: 3 days
2. Issue #71: Search feature (medium, in current focus) - age: 1 day
3. Issue #72: Performance tuning (low, technical debt) - age: 5 days
4. Issue #73: New dashboard (critical, urgent) - age: 1 day
5. Issue #74: API refactor (medium) - age: 2 days
```

**Steps**:

1. **Invoke Orchestration**:
   ```bash
   /roadmap orchestrate
   ```

2. **Review Selection Logic**:
   **Expected Priority Scores**:
   ```
   Issue #73: New dashboard
     Base (critical):    +100
     Roadmap (focus):    +50
     Blocks 0:           +0
     Age (1 day):        +1
     ──────────────────────
     Total:              151

   Issue #70: User preferences
     Base (high):        +75
     Roadmap (none):     +0
     Blocks 2:           +20
     Age (3 days):       +3
     ──────────────────────
     Total:              98

   Issue #71: Search feature
     Base (medium):      +50
     Roadmap (focus):    +50
     Blocks 0:           +0
     Age (1 day):        +1
     ──────────────────────
     Total:              101

   Issue #74: API refactor
     Base (medium):      +50
     Roadmap (none):     +0
     Blocks 0:           +0
     Age (2 days):       +2
     ──────────────────────
     Total:              52

   Issue #72: Performance tuning
     Base (low):         +25
     Roadmap (none):     +0
     Blocks 0:           +0
     Age (5 days):       +5
     ──────────────────────
     Total:              30
   ```

3. **Verify Selection**:
   **Expected Selection** (capacity=3):
   - #73: New dashboard (score=151)
   - #71: Search feature (score=101)
   - #70: User preferences (score=98)

   **NOT selected**:
   - #74: API refactor (score=52)
   - #72: Performance tuning (score=30)

4. **Verify Rationale**:
   **Expected Rationale**:
   ```
   Selected Issues:
   1. #73: Critical priority, urgent request
   2. #71: In current roadmap focus, user-facing
   3. #70: Blocks 2 other issues, high priority

   Not Selected:
   - #74: Medium priority, no blocking issues
   - #72: Low priority, can wait
   ```

**Success Criteria**:
- ✅ Correct priority scoring
- ✅ Top N issues selected (N=capacity)
- ✅ Selection rationale accurate
- ✅ Roadmap alignment considered

---

### Scenario 5: Completion and History Archival

**Objective**: Test orchestration completion workflow.

**Prerequisites**:
- 1 orchestration in complete phase (PR created)

**Steps**:

1. **Verify Completion State**:
   ```bash
   cd worktrees/issue-67-fix-auth-bug
   cat .context/session-log.xml | grep 'phase name="complete"'
   ```
   **Expected Output**:
   ```xml
   <phase name="complete" status="complete" start="..." end="..."/>
   ```

2. **Manual Completion**:
   ```bash
   ./scripts/orchestrator-manager.sh complete 67 \
     --pr-number=72 \
     --outcome=success \
     --cycle-time-minutes=240
   ```

3. **Verify State Update**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   ```
   **Expected Output**:
   ```
   Active Orchestrations: 2 / 3
     #68 [high] Add search (execute phase, 75% complete)
     #69 [medium] Performance (validate phase, 90% complete)

   History: 1 completed
     #67 [critical] Fix auth bug → PR #72 (success, 4h cycle time)

   Queued Issues: 3
   Capacity Available: 1
   ```

4. **Verify active-orchestrations.xml**:
   ```bash
   cat .orchestration/active-orchestrations.xml
   ```
   **Expected**:
   - Issue #67 moved to `<history>` section
   - Metrics updated (total_completed incremented)
   - Cycle time averaged

5. **Verify Auto-Spawn**:
   **Expected Behavior**:
   - Project-orchestrator detects capacity freed
   - Selects next issue from queue
   - Requests approval for spawning

**Success Criteria**:
- ✅ Issue moved to history
- ✅ Metrics updated correctly
- ✅ Capacity freed
- ✅ Auto-spawn triggered
- ✅ Worktree remains (not deleted until manual cleanup)

---

## Manual Testing Procedures

### Setup Prerequisites

Before running manual tests:

1. **Install Dependencies**:
   ```bash
   # Ensure scripts are executable
   chmod +x scripts/orchestrator-manager.sh
   chmod +x scripts/compute-state.py
   chmod +x commands/roadmap.sh
   ```

2. **Create Test Roadmap**:
   ```bash
   # Create .orchestration directory if missing
   mkdir -p .orchestration

   # Create test roadmap
   cat > .orchestration/roadmap.md <<'EOF'
   # Development Roadmap

   ## Queued Issues
   1. Issue #67: Fix authentication bug (Critical)
   2. Issue #68: Add search feature (High)
   3. Issue #69: Performance optimization (Medium)
   4. Issue #70: User preferences (High)
   5. Issue #71: Dashboard redesign (Medium)
   EOF
   ```

3. **Initialize State File**:
   ```bash
   # Create initial active-orchestrations.xml
   cat > .orchestration/active-orchestrations.xml <<'EOF'
   <?xml version="1.0" encoding="UTF-8"?>
   <active-orchestrations version="1.0">
     <metadata>
       <limits>
         <max_concurrent>3</max_concurrent>
         <max_memory_mb>2048</max_memory_mb>
         <max_disk_gb>10</max_disk_gb>
         <max_cpu_percent>80</max_cpu_percent>
       </limits>
       <metrics>
         <total_spawned>0</total_spawned>
         <total_completed>0</total_completed>
         <total_failed>0</total_failed>
         <average_cycle_time_minutes>0</average_cycle_time_minutes>
         <last_updated></last_updated>
       </metrics>
     </metadata>
     <orchestrations/>
     <queue/>
     <history/>
     <errors/>
   </active-orchestrations>
   EOF
   ```

4. **Verify Setup**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   # Should show: Active: 0 / 3, Capacity: 3
   ```

### Step-by-Step Test Execution

#### Test 1: Basic Orchestration Flow

1. **Start orchestration**:
   ```bash
   /roadmap orchestrate
   ```

2. **Observe selection process**:
   - Watch LLM select top 3 issues
   - Review priority scores
   - Check approval request

3. **Approve spawning**:
   ```bash
   y
   ```

4. **Monitor spawning**:
   - Watch each issue-orchestrator spawn
   - Verify worktree creation
   - Check session log initialization

5. **Check active state**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   git worktree list
   ```

6. **Inspect individual orchestration**:
   ```bash
   cd worktrees/issue-67-fix-auth-bug
   cat .context/session-log.xml
   python3 ../../scripts/compute-state.py --level=issue --session-log=.context/session-log.xml
   ```

#### Test 2: Capacity Management

1. **Fill capacity**:
   - Spawn 3 orchestrations (full capacity)

2. **Attempt to orchestrate again**:
   ```bash
   /roadmap orchestrate
   ```
   - Should enter monitoring mode
   - No new spawns

3. **Complete one orchestration**:
   ```bash
   ./scripts/orchestrator-manager.sh complete 67 --pr-number=72 --outcome=success
   ```

4. **Verify auto-spawn**:
   - Project-orchestrator should detect capacity
   - Should select next issue
   - Request approval

#### Test 3: Error Handling

1. **Simulate error**:
   ```bash
   ./scripts/orchestrator-manager.sh error 68 \
     --type=validation_failed \
     --message="Unit tests failing" \
     --severity=medium
   ```

2. **Check error logged**:
   ```bash
   cat .orchestration/active-orchestrations.xml | grep -A 5 "<errors>"
   ```

3. **Verify monitoring continues**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   ```
   - Error should be visible
   - Orchestration still active

### Expected Outputs

#### Successful Spawn

```
Project-Orchestrator: Initializing...
Loading state from .orchestration/active-orchestrations.xml
Current capacity: 0 / 3 (3 available)

Selecting issues from roadmap...
Analyzing 5 queued issues...

Selection Plan:
- Issue #67: Fix auth bug (critical, score=148)
- Issue #68: Add search (high, score=95)
- Issue #69: Performance (medium, score=62)

Rationale:
  #67: Critical priority, blocks authentication flow
  #68: High priority, user-facing feature
  #69: Medium priority, technical improvement

Resource Impact:
  Memory: +1536 MB → 1536 MB / 2048 MB (75% utilized)
  Disk: +9 GB → 9 GB / 10 GB (90% utilized)
  Concurrent: 3 / 3 (100% capacity)

Approve spawning? [y/n]: y

Spawning Issue-Orchestrator for #67...
  Creating worktree: worktrees/issue-67-fix-auth-bug... ✓
  Initializing session log... ✓
  Spawning agent... ✓

Spawning Issue-Orchestrator for #68...
  Creating worktree: worktrees/issue-68-add-search... ✓
  Initializing session log... ✓
  Spawning agent... ✓

Spawning Issue-Orchestrator for #69...
  Creating worktree: worktrees/issue-69-performance... ✓
  Initializing session log... ✓
  Spawning agent... ✓

Successfully spawned 3 issue-orchestrators.
Entering monitoring mode...
```

#### Status Check

```bash
./scripts/orchestrator-manager.sh status
```

**Output**:
```
========================================
Orchestration Status
========================================

Active Orchestrations: 3 / 3
  #67 [critical] Fix auth bug
    Phase: execute
    Progress: 60% (3/5 tasks)
    Current: Implement OAuth2 token refresh
    Started: 2025-10-17T20:00:00Z (3h 30m ago)

  #68 [high] Add search feature
    Phase: discussion
    Progress: 40% (2/5 tasks)
    Current: Finalizing specification
    Started: 2025-10-17T20:05:00Z (3h 25m ago)

  #69 [medium] Performance optimization
    Phase: execute
    Progress: 55% (4/7 tasks)
    Current: Optimize database queries
    Started: 2025-10-17T20:10:00Z (3h 20m ago)

Queued Issues: 2
  #70 [high] User preferences (priority score: 138)
  #71 [medium] Dashboard redesign (priority score: 76)

Capacity: FULL (0 available)

Metrics (Last 7 Days):
  Total Spawned: 5
  Total Completed: 2
  Success Rate: 100% (2/2)
  Average Cycle Time: 4.5 hours

========================================
```

### Validation Criteria

After each test, verify:

1. **State Consistency**:
   - ✅ active-orchestrations.xml reflects reality
   - ✅ Session logs exist and valid
   - ✅ Worktrees created correctly

2. **Capacity Enforcement**:
   - ✅ Never exceeds max_concurrent
   - ✅ Correctly calculates capacity_available
   - ✅ No double-spawning

3. **Priority Selection**:
   - ✅ Selects highest-priority issues
   - ✅ Considers roadmap alignment
   - ✅ Accounts for blocking dependencies

4. **Error Handling**:
   - ✅ Errors logged to XML
   - ✅ Orchestration continues despite errors
   - ✅ Recovery patterns applied

5. **Metrics Tracking**:
   - ✅ Counters increment correctly
   - ✅ Cycle time calculated accurately
   - ✅ History maintained

---

## Automated Test Suite

### Integration Test

**Location**: `tests/integration/test_hierarchical_orchestration.sh`

**What It Tests**:
1. Initial state verification
2. Spawn operation (issue-orchestrator creation)
3. Update operation (progress tracking)
4. Complete operation (move to history)
5. Project-level state computation
6. Status reporting
7. Capacity enforcement (max 3 concurrent)

### Running Tests Locally

```bash
# Run full integration test suite
./tests/integration/test_hierarchical_orchestration.sh

# Run with verbose output
./tests/integration/test_hierarchical_orchestration.sh --verbose

# Run specific test
./tests/integration/test_hierarchical_orchestration.sh --test=capacity_enforcement
```

### Test Coverage

**State Management**:
- ✅ State file creation
- ✅ State file updates (atomic writes)
- ✅ State computation (deterministic)
- ✅ State corruption detection

**Spawning**:
- ✅ Worktree creation
- ✅ Session log initialization
- ✅ Agent spawning via Task tool
- ✅ Error handling (spawn failures)

**Capacity**:
- ✅ Max concurrent enforcement
- ✅ Resource limit checking
- ✅ Capacity calculation
- ✅ Auto-spawn on capacity freed

**Priority Selection**:
- ✅ Priority scoring algorithm
- ✅ Roadmap alignment bonus
- ✅ Blocking issue bonus
- ✅ Age calculation

**Completion**:
- ✅ Move to history
- ✅ Metrics update
- ✅ Capacity freed
- ✅ Cleanup (optional worktree removal)

### Test Output

**Successful Run**:
```
========================================
Hierarchical Orchestration Integration Test
========================================

[1/7] Testing initial state verification... PASS ✓
[2/7] Testing spawn operation... PASS ✓
[3/7] Testing update operation... PASS ✓
[4/7] Testing complete operation... PASS ✓
[5/7] Testing project-level state computation... PASS ✓
[6/7] Testing status reporting... PASS ✓
[7/7] Testing capacity enforcement... PASS ✓

========================================
All tests passed! (7/7)
========================================
```

**Failed Run** (example):
```
[3/7] Testing update operation... FAIL ✗

  Expected: tasks_completed=3
  Actual:   tasks_completed=2

  State file: .orchestration/active-orchestrations.xml
  Issue: #67
  Phase: execute

  Possible causes:
  - Update operation not writing correctly
  - State computation incorrect
  - Race condition in state updates

========================================
Tests failed: 1/7
========================================
```

---

## Validation Checklists

### Pre-Orchestration Checklist

Before running `/roadmap orchestrate`:

- [ ] `.orchestration/` directory exists
- [ ] `active-orchestrations.xml` exists and valid
- [ ] `roadmap.md` exists with queued issues
- [ ] `orchestrator-manager.sh` is executable
- [ ] `compute-state.py` is executable
- [ ] No corrupted worktrees from previous runs
- [ ] Sufficient disk space (>10 GB free)
- [ ] Sufficient memory (>2 GB free)
- [ ] Git repository is clean (no uncommitted changes in main)

### During-Orchestration Monitoring

While orchestrations are active:

- [ ] Monitor `orchestrator-manager.sh status` periodically
- [ ] Watch for errors in active-orchestrations.xml
- [ ] Check system resources (CPU, memory, disk)
- [ ] Verify session logs are being updated
- [ ] Ensure worktrees remain accessible
- [ ] Monitor for stuck orchestrations (no progress >1 hour)

### Post-Orchestration Validation

After orchestrations complete:

- [ ] All PRs created and linked
- [ ] Specs marked as finalized
- [ ] Compaction completed (organizational learning extracted)
- [ ] Session logs archived to `.orchestration/archived-sessions/`
- [ ] Metrics updated in active-orchestrations.xml
- [ ] History records accurate
- [ ] No orphaned worktrees
- [ ] No leftover locks in session logs

### Error Recovery Checklist

If errors occur:

- [ ] Error logged to active-orchestrations.xml
- [ ] Error pattern matched in orchestration-errors.xml
- [ ] Auto-recovery attempted (if pattern exists)
- [ ] Human intervention requested (if auto-recovery fails)
- [ ] Error resolution documented
- [ ] Error patterns updated with new recovery steps
- [ ] Orchestration resumed or aborted cleanly

---

## Common Issues and Troubleshooting

### Issue: "Capacity full, cannot spawn"

**Symptoms**:
- `/roadmap orchestrate` reports full capacity
- No new orchestrations spawned
- Queued issues remain in queue

**Diagnosis**:
```bash
./scripts/orchestrator-manager.sh status
# Check active count vs max_concurrent
```

**Resolution**:
1. Complete stuck orchestrations manually:
   ```bash
   ./scripts/orchestrator-manager.sh complete <issue> --outcome=success
   ```

2. Or abort failed orchestrations:
   ```bash
   ./scripts/orchestrator-manager.sh abort <issue>
   ```

3. Or increase max_concurrent:
   ```bash
   vim .orchestration/active-orchestrations.xml
   # Update <max_concurrent>5</max_concurrent>
   ```

### Issue: Worktree already exists

**Symptoms**:
- Spawn fails with "worktree already exists"
- Orchestration not created

**Diagnosis**:
```bash
git worktree list
# Check for stale worktrees
```

**Resolution**:
```bash
# Remove stale worktree
git worktree remove worktrees/issue-<N> --force

# Retry orchestration
/roadmap orchestrate
```

### Issue: State file corrupted

**Symptoms**:
- `orchestrator-manager.sh status` fails
- XML parsing errors
- Inconsistent state

**Diagnosis**:
```bash
# Validate XML
xmllint --noout .orchestration/active-orchestrations.xml
```

**Resolution**:
```bash
# Restore from backup
cp .orchestration/active-orchestrations.xml.bak .orchestration/active-orchestrations.xml

# Or reinitialize (CAUTION: loses history)
./scripts/orchestrator-manager.sh init --force
```

### Issue: Orchestration stuck (no progress)

**Symptoms**:
- Progress percentage unchanged for >1 hour
- Phase not advancing
- No errors logged

**Diagnosis**:
```bash
cd worktrees/issue-<N>
cat .context/session-log.xml
# Check last activity timestamp
```

**Resolution**:
1. Inspect session log for blocking actions
2. Manually intervene in worktree
3. Update progress manually:
   ```bash
   ./scripts/orchestrator-manager.sh update <issue> --phase=<next_phase>
   ```

---

## Performance Benchmarks

### Target Metrics

- **Spawn Time**: <30 seconds per orchestration
- **State Update**: <1 second
- **Monitoring Loop**: 30 second intervals
- **Capacity Check**: <5 seconds

### Benchmark Tests

```bash
# Time spawn operation
time ./scripts/orchestrator-manager.sh spawn 67 --priority=high

# Time state computation
time python3 scripts/compute-state.py --level=project

# Time status report
time ./scripts/orchestrator-manager.sh status
```

### Expected Performance

| Operation | Time | Notes |
|-----------|------|-------|
| Spawn | 15-25s | Includes worktree creation |
| Update | 0.5-1s | Atomic XML write |
| Complete | 1-2s | Move to history + metrics |
| State Compute | 0.3-0.8s | Parse + compute |
| Status Report | 0.5-1.5s | Compute + format |

---

## See Also

- [/roadmap orchestrate Reference](roadmap-orchestrate-reference.md)
- [Hierarchical Orchestration Architecture](hierarchical-orchestration.md)
- [Orchestration Dashboard](orchestration-dashboard.md)
- [Usage Examples](USAGE.md)
