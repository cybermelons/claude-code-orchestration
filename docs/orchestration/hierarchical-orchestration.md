# Hierarchical Orchestration

**Status**: Implemented (Issue #66)
**Version**: 1.0
**12-Factor Compliance**: A (100%)

## Overview

Hierarchical orchestration enables the project-orchestrator agent to autonomously spawn and manage multiple issue-orchestrators in parallel, creating a three-level orchestration hierarchy:

```
Level 1: project-orchestrator (strategic)
    ├── Level 2: issue-orchestrator (tactical)
    │   ├── Level 3: spec-agent
    │   ├── Level 3: task-decomposer
    │   ├── Level 3: implement-agent
    │   ├── Level 3: spec-sync-validator
    │   └── Level 3: compact-agent
    ├── Level 2: issue-orchestrator (tactical)
    └── Level 2: issue-orchestrator (tactical)
```

## Architecture

### Three-Level Hierarchy

**Level 1: Project-Orchestrator** (agents/project-orchestrator.md)
- **Scope**: Entire project
- **Responsibility**: Strategic roadmap management and issue-orchestrator spawning
- **Tools**: Read, Write, Edit, Bash, Task, Grep, Glob, TodoWrite
- **State**: .orchestration/active-orchestrations.xml
- **Max Concurrent**: 3 issue-orchestrators

**Level 2: Issue-Orchestrator** (agents/issue-orchestrator.md)
- **Scope**: Single issue
- **Responsibility**: Drive issue from spec to PR-ready state
- **Tools**: Read, Write, Edit, Bash, Task, Grep, Glob, TodoWrite
- **State**: .context/session-log.xml (per worktree)
- **Phases**: discussion → execute → validate → compact → complete

**Level 3: Phase Agents**
- **Scope**: Specific phase of issue lifecycle
- **Responsibility**: Tactical execution (spec creation, implementation, validation, etc.)
- **Examples**: spec-agent, task-decomposer, implement-agent, spec-sync-validator, compact-agent

### State Management

**Project-Level State**: `.orchestration/active-orchestrations.xml`
```xml
<active-orchestrations version="1.0">
  <metadata>
    <limits>
      <max_concurrent>3</max_concurrent>
    </limits>
    <metrics>
      <total_spawned>5</total_spawned>
      <total_completed>3</total_completed>
      <average_cycle_time_minutes>240</average_cycle_time_minutes>
    </metrics>
  </metadata>

  <orchestrations>
    <orchestration issue="67" status="active" phase="execute" ...>
      <progress>
        <tasks_completed>3</tasks_completed>
        <tasks_total>5</tasks_total>
        <percent_complete>60</percent_complete>
      </progress>
    </orchestration>
  </orchestrations>

  <queue>
    <issue number="70" priority="high" .../>
  </queue>

  <history>
    <orchestration issue="65" status="completed" .../>
  </history>

  <errors>
    <error timestamp="..." issue="67" .../>
  </errors>
</active-orchestrations>
```

**Issue-Level State**: `.context/session-log.xml` (per worktree)
- Current phase
- Task queue and completion
- File locks
- Agent spawning history

### Deterministic State Machine

All state mutations go through `scripts/orchestrator-manager.sh` (Factor 8: Own Control Flow):

```bash
# Pure functions (stateless reducer pattern)
orchestration_spawn()    # Issue → Active orchestration
orchestration_update()   # Progress update
orchestration_complete() # Move to history

# Operations
orchestrator-manager.sh spawn 67       # Spawn for issue #67
orchestrator-manager.sh update 67      # Update progress
orchestrator-manager.sh complete 67    # Mark complete
orchestrator-manager.sh status         # Show status
```

## Usage

### Invocation

```bash
# Interactive mode - spawn project-orchestrator agent
/roadmap orchestrate

# The agent will:
# 1. Check capacity (current active / max_concurrent)
# 2. Load roadmap to get queued issues
# 3. Select highest-priority issues
# 4. Spawn issue-orchestrators via Task tool
# 5. Monitor progress and update state
```

### Capacity Management

**Resource Limits** (.orchestration/active-orchestrations.xml):
- max_concurrent: 3 (maximum parallel issue-orchestrators)
- max_memory_mb: 2048
- max_disk_gb: 10
- max_cpu_percent: 80

**Capacity Check**:
```bash
python3 scripts/compute-state.py --level=project
# Returns:
# {
#   "active_orchestrations": 2,
#   "max_concurrent": 3,
#   "capacity_available": 1,
#   "can_spawn": true
# }
```

### Priority-Based Selection

Issues are prioritized by:
1. **Priority level**: critical=100, high=75, medium=50, low=25
2. **Roadmap alignment**: In current focus = +50
3. **Blocking issues**: +10 per blocked issue
4. **Age**: +1 per day queued

### Spawning Issue-Orchestrators

The project-orchestrator spawns issue-orchestrators with explicit prompts (Factor 2: Own Prompts):

```python
Task(
    subagent_type="issue-orchestrator",
    description=f"Orchestrate issue #{issue_num}",
    prompt=f"""
You are an Issue-Orchestrator managing GitHub Issue #{issue_num}.

Issue Context:
- Title: {issue_title}
- Priority: {priority}
- Worktree: {worktree_path}

Your Mission:
Autonomously drive this issue through all phases:
1. Discussion: Create and finalize specification
2. Execute: Break down spec, coordinate implementation
3. Validate: Verify implementation meets spec
4. Compact: Extract organizational learning
5. Complete: Create PR and report completion

[... detailed instructions ...]

Begin: Load session-log.xml and assess current phase.
"""
)
```

### Progress Monitoring

Issue-orchestrators report progress by calling orchestrator-manager.sh:

```bash
./scripts/orchestrator-manager.sh update 67 \
  --phase execute \
  --tasks-completed 3 \
  --tasks-total 5 \
  --current-task "Implement feature X"
```

This updates active-orchestrations.xml, which the project-orchestrator reads to monitor all active orchestrations.

## `/roadmap orchestrate` Workflow

This section provides a complete walkthrough of the `/roadmap orchestrate` command from invocation to completion.

### Command Invocation

```bash
# From project root directory
/roadmap orchestrate
```

**What happens**: Spawns a project-orchestrator agent that takes control of multi-issue orchestration.

### Pre-Flight Checks

Before spawning any orchestrations, the project-orchestrator performs validation:

1. **Verify State File Exists**:
   ```bash
   # Check .orchestration/active-orchestrations.xml exists
   # If missing, initialize with default state
   ```

2. **Compute Current Capacity**:
   ```python
   state = compute_state("active-orchestrations.xml")
   capacity_available = state.max_concurrent - state.active_count
   ```

3. **Load Roadmap**:
   ```bash
   # Read .orchestration/roadmap.md
   # Extract queued issues
   ```

4. **Validate Prerequisites**:
   - Git repository is clean
   - Sufficient disk space (>10 GB)
   - Sufficient memory (>2 GB)
   - No corrupted worktrees

### Project-Orchestrator Spawning

The `/roadmap orchestrate` command spawns a dedicated project-orchestrator agent:

**Agent Prompt** (simplified):
```python
"""
You are the Project-Orchestrator for this codebase.

Current State:
- Active: {active_count} / {max_concurrent}
- Capacity: {capacity_available}
- Queued: {queued_count} issues

Your Mission:
1. Analyze capacity and roadmap
2. Select highest-priority issues (up to capacity_available)
3. Request user approval for spawning
4. Spawn approved issue-orchestrators
5. Monitor progress and manage capacity
6. Auto-spawn when capacity frees

Proceed with state analysis and issue selection.
"""
```

### Issue Selection and Spawning

#### Step 1: Priority Analysis

The project-orchestrator calculates priority scores for all queued issues:

```
For each queued issue:
  score = base_priority
        + roadmap_alignment_bonus
        + blocking_issues_bonus
        + age_bonus
        - unmet_dependencies_penalty
```

**Example Calculation**:
```
Issue #70: User preferences
  Base (high):         +75
  Roadmap (focus):     +50
  Blocks 2 issues:     +20
  Age (3 days):        +3
  ─────────────────────────
  Total:               148
```

#### Step 2: Selection Plan

The project-orchestrator presents a selection plan:

```
Selection Plan (Capacity: 3 available):

Selected Issues:
1. #70: User preferences (high, score=148)
   - Blocks #71 and #72
   - In current roadmap focus area
   - 3 days in queue

2. #71: Search feature (medium, score=95)
   - User-facing feature
   - In current roadmap focus
   - 1 day in queue

3. #72: Performance tuning (low, score=62)
   - Technical debt
   - Has capacity
   - 5 days in queue

Rationale:
- #70 is highest priority (blocks 2 other issues)
- #71 is user-facing and in current focus
- #72 fills remaining capacity, addresses technical debt

Resource Impact:
- Memory: +1536 MB → 1536 MB / 2048 MB (75%)
- Disk: +9 GB → 9 GB / 10 GB (90%)
- Concurrent: 3 / 3 (100% capacity)

Approve spawning? [y/n]:
```

#### Step 3: User Approval

The project-orchestrator **blocks** waiting for explicit user approval:

```bash
# User response:
y  # Approve

# Or:
n  # Reject

# Or:
partial: 70,71  # Approve only specific issues
```

#### Step 4: Spawning Loop

For each approved issue, the project-orchestrator:

1. **Create Worktree**:
   ```bash
   git worktree add -b issue-70-user-preferences worktrees/issue-70-user-preferences
   ```

2. **Initialize Session Log**:
   ```bash
   mkdir -p worktrees/issue-70-user-preferences/.context
   cat > worktrees/issue-70-user-preferences/.context/session-log.xml <<'EOF'
   <?xml version="1.0" encoding="UTF-8"?>
   <session issue="70" start="2025-10-17T23:00:00Z" worktree="...">
     <phases>
       <phase name="discussion" status="in_progress" start="2025-10-17T23:00:00Z" end=""/>
       ...
     </phases>
   </session>
   EOF
   ```

3. **Spawn Issue-Orchestrator**:
   ```python
   Task(
       subagent_type="issue-orchestrator",
       description="Orchestrate issue #70: User preferences",
       prompt=f"""
       You are an Issue-Orchestrator for Issue #70.

       Context:
       - Issue: #70 - User preferences storage
       - Priority: high
       - Worktree: worktrees/issue-70-user-preferences
       - Spec Path: docs/specs/issue-70-user-preferences.spec.md

       Begin: Load session-log.xml and start discussion phase.
       """
   )
   ```

4. **Update State**:
   ```bash
   ./scripts/orchestrator-manager.sh spawn 70 \
     --priority=high \
     --title="User preferences storage" \
     --worktree=worktrees/issue-70-user-preferences
   ```

#### Step 5: Spawning Complete

After all spawns complete:

```
Successfully spawned 3 issue-orchestrators:
  ✓ #70: User preferences (worktrees/issue-70-user-preferences)
  ✓ #71: Search feature (worktrees/issue-71-search-feature)
  ✓ #72: Performance tuning (worktrees/issue-72-performance)

Active Orchestrations: 3 / 3 (FULL CAPACITY)

Entering monitoring mode...
```

### Progress Monitoring

The project-orchestrator enters a continuous monitoring loop:

```python
while True:
    # Poll every 30 seconds
    sleep(30)

    # Read state
    state = compute_state("active-orchestrations.xml")

    for orchestration in state.active:
        # Read session log
        session_log = f"{orchestration.worktree}/.context/session-log.xml"
        progress = parse_session_log(session_log)

        # Detect phase transitions
        if progress.phase != orchestration.phase:
            update_orchestration(orchestration.issue, phase=progress.phase)

        # Detect completion
        if progress.phase == "complete" and progress.pr_created:
            complete_orchestration(orchestration.issue)
            print(f"Issue #{orchestration.issue} completed! PR #{progress.pr_number} created.")

        # Detect errors
        if progress.has_errors:
            log_error(orchestration.issue, progress.error)

        # Update progress
        update_progress(
            orchestration.issue,
            tasks_completed=progress.tasks_completed,
            tasks_total=progress.tasks_total
        )
```

**Monitoring Output**:
```
[23:05:00] Monitoring 3 active orchestrations...
[23:05:00] #70: discussion phase, 10% complete (spec creation)
[23:05:00] #71: discussion phase, 5% complete (spec creation)
[23:05:00] #72: discussion phase, 5% complete (spec creation)

[23:05:30] #70: discussion phase, 25% complete (resolving DEBATE markers)
[23:05:30] #71: discussion phase, 15% complete (resolving DEBATE markers)
[23:05:30] #72: discussion phase, 10% complete (finalizing spec)

...
```

### Completion Handling

When an orchestration completes:

1. **Detect Completion**:
   ```python
   if orchestration.phase == "complete" and orchestration.pr_created:
       # Orchestration is complete
   ```

2. **Move to History**:
   ```bash
   ./scripts/orchestrator-manager.sh complete 70 \
     --pr-number=73 \
     --outcome=success \
     --cycle-time-minutes=185
   ```

3. **Update Metrics**:
   - Increment `total_completed`
   - Update `average_cycle_time_minutes`
   - Add to history section

4. **Free Capacity**:
   ```python
   capacity_available += 1  # Now 1 / 3 available
   ```

5. **Auto-Spawn Next Issue**:
   ```python
   if capacity_available > 0 and len(queued_issues) > 0:
       # Select next highest-priority issue
       next_issue = select_next_issues(queued_issues, capacity=1)

       # Request approval
       approve = request_user_approval(next_issue)

       if approve:
           spawn_issue_orchestrator(next_issue)
   ```

**Auto-Spawn Output**:
```
[00:15:00] Issue #70 completed! (PR #73 created)
[00:15:00] Capacity freed: 2 / 3 active (1 available)
[00:15:01] Analyzing queue for next issue...
[00:15:02] Selected: #74 [medium] API refactor (score=85)
[00:15:02] Request approval to spawn #74? [y/n]: y
[00:15:03] Spawning #74...
[00:15:15] Successfully spawned #74
[00:15:15] Capacity: 3 / 3 (FULL)
```

### Completion Scenarios

#### Scenario A: All Issues Complete

```
All queued issues completed!

Summary:
- Spawned: 5 issues
- Completed: 5 issues (100% success)
- Average Cycle Time: 3.8 hours
- Total Time: 12 hours

PRs Created:
- #73: User preferences
- #74: Search feature
- #75: Performance tuning
- #76: API refactor
- #77: Dashboard redesign

Project-orchestrator exiting. Excellent work!
```

#### Scenario B: Queue Exhausted

```
Queue empty, all active orchestrations still running.

Active:
- #71: execute phase (75% complete, ~1h remaining)
- #72: validate phase (90% complete, ~30m remaining)

Entering wait mode. Will auto-spawn when:
1. New issues added to roadmap queue
2. Active orchestrations complete
```

#### Scenario C: Manual Intervention

```
User requested pause.

Current State:
- Active: 3 / 3
- Queued: 2

Saving state to .orchestration/active-orchestrations.xml...
Project-orchestrator paused.

To resume: /roadmap orchestrate
```

## Practical Examples

### Example 1: First-Time Orchestration (0/3 Capacity)

**Scenario**: Starting from clean state, no active orchestrations.

**Setup**:
```bash
# Verify clean state
./scripts/orchestrator-manager.sh status
# Output: Active: 0 / 3, Capacity: 3
```

**Execution**:
```bash
/roadmap orchestrate
```

**Output**:
```
Project-Orchestrator: Initializing...
Loading state from .orchestration/active-orchestrations.xml
Current capacity: 0 / 3 (3 available)

Analyzing roadmap queue...
Found 5 queued issues:
  #67 [critical] Fix auth bug (score: 148)
  #68 [high] Add search (score: 95)
  #69 [medium] Performance (score: 62)
  #70 [low] Refactor API (score: 35)
  #71 [low] Update docs (score: 28)

Selection Plan (Capacity: 3):
  1. #67: Fix auth bug (critical, blocks 2 issues)
  2. #68: Add search (high, in current focus)
  3. #69: Performance (medium, technical debt)

Resource Impact:
  Memory: +1536 MB (75% of limit)
  Disk: +9 GB (90% of limit)
  Concurrent: 3 / 3 (full capacity)

Approve spawning? [y/n]: y

Spawning #67...
  ✓ Worktree created
  ✓ Session log initialized
  ✓ Issue-orchestrator spawned

Spawning #68...
  ✓ Worktree created
  ✓ Session log initialized
  ✓ Issue-orchestrator spawned

Spawning #69...
  ✓ Worktree created
  ✓ Session log initialized
  ✓ Issue-orchestrator spawned

Successfully spawned 3 orchestrations.
Entering monitoring mode...
```

**Result**:
- 3 orchestrations active
- Queue has 2 remaining issues (#70, #71)
- Capacity full
- Monitoring begins

**Outcome**: All 3 issues progressing through discussion → execute → validate → compact → complete.

---

### Example 2: Partial Capacity (1/3 → 3/3)

**Scenario**: 1 orchestration already active, 2 capacity slots available.

**Setup**:
```bash
./scripts/orchestrator-manager.sh status
# Output: Active: 1 / 3 (#67 in execute phase), Capacity: 2
```

**Execution**:
```bash
/roadmap orchestrate
```

**Output**:
```
Project-Orchestrator: Initializing...
Current capacity: 1 / 3 (2 available)

Active Orchestrations:
  #67 [critical] Fix auth bug (execute phase, 60% complete)

Analyzing queue...
Found 4 queued issues.

Selection Plan (Capacity: 2):
  1. #68: Add search (high, score=95)
  2. #69: Performance (medium, score=62)

Approve spawning? [y/n]: y

Spawning #68...
  ✓ Issue-orchestrator spawned

Spawning #69...
  ✓ Issue-orchestrator spawned

Active: 3 / 3 (FULL)
Monitoring...
```

**Result**:
- Now 3 orchestrations active (#67, #68, #69)
- Capacity full
- #67 continues uninterrupted

**Outcome**: System fills to capacity, maximizing throughput.

---

### Example 3: Queue Management (3/3 Capacity, Prioritization)

**Scenario**: Capacity full, new high-priority issue added to queue.

**Setup**:
```bash
# Full capacity
./scripts/orchestrator-manager.sh status
# Output: Active: 3 / 3, Queued: 5

# Add critical issue to roadmap
echo "1. Issue #75: Critical security patch (Critical)" >> .orchestration/roadmap.md
```

**Execution**:
```bash
/roadmap orchestrate
```

**Output**:
```
Project-Orchestrator: Initializing...
Current capacity: 3 / 3 (FULL)

Cannot spawn new orchestrations (at max capacity).

Active:
  #67 [critical] Fix auth bug (validate, 85% - est. 30m remaining)
  #68 [high] Add search (execute, 70% - est. 2h remaining)
  #69 [medium] Performance (execute, 55% - est. 3h remaining)

Queue (6 issues):
  #75 [critical] Security patch (score: 155) ← NEW, HIGHEST PRIORITY
  #70 [low] Refactor API (score: 35)
  #71 [low] Update docs (score: 28)
  ...

Entering monitoring mode. Will auto-spawn #75 when capacity frees.

[Monitoring...]
[00:30:15] Issue #67 completed! (PR #72)
[00:30:15] Capacity freed: 2 / 3 (1 available)
[00:30:16] Highest priority queued: #75 [critical] Security patch
[00:30:16] Request approval to spawn #75? [y/n]: y
[00:30:17] Spawning #75...
[00:30:30] Active: 3 / 3 (FULL)
```

**Result**:
- Critical issue #75 spawned immediately when capacity freed
- Lower-priority issues (#70, #71) remain queued
- Priority-based selection ensures critical work happens first

**Outcome**: Dynamic prioritization ensures urgent work gets capacity.

---

### Example 4: Error Recovery and Retry

**Scenario**: Orchestration encounters error, auto-recovery attempted.

**Setup**:
```bash
# Active orchestration
./scripts/orchestrator-manager.sh status
# #67: execute phase, 60% complete
```

**Error Occurs**:
```
[22:45:00] Issue #67: Error detected
[22:45:00] Type: validation_failed
[22:45:00] Message: Unit tests failing after task #3
[22:45:00] Severity: medium
```

**Auto-Recovery Attempt**:
```
[22:45:01] Loading error patterns...
[22:45:01] Matched pattern: validation_spec_mismatch
[22:45:01] Pattern auto_recoverable: false (requires human intervention)
[22:45:01] Requesting human intervention...

Error Report:
  Issue: #67 - Fix auth bug
  Phase: execute
  Error: validation_failed
  Details: Unit tests failing in test_oauth_refresh()

  Validation Report:
    Expected: OAuth token refresh succeeds
    Actual: Token refresh returns 401 Unauthorized

  Suggested Actions:
    1. Review implementation in worktrees/issue-67/src/auth/oauth.ts
    2. Check token refresh endpoint configuration
    3. Fix implementation
    4. Re-run validation

Approve fixes and retry? [y/n/abort]:
```

**User Response**:
```bash
y  # Approve fixes
```

**Recovery**:
```
[22:50:00] User approved fixes
[22:50:00] Spawning implement-agent to fix validation errors...
[22:55:00] Fixes implemented
[22:55:00] Re-running validation...
[22:56:00] Validation passed! ✓
[22:56:00] Issue #67 resuming normal flow
[22:56:00] Updating error pattern library with recovery steps
```

**Result**:
- Error logged
- Pattern matched
- Human intervention requested
- User approved fixes
- Auto-recovery successful
- Error pattern updated for future

**Outcome**: Orchestration recovers and continues, organizational learning captured.

## Troubleshooting

### Capacity Issues

#### Symptom: "Cannot spawn, capacity full"

**Cause**: All 3 orchestration slots occupied.

**Diagnosis**:
```bash
./scripts/orchestrator-manager.sh status
# Check which orchestrations are active
```

**Resolution Options**:

1. **Wait for completion** (recommended):
   - Monitor progress
   - Wait for natural completion
   - Auto-spawn will handle next issues

2. **Manually complete stuck orchestration**:
   ```bash
   # If an orchestration appears stuck (no progress >1 hour)
   cd worktrees/issue-67
   cat .context/session-log.xml  # Check for blockers

   # If safe to complete manually:
   cd ../..
   ./scripts/orchestrator-manager.sh complete 67 --pr-number=72 --outcome=success
   ```

3. **Abort failed orchestration**:
   ```bash
   # If orchestration has unrecoverable errors
   ./scripts/orchestrator-manager.sh abort 67
   # Frees capacity immediately
   ```

4. **Increase max_concurrent**:
   ```bash
   # Edit state file (CAUTION: may exceed resources)
   vim .orchestration/active-orchestrations.xml
   # Change <max_concurrent>3</max_concurrent> to higher value
   ```

---

### State Corruption

#### Symptom: State file XML parsing errors

**Cause**: Manual edits, disk corruption, or concurrent writes.

**Diagnosis**:
```bash
# Validate XML syntax
xmllint --noout .orchestration/active-orchestrations.xml

# Check for corruption
cat .orchestration/active-orchestrations.xml | grep -i "error"
```

**Resolution**:

1. **Restore from backup** (if available):
   ```bash
   ls -la .orchestration/*.bak
   cp .orchestration/active-orchestrations.xml.bak .orchestration/active-orchestrations.xml
   ```

2. **Rebuild from session logs**:
   ```bash
   # Script to reconstruct state from worktree session logs
   ./scripts/rebuild-state.sh --from-session-logs
   ```

3. **Manual repair**:
   ```bash
   # Edit XML carefully
   vim .orchestration/active-orchestrations.xml
   # Fix syntax errors
   # Validate with xmllint
   ```

4. **Reinitialize** (LAST RESORT - loses history):
   ```bash
   # Backup old state
   mv .orchestration/active-orchestrations.xml .orchestration/active-orchestrations.xml.corrupt

   # Initialize fresh
   ./scripts/orchestrator-manager.sh init --force
   ```

---

### Spawn Failures

#### Symptom: Spawning fails with "worktree already exists"

**Cause**: Stale worktree from previous failed orchestration.

**Diagnosis**:
```bash
git worktree list
# Check for worktree at path
```

**Resolution**:
```bash
# Remove stale worktree
git worktree remove worktrees/issue-67 --force

# Retry orchestration
/roadmap orchestrate
```

---

#### Symptom: Spawning fails with "spec file not found"

**Cause**: Spec not created yet, or path incorrect.

**Resolution**:
```bash
# Check if spec exists
ls -la docs/specs/issue-67-*.spec.md

# If missing, create spec first:
/spec create 67

# Then retry orchestration
/roadmap orchestrate
```

---

### Progress Tracking Issues

#### Symptom: Orchestration stuck (no progress >1 hour)

**Cause**: Blocking action, approval needed, or agent error.

**Diagnosis**:
```bash
cd worktrees/issue-67
cat .context/session-log.xml | grep -i "blocking\|error\|approval"
```

**Common Causes**:

1. **Approval Required**:
   ```xml
   <checkpoints>
     <spec_finalized approved="false" ts=""/>
   </checkpoints>
   ```
   **Resolution**: Manually approve in worktree session

2. **Blocking Action**:
   ```xml
   <blocking_actions>
     <action>User must review validation report</action>
   </blocking_actions>
   ```
   **Resolution**: Complete blocking action

3. **Agent Error** (not logged):
   ```bash
   # Check agent logs
   tail -f .context/agent.log
   ```
   **Resolution**: Restart agent or manually advance

---

#### Symptom: Progress percentage not updating

**Cause**: Session log not being updated by orchestrator.

**Resolution**:
```bash
# Manually update progress
./scripts/orchestrator-manager.sh update 67 \
  --phase execute \
  --tasks-completed 4 \
  --tasks-total 5
```

---

### Resource Exhaustion

#### Symptom: System slow, high CPU/memory usage

**Cause**: Too many concurrent orchestrations or resource leak.

**Diagnosis**:
```bash
# Check system resources
top
df -h  # Disk
free -h  # Memory

# Check orchestration resource usage
./scripts/orchestrator-manager.sh status --resources
```

**Resolution**:

1. **Reduce concurrent orchestrations**:
   ```bash
   # Complete/abort some orchestrations
   ./scripts/orchestrator-manager.sh abort 69
   ```

2. **Lower max_concurrent**:
   ```bash
   # Edit state file
   vim .orchestration/active-orchestrations.xml
   # Change to <max_concurrent>2</max_concurrent>
   ```

3. **Clean up worktrees**:
   ```bash
   # Remove completed worktrees
   git worktree remove worktrees/issue-67
   ```

---

### Integration Diagram: Data Flow

```
┌─────────────────────────────────────────────────────────────┐
│                      /roadmap orchestrate                    │
│                                                               │
│  User Command → Spawn project-orchestrator agent            │
└────────────────┬────────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────────┐
│              Project-Orchestrator Agent                      │
│                                                               │
│  1. Read: .orchestration/active-orchestrations.xml          │
│     ├─ Compute current capacity                             │
│     └─ Get active orchestrations                            │
│                                                               │
│  2. Read: .orchestration/roadmap.md                         │
│     └─ Load queued issues                                    │
│                                                               │
│  3. LLM Decision: select_next_issues()                      │
│     └─ Priority scoring + selection                          │
│                                                               │
│  4. Human Approval: request_user_approval()                 │
│     └─ Block until y/n                                       │
│                                                               │
│  5. For each approved issue:                                │
│     ├─ git worktree add (new worktree)                      │
│     ├─ Initialize .context/session-log.xml                  │
│     ├─ Spawn issue-orchestrator via Task tool               │
│     └─ Update active-orchestrations.xml                     │
│                                                               │
│  6. Monitoring Loop (every 30s):                            │
│     ├─ Read each session-log.xml                            │
│     ├─ Detect phase transitions                             │
│     ├─ Detect completions                                   │
│     ├─ Detect errors                                        │
│     └─ Update active-orchestrations.xml                     │
└────────────────┬────────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────────┐
│            Issue-Orchestrator Agents (Level 2)              │
│                                                               │
│  Per Issue (#67, #68, #69):                                 │
│  ├─ Read: .context/session-log.xml                          │
│  ├─ Determine current phase                                 │
│  ├─ Spawn phase agents (spec-agent, task-decomposer, etc.) │
│  ├─ Update session-log.xml with progress                    │
│  └─ Report completion when PR created                       │
└─────────────────────────────────────────────────────────────┘

Data Stores:
  .orchestration/active-orchestrations.xml ← Project-level state
  .context/session-log.xml (per worktree)  ← Issue-level state
  .orchestration/roadmap.md                ← Queue (read-only)
  .orchestration/orchestration-errors.xml  ← Error patterns
```

## 12-Factor Compliance

### Factor 1: Own Agent Definition ✅
- Complete behavioral specifications for all three levels
- Clear boundaries between strategic (project), tactical (issue), and execution (phase) agents
- Explicit spawning protocols at each level

### Factor 2: Own Prompts ✅
- Project-orchestrator builds explicit prompts for issue-orchestrators
- Issue-orchestrators build explicit prompts for phase agents
- No reliance on framework interpretation at any level
- All spawned agents receive structured context

### Factor 3: Own Context ✅
- Project level: .orchestration/active-orchestrations.xml
- Issue level: .context/session-log.xml (per worktree)
- Token-efficient XML format with XSD schema validation
- Hierarchical context: each level owns its state

### Factor 4: Own Instructions ✅
- Deterministic capacity checking before spawning
- Clear priority-based selection algorithm
- Explicit state update protocol via orchestrator-manager.sh
- No ambiguous "figure it out" behaviors at any level

### Factor 5: Unify State ✅
- Single source of truth at each level
- Project: active-orchestrations.xml
- Issue: session-log.xml
- State computed from XML, never improvised
- Hierarchical state: project tracks issues, issues track tasks

### Factor 7: Human-in-Loop ✅
- User invokes orchestration mode explicitly (`/roadmap orchestrate`)
- Project-orchestrator requests approval before spawning
- Issue-orchestrators request approval at phase transitions
- User can pause/resume/intervene at any level

### Factor 8: Own Control Flow ✅
- Deterministic state machine via orchestrator-manager.sh
- Pure functions for all state transitions
- No internal state, all state in XML
- Predictable orchestration lifecycle

### Factor 11: Results Focus ✅
- Structured status reports at all levels
- Clear metrics: spawn rate, completion rate, cycle time
- Progress tracking per orchestration
- Success/failure reporting with actionable recommendations

### Factor 12: Stateless Reducer ✅
- orchestrator-manager.sh operates as stateless reducer
- Takes current state + event → returns new state
- No side effects in state computation
- Testable state transitions

**Overall Compliance**: A (100%)

## Integration

### With Issue Orchestration System

Hierarchical orchestration builds on the existing issue orchestration system:

**Before (Issue #57)**:
- Manual `/issue-load` to initialize issue orchestration
- Single issue at a time
- No automatic capacity management

**After (Issue #66)**:
- Automatic spawning via `/roadmap orchestrate`
- Up to 3 concurrent issues
- Capacity-aware queue management
- Priority-based selection

### With Roadmap Management

The roadmap serves as the queue for hierarchical orchestration:

**Roadmap Structure** (.orchestration/roadmap.md):
```markdown
## Active Work
- Issue #67: Auth bug - execute phase

## Queued (Priority Order)
1. Issue #70: User preferences (High - blocks personalization)
2. Issue #71: Search feature (Medium - user request)
3. Issue #72: Performance (Low - technical debt)
```

Project-orchestrator reads this to determine what to spawn next.

### With Worktree Isolation

Each issue-orchestrator operates in its own worktree:
- Isolated git history
- No cross-worktree interference
- Parallel development without conflicts
- Clean state boundaries

## Error Handling

### Orchestration Errors

Logged to active-orchestrations.xml:
```xml
<error timestamp="2025-10-10T17:15:00Z" issue="67" phase="execute" severity="medium">
  <type>validation_failed</type>
  <message>Unit tests failing after task #3 implementation</message>
  <resolution>Re-ran task with adjusted constraints, tests passing</resolution>
  <pattern>test_failure_task_completion</pattern>
</error>
```

### Self-Healing

- Load error patterns from .orchestration/orchestration-errors.xml
- Include past error context in spawned agent prompts
- Suggest preventive measures based on patterns
- Update error patterns on resolution

### Recovery

**Issue-Orchestrator Fails**:
1. Log error to active-orchestrations.xml
2. Notify user
3. Options: Retry / Pause / Abort
4. Free capacity if aborted

**Resource Exhaustion**:
1. Identify highest resource consumer
2. Warn user
3. Suggest pausing low-priority orchestration
4. Wait for capacity before spawning new orchestrations

## Metrics

### Orchestration Metrics

Tracked in active-orchestrations.xml metadata:
- **total_spawned**: Total issue-orchestrators ever spawned
- **total_completed**: Successfully completed orchestrations
- **total_failed**: Failed orchestrations
- **average_cycle_time_minutes**: Average time from spawn to PR

### Performance Targets

- **Success Rate**: >75% (issues completing without failure)
- **Cycle Time**: <8 hours (spawn to PR ready)
- **Capacity Utilization**: >80% (average concurrent orchestrations)
- **Autonomous Completion**: >90% (without user intervention)

### Example Report

```markdown
## Orchestration Metrics (Last 7 Days)

- Issues Spawned: 5
- Issues Completed: 4
- Average Cycle Time: 4.5 hours
- Success Rate: 80% (4/5)
- Average Capacity Used: 2.1 / 3 (70%)

## Performance Analysis
✅ Good cycle time (target: <8 hours)
✅ High success rate (target: >75%)
🟡 Capacity underutilized (target: >80%)

## Recommendation
System has capacity for higher throughput. Consider queuing more issues.
```

## Testing

### Integration Test

Run comprehensive integration test:
```bash
./tests/integration/test_hierarchical_orchestration.sh
```

Tests:
1. Initial state verification
2. Spawn operation (issue-orchestrator creation)
3. Update operation (progress tracking)
4. Complete operation (move to history)
5. Project-level state computation
6. Status reporting
7. Capacity enforcement (max 3 concurrent)

### Manual Testing

1. **Spawn orchestration**:
   ```bash
   /roadmap orchestrate
   # Should show capacity check and spawn issue-orchestrator
   ```

2. **Monitor progress**:
   ```bash
   ./scripts/orchestrator-manager.sh status
   # Should show active orchestrations with progress
   ```

3. **Check capacity**:
   ```bash
   python3 scripts/compute-state.py --level=project
   # Should return JSON with capacity status
   ```

4. **Complete orchestration**:
   ```bash
   # After issue-orchestrator creates PR
   ./scripts/orchestrator-manager.sh complete 67 --pr-number 69
   # Should move orchestration to history
   ```

## Files

### Core Components

- `agents/project-orchestrator.md` - Strategic orchestrator (Level 1)
- `agents/issue-orchestrator.md` - Tactical orchestrator (Level 2)
- `.orchestration/active-orchestrations.xml` - Project-level state
- `.orchestration/schemas/active-orchestrations.xsd` - State schema
- `scripts/orchestrator-manager.sh` - Deterministic state machine
- `scripts/compute-state.py` - State computation (issue + project level)
- `commands/roadmap.sh` - Roadmap command with orchestrate mode

### Documentation

- `docs/specs/issue-66-implement-hierarchical.spec.md` - Full specification
- `docs/orchestration/hierarchical-orchestration.md` - This document
- `tests/integration/test_hierarchical_orchestration.sh` - Integration test

## Future Enhancements

1. **Dynamic Resource Limits**: Adjust max_concurrent based on system load
2. **Dependency Resolution**: Automatically sequence issues based on dependencies
3. **Parallel Phase Execution**: Run non-conflicting phases in parallel
4. **Checkpoint/Resume**: Resume interrupted orchestrations
5. **Resource Pooling**: Share resources between orchestrations
6. **Priority Adjustment**: Dynamically adjust priority based on blocking

## References

- **Issue #57**: Initial issue orchestration system
- **Issue #61**: Project-orchestrator hardening
- **Issue #66**: Hierarchical orchestration (this feature)
- **12-Factor Agents**: https://docs.boundaryml.com/12-factor-agents
- **Factor 2 (Own Prompts)**: Explicit prompt construction
- **Factor 8 (Own Control Flow)**: Deterministic state machines
- **Factor 12 (Stateless Reducer)**: Pure functions for state transitions
