# Hierarchical Orchestration - Usage Guide

## Quick Start

### 1. Start Autonomous Orchestration

```bash
/roadmap orchestrate
```

This spawns the project-orchestrator agent which will:
- Check current capacity (max 3 concurrent issues)
- Analyze `.orchestration/roadmap.md` for queued issues
- Select highest-priority issues
- Spawn issue-orchestrator agents for each
- Monitor progress autonomously

### 2. Monitor Progress

```bash
# View orchestration status
./scripts/orchestrator-manager.sh status

# Check project-level state
python3 scripts/compute-state.py --level=project

# View active orchestrations XML
cat .orchestration/active-orchestrations.xml
```

### 3. Manual Operations

```bash
# Spawn orchestration for specific issue
./scripts/orchestrator-manager.sh spawn 67

# Update progress manually
./scripts/orchestrator-manager.sh update --issue 67 --phase execute --tasks-completed 3 --tasks-total 5

# Mark complete manually
./scripts/orchestrator-manager.sh complete 67 --pr-number 70 --cycle-time-minutes 120
```

## Command Reference

### orchestrator-manager.sh

**Spawn Operation:**
```bash
# Basic (fetches details from GitHub)
./scripts/orchestrator-manager.sh spawn <issue_number>

# With explicit details
./scripts/orchestrator-manager.sh spawn \
  --issue 67 \
  --title "Fix bug" \
  --priority critical \
  --worktree worktrees/issue-67
```

**Update Operation:**
```bash
./scripts/orchestrator-manager.sh update \
  --issue 67 \
  --phase execute \
  --tasks-completed 3 \
  --tasks-total 5 \
  --current-task "Implementing feature X"
```

**Complete Operation:**
```bash
./scripts/orchestrator-manager.sh complete 67 \
  --pr-number 70 \
  --cycle-time-minutes 120 \
  --outcome success
```

**Status Operation:**
```bash
./scripts/orchestrator-manager.sh status
```

### compute-state.py

**Project-Level State:**
```bash
python3 scripts/compute-state.py --level=project

# Output:
{
  "level": "project",
  "active_orchestrations": [...],
  "capacity": {
    "current": 2,
    "max": 3,
    "available": 1
  },
  "metrics": {
    "total_spawned": 5,
    "total_completed": 3
  }
}
```

**Issue-Level State:**
```bash
cd worktrees/issue-67
python3 ../../scripts/compute-state.py --level=issue
```

## Typical Workflows

### Autonomous Workflow (Recommended)

1. **User initiates:**
   ```bash
   /roadmap orchestrate
   ```

2. **Project-orchestrator autonomously:**
   - Spawns issue-orchestrators for top 3 issues
   - Monitors progress
   - Spawns new orchestrators as capacity frees

3. **Issue-orchestrators autonomously:**
   - Discussion: Create/finalize spec
   - Execute: Decompose and implement tasks
   - Validate: Run validation checks
   - Compact: Extract organizational learning
   - Complete: Create PR

4. **Hooks automatically:**
   - Mark orchestration complete
   - Update roadmap.md
   - Track metrics

### Manual Workflow (Override)

1. **Spawn orchestration:**
   ```bash
   ./scripts/orchestrator-manager.sh spawn 67
   ```

2. **Load issue manually:**
   ```bash
   /issue-load 67
   ```

3. **Work through phases:**
   ```bash
   /spec
   /decompose
   # ... implement ...
   /validate
   /compact-issue
   ```

4. **Update progress as you go:**
   ```bash
   ./scripts/orchestrator-manager.sh update --issue 67 --phase execute --tasks-completed 3
   ```

5. **Mark complete:**
   ```bash
   ./scripts/orchestrator-manager.sh complete 67 --pr-number 70
   ```

## State Management

### Active Orchestrations

**Location:** `.orchestration/active-orchestrations.xml`

**Structure:**
```xml
<active-orchestrations>
  <metadata>
    <limits>
      <max_concurrent>3</max_concurrent>
    </limits>
    <metrics>
      <total_spawned>5</total_spawned>
      <total_completed>3</total_completed>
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

  <history>
    <orchestration issue="65" status="completed" pr_number="70" .../>
- Wait for completion or manually complete an orchestration

## Troubleshooting

### Issue: Orchestration not spawning

**Check capacity:**
```bash
./scripts/orchestrator-manager.sh status
# Look for "Active: X / 3"
```

**Solution:** Wait for completion or manually complete:
```bash
./scripts/orchestrator-manager.sh complete <issue> --outcome success
```

### Issue: Progress not updating

**Check state file:**
```bash
cat .orchestration/active-orchestrations.xml | grep "issue=\"67\""
```

**Manual update:**
```bash
./scripts/orchestrator-manager.sh update --issue 67 --phase execute
```

### Issue: Hook not running

**Check hook exists and is executable:**
```bash
ls -la hooks/post-compact-orchestration.sh
chmod +x hooks/post-compact-orchestration.sh
```

**Test hook manually:**
```bash

### Example 1: Start 3 Issues in Parallel

```bash
/roadmap orchestrate

# Project-orchestrator spawns:
# - Issue #67 (critical priority)
# - Issue #68 (high priority)
# - Issue #69 (medium priority)

# Monitor:
./scripts/orchestrator-manager.sh status
# Output:
# Active: 3 / 3
#   #67 [critical] Fix bug (execute phase, 60% complete)
#   #68 [high] Add feature (discussion phase, 10% complete)
#   #69 [medium] Refactor (validate phase, 85% complete)
```

### Example 2: Manual Spawn and Track

```bash
# Spawn orchestration
./scripts/orchestrator-manager.sh spawn 70 \
  --title "Implement login" \
  --priority high

# Work on issue
/issue-load 70
/spec
# ... create spec ...

# Update progress
./scripts/orchestrator-manager.sh update \
  --issue 70 \
  --phase discussion \
  --current-task "Finalizing specification"

# Transition to execute
./scripts/orchestrator-manager.sh update \
  --issue 70 \
  --phase execute \
  --tasks-total 8

# Complete
./scripts/orchestrator-manager.sh complete 70 \
  --pr-number 75 \
  --cycle-time-minutes 180
```

### Example 3: Query State

```bash
# Get project state
STATE=$(python3 scripts/compute-state.py --level=project)

# Check if can spawn
echo $STATE | jq '.capacity.available'
# Output: 1

# List active issues
echo $STATE | jq '.active_orchestrations[].issue'
# Output: 67 68 69
```

## Complete Workflow Examples

### Complete Workflow 1: From `/roadmap orchestrate` to PR Merge

**Objective**: Full autonomous orchestration from start to finish.

#### Step 1: Initial State

```bash
# Verify prerequisites
cd ~/my-project
git status  # Ensure clean repository
./scripts/orchestrator-manager.sh status
# Output: Active: 0 / 3, Capacity: 3

# Check roadmap
cat .orchestration/roadmap.md
# Shows: 5 queued issues
```

#### Step 2: Invoke Orchestration

```bash
/roadmap orchestrate
```

**Output**:
```
Project-Orchestrator: Initializing...
Capacity: 0 / 3 (3 available)

Selected Issues:
1. #67: Fix auth bug (critical, score=148)
2. #68: Add search (high, score=95)
3. #69: Performance tuning (medium, score=62)

Approve spawning? [y/n]: y

Spawning #67... ✓
Spawning #68... ✓
Spawning #69... ✓

Active: 3 / 3 (FULL)
Monitoring...
```

#### Step 3: Monitoring Progress

```bash
# Check status periodically
./scripts/orchestrator-manager.sh status
```

**Example Output** (after 2 hours):
```
Active: 3 / 3
  #67 [critical] Fix auth bug (execute, 75% - 4/5 tasks)
  #68 [high] Add search (discussion, 60% - finalizing spec)
  #69 [medium] Performance (validate, 90% - testing)

Queued: 2 issues
History: 0 completed
```

#### Step 4: First Completion

**Issue #69 completes**:
```
[15:30:00] Issue #69 completed! PR #72 created.
[15:30:01] Capacity freed: 2 / 3 (1 available)
[15:30:02] Auto-selecting next issue...
[15:30:02] Selected: #70 [medium] API refactor
[15:30:02] Approve spawning #70? [y/n]: y
[15:30:03] Spawning #70...
[15:30:15] Active: 3 / 3 (FULL)
```

#### Step 5: Progress to Completion

**All issues complete over next 6 hours**:
```
[18:00:00] Issue #67 completed! PR #73 created.
[18:30:00] Issue #68 completed! PR #74 created.
[19:00:00] Issue #70 completed! PR #75 created.

Summary:
- Spawned: 4 issues
- Completed: 4 issues (100% success)
- Average Cycle Time: 3.5 hours
- Total Elapsed: 6.5 hours

PRs Ready for Review:
- PR #72: Performance tuning
- PR #73: Fix auth bug
- PR #74: Add search
- PR #75: API refactor
```

#### Step 6: PR Review and Merge

```bash
# Review PRs
gh pr list
gh pr view 72
gh pr view 73
# ... review code, tests, etc.

# Merge PRs
gh pr merge 72 --merge --delete-branch
gh pr merge 73 --merge --delete-branch
gh pr merge 74 --merge --delete-branch
gh pr merge 75 --merge --delete-branch
```

#### Step 7: Final State

```bash
./scripts/orchestrator-manager.sh status
```

**Output**:
```
Active: 0 / 3
Queued: 1 issue (#71)
History: 4 completed

Metrics (Last 7 Days):
- Total Spawned: 4
- Total Completed: 4
- Success Rate: 100%
- Average Cycle Time: 3.5 hours

All orchestrations complete!
```

**Result**: 4 issues fully implemented, validated, and merged autonomously in ~6.5 hours.

---

### Complete Workflow 2: Multi-Issue Parallel with Manual Intervention

**Objective**: Autonomous orchestration with manual intervention for error recovery.

#### Step 1: Start Orchestration

```bash
/roadmap orchestrate
# Spawns: #67, #68, #69
```

#### Step 2: Monitor Progress

```bash
# After 1 hour
./scripts/orchestrator-manager.sh status
```

**Output**:
```
Active: 3 / 3
  #67 [critical] Fix auth (execute, 60%)
  #68 [high] Add search (execute, 45%)
  #69 [medium] Performance (execute, 55%)
```

#### Step 3: Error Detected

**Issue #68 encounters validation error**:
```
[14:45:00] Issue #68: validation_failed
[14:45:00] Error: Unit tests failing in search module
[14:45:00] Auto-recovery: NOT ATTEMPTED (requires human review)

Error Report:
  Issue: #68 - Add search feature
  Phase: execute
  Error: 5 unit tests failing
  Details: test_search_results_pagination failing

Suggested Actions:
  1. Review test failures in worktrees/issue-68
  2. Fix implementation or update tests
  3. Re-run validation
  4. Continue orchestration

Intervention required.
```

#### Step 4: Manual Intervention

```bash
# Navigate to worktree
cd worktrees/issue-68-add-search

# Review error
cat .context/validation-report.md

# Check test failures
pnpm test src/search/__tests__/

# Fix implementation
vim src/search/pagination.ts
# ... fix bug ...

# Re-run tests
pnpm test
# All tests pass ✓

# Update orchestration
cd ../..
./scripts/orchestrator-manager.sh update 68 \
  --phase validate \
  --current-task "Re-running validation after fix"

# Manually advance to compact phase
cd worktrees/issue-68-add-search
/compact-issue
```

#### Step 5: Resume Autonomous Flow

**Issue #68 continues autonomously after fix**:
```
[15:15:00] Issue #68: Validation passed
[15:15:00] Continuing to compact phase...
[15:20:00] Issue #68: Compaction complete
[15:20:00] Issue #68: Creating PR...
[15:21:00] Issue #68 completed! PR #74 created.
```

#### Step 6: Other Issues Complete Normally

```
[15:30:00] Issue #67 completed! PR #73 created.
[16:00:00] Issue #69 completed! PR #75 created.

Summary:
- Spawned: 3 issues
- Completed: 3 issues (100% success)
- Errors: 1 (auto-recovered with manual intervention)
- Average Cycle Time: 4.2 hours
```

**Result**: All issues completed successfully despite encountering error. Manual intervention resolved blocker, orchestration resumed autonomously.

---

### Complete Workflow 3: Recovery from Errors

**Objective**: Handle multiple error scenarios and recover.

#### Scenario: Spawn Failure

**Error**:
```
[10:00:00] Spawning #67...
[10:00:05] ERROR: Worktree already exists at worktrees/issue-67-fix-auth
```

**Recovery**:
```bash
# Remove stale worktree
git worktree remove worktrees/issue-67-fix-auth --force

# Retry orchestration
/roadmap orchestrate
# Successfully spawns #67
```

#### Scenario: State Corruption

**Error**:
```
[11:00:00] ERROR: Failed to parse active-orchestrations.xml
[11:00:00] XML syntax error at line 45
```

**Recovery**:
```bash
# Validate XML
xmllint --noout .orchestration/active-orchestrations.xml
# Shows syntax error

# Restore from backup
cp .orchestration/active-orchestrations.xml.bak .orchestration/active-orchestrations.xml

# Verify
./scripts/orchestrator-manager.sh status
# Works ✓
```

#### Scenario: Stuck Orchestration

**Error**:
```
[12:00:00] Issue #67: No progress for 2 hours
[12:00:00] Phase: execute (60% complete)
[12:00:00] Status: STUCK
```

**Diagnosis**:
```bash
cd worktrees/issue-67-fix-auth
cat .context/session-log.xml | grep -i blocking
```

**Output**:
```xml
<blocking_actions>
  <action>Waiting for user approval to proceed with database migration</action>
</blocking_actions>
```

**Recovery**:
```bash
# Approve blocking action
vim .context/session-log.xml
# Remove blocking_actions entry or approve

# Or manually advance
cd ../..
./scripts/orchestrator-manager.sh update 67 \
  --phase validate \
  --current-task "Running validation after migration"

# Orchestration resumes
```

---

## Manual Intervention Points

### When to Manually Intervene

1. **Approval Required**:
   - Spec finalization (DEBATE markers need resolution)
   - Phase transitions (if approval gates enabled)
   - Risky operations (database migrations, breaking changes)

2. **Error Recovery**:
   - Validation failures
   - Implementation bugs
   - Integration issues
   - Novel errors not in pattern library

3. **Capacity Management**:
   - Abort low-priority orchestration to free capacity
   - Manually complete stuck orchestration
   - Override priority selection

4. **Quality Control**:
   - Review generated specs before implementation
   - Review PRs before auto-merge
   - Spot-check implementation quality

### How to Resume After Manual Intervention

#### Option 1: Update State and Continue

```bash
# After manual fix
./scripts/orchestrator-manager.sh update <issue> \
  --phase <current_phase> \
  --current-task "Resuming after manual fix"

# Orchestration continues from current point
```

#### Option 2: Manually Advance Phase

```bash
# Jump to next phase
cd worktrees/issue-<N>
/<next-phase-command>

# Examples:
/decompose  # Advance to execute
/validate   # Advance to validate
/compact-issue  # Advance to compact
```

#### Option 3: Complete Manually

```bash
# If manual completion is better
./scripts/orchestrator-manager.sh complete <issue> \
  --pr-number <N> \
  --outcome success

# Frees capacity immediately
```

### Manual Completion Override

**When to use**:
- Orchestration stuck beyond recovery
- Manual implementation faster
- Testing manual workflow

**How to use**:
```bash
# 1. Create PR manually
gh pr create --title "Fix bug" --body "..."
# Returns PR #72

# 2. Mark orchestration complete
./scripts/orchestrator-manager.sh complete 67 \
  --pr-number 72 \
  --outcome manual_completion \
  --cycle-time-minutes 120

# 3. Verify capacity freed
./scripts/orchestrator-manager.sh status
# Should show capacity available
```

### Emergency Abort

**When to use**:
- Unrecoverable error
- Resource exhaustion
- Need to free capacity immediately

**How to use**:
```bash
# Abort orchestration
./scripts/orchestrator-manager.sh abort <issue>

# Cleanup worktree
git worktree remove worktrees/issue-<N>

# Capacity freed immediately
./scripts/orchestrator-manager.sh status
# Shows capacity available
```

---

## Integration Points

### With GitHub Issues

```bash
# Orchestration automatically:
# 1. Fetches issue details from GitHub
# 2. Creates PR linked to issue
# 3. Updates issue comments with progress
# 4. Closes issue when PR merged

# Manual sync if needed:
gh issue view 67
gh issue edit 67 --add-label "in-progress"
```

### With Git Worktrees

```bash
# List all worktrees (including orchestrations)
git worktree list

# Access specific orchestration worktree
cd worktrees/issue-67-fix-auth

# Clean up completed worktrees
git worktree remove worktrees/issue-67-fix-auth
```

### With Roadmap

```bash
# Roadmap serves as queue
cat .orchestration/roadmap.md

# Add new issue to queue
echo "1. Issue #75: New feature (High)" >> .orchestration/roadmap.md

# Orchestrator auto-detects and spawns when capacity available
```

### With Compaction System

```bash
# Orchestration automatically triggers compaction on completion
# Compaction extracts organizational learning
# Learning committed to `.orchestration/archived-sessions/`

# Manual compaction if needed:
cd worktrees/issue-67
/compact-issue
```

---

## Advanced Usage

### Custom Priority Scoring

Edit priority algorithm in `scripts/select-next-issues.py`:

```python
def calculate_priority_score(issue):
    score = base_priority[issue.priority]

    # Custom bonuses
    if issue.has_label("customer-request"):
        score += 30

    if issue.milestone == "v1.0":
        score += 40

    return score
```

### Capacity Tuning

Adjust max_concurrent based on your system:

```bash
# For powerful systems (8+ cores, 16+ GB RAM)
vim .orchestration/active-orchestrations.xml
# Set <max_concurrent>5</max_concurrent>

# For resource-constrained systems
# Set <max_concurrent>2</max_concurrent>
```

### Metrics Dashboard

Create live dashboard:

```bash
# In separate terminal
watch -n 10 './scripts/orchestrator-manager.sh status'

# Or use tmux/zellij for persistent view
tmux new-session -d -s orchestration
tmux send-keys -t orchestration 'watch -n 10 "./scripts/orchestrator-manager.sh status"' C-m
tmux attach -t orchestration
```

---

## See Also

- [Hierarchical Orchestration Architecture](hierarchical-orchestration.md)
- [/roadmap orchestrate Reference](roadmap-orchestrate-reference.md)
- [Integration Testing Guide](testing-orchestration.md)
- [Orchestration Dashboard](orchestration-dashboard.md)
- [Compaction System](compaction-system.md)
