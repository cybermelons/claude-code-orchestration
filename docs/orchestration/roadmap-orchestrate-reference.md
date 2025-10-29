# `/roadmap orchestrate` Command Reference

**Status**: Complete
**Version**: 1.0
**12-Factor Compliance**: A (100%)

## Overview

The `/roadmap orchestrate` command spawns a project-orchestrator agent that autonomously manages concurrent issue orchestrations based on roadmap priorities and system capacity.

**Purpose**: Enable autonomous multi-issue development at scale.

**Key Features**:
- Capacity-aware spawning (configurable max concurrent limit)
- Priority-based issue selection from roadmap
- Approval gates for spawning decisions
- Continuous progress monitoring
- Error pattern recognition and self-healing
- Metrics tracking and reporting

## Command Syntax

```bash
# Interactive mode (default)
/roadmap orchestrate

# Non-interactive mode (auto-approve for CI/automation)
/roadmap orchestrate --auto-approve

# Dry-run mode (show what would be spawned without spawning)
/roadmap orchestrate --dry-run

# With capacity override
/roadmap orchestrate --max-concurrent=5
```

### Options

| Option | Description | Default |
|--------|-------------|---------|
| `--auto-approve` | Skip user approval for spawning | `false` |
| `--dry-run` | Show selection plan without spawning | `false` |
| `--max-concurrent=N` | Override max concurrent orchestrations | `3` |
| `--priority-threshold=LEVEL` | Only spawn issues at or above priority | `none` |
| `--queue-limit=N` | Maximum issues to select for spawning | `max_concurrent` |

## Project-Orchestrator Behavior

### Lifecycle

```
┌─────────────────────────────────────────────────────────┐
│  1. Initialization                                       │
│     - Load .orchestration/active-orchestrations.xml     │
│     - Compute current state                              │
│     - Check capacity                                     │
└────────────────┬────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────┐
│  2. Issue Selection (LLM Decision)                      │
│     - Load roadmap queue                                │
│     - Calculate priority scores                          │
│     - Select top N issues (N = capacity available)      │
└────────────────┬────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────┐
│  3. Approval Request (Human Checkpoint)                 │
│     - Present selection plan                            │
│     - Show rationale                                     │
│     - Block for user approval                            │
└────────────────┬────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────┐
│  4. Spawning (Deterministic Loop)                       │
│     - For each approved issue:                          │
│       - Create worktree                                 │
│       - Spawn issue-orchestrator via Task tool          │
│       - Update active-orchestrations.xml                │
└────────────────┬────────────────────────────────────────┘
                 ↓
┌─────────────────────────────────────────────────────────┐
│  5. Monitoring (Continuous)                             │
│     - Poll session logs every 30s                       │
│     - Detect completions                                │
│     - Detect errors/blockers                            │
│     - Report status to user                              │
│     - Free capacity on completion                       │
│     - Auto-spawn next issues when capacity available    │
└─────────────────────────────────────────────────────────┘
```

### State Machine

**States**:
- `initializing`: Loading state and checking capacity
- `selecting`: LLM reasoning about which issues to spawn
- `awaiting_approval`: Blocked waiting for user approval
- `spawning`: Creating worktrees and spawning orchestrators
- `monitoring`: Watching active orchestrations
- `idle`: No capacity available or no queued issues

**Transitions**:
- `initializing → selecting`: Capacity available AND queued issues exist
- `selecting → awaiting_approval`: Selection complete
- `awaiting_approval → spawning`: User approves
- `awaiting_approval → idle`: User rejects
- `spawning → monitoring`: All spawns complete (or errors logged)
- `monitoring → selecting`: Capacity freed (orchestration completes)
- `monitoring → idle`: No capacity AND no queued issues

## State Management Protocol

### active-orchestrations.xml Structure

```xml
<active-orchestrations version="1.0">
  <!-- Metadata -->
  <metadata>
    <limits>
      <max_concurrent>3</max_concurrent>
      <max_memory_mb>2048</max_memory_mb>
      <max_disk_gb>10</max_disk_gb>
      <max_cpu_percent>80</max_cpu_percent>
    </limits>
    <metrics>
      <total_spawned>15</total_spawned>
      <total_completed>12</total_completed>
      <total_failed>1</total_failed>
      <average_cycle_time_minutes>185</average_cycle_time_minutes>
      <last_updated>2025-10-17T23:00:00Z</last_updated>
    </metrics>
  </metadata>

  <!-- Active Orchestrations -->
  <orchestrations>
    <orchestration
      issue="67"
      status="active"
      phase="execute"
      priority="critical"
      spawned="2025-10-17T20:00:00Z"
      last_activity="2025-10-17T22:30:00Z">

      <worktree>worktrees/issue-67-fix-auth-bug</worktree>
      <spec>docs/specs/issue-67-fix-auth-bug.spec.md</spec>
      <session_log>.context/session-log.xml</session_log>

      <progress>
        <tasks_completed>3</tasks_completed>
        <tasks_total>5</tasks_total>
        <percent_complete>60</percent_complete>
        <current_task>Implement OAuth2 token refresh</current_task>
      </progress>

      <resources>
        <memory_mb>512</memory_mb>
        <disk_gb>2.1</disk_gb>
      </resources>
    </orchestration>

    <!-- More active orchestrations... -->
  </orchestrations>

  <!-- Queue -->
  <queue>
    <issue
      number="70"
      title="User preferences storage"
      priority="high"
      blocks="71,72"
      age_days="3"
      priority_score="138"/>
    <!-- More queued issues... -->
  </queue>

  <!-- History -->
  <history>
    <orchestration
      issue="65"
      status="completed"
      outcome="success"
      pr_number="66"
      spawned="2025-10-15T10:00:00Z"
      completed="2025-10-15T14:30:00Z"
      cycle_time_minutes="270"/>
    <!-- More historical records... -->
  </history>

  <!-- Errors -->
  <errors>
    <error
      timestamp="2025-10-16T15:22:00Z"
      issue="68"
      phase="validate"
      severity="medium"
      type="validation_failed"
      resolved="true">
      <message>Spec mismatch in AC3: Missing search pagination</message>
      <resolution>Updated implementation to add pagination, validation passed</resolution>
      <pattern_id>validation_spec_mismatch</pattern_id>
    </error>
  </errors>
</active-orchestrations>
```

### orchestrator-manager.sh Operations

**State Computation**:
```bash
# Read current state (stateless - always derived from XML)
./scripts/orchestrator-manager.sh status

# Compute state at project level
python3 scripts/compute-state.py --level=project
```

**State Mutation** (pure functions):
```bash
# Spawn new orchestration
./scripts/orchestrator-manager.sh spawn <issue_number> \
  --priority=<critical|high|medium|low> \
  --title="Issue title" \
  --worktree=<path>

# Update progress
./scripts/orchestrator-manager.sh update <issue_number> \
  --phase=<phase> \
  --tasks-completed=<N> \
  --tasks-total=<N> \
  --current-task="Task description"

# Complete orchestration
./scripts/orchestrator-manager.sh complete <issue_number> \
  --pr-number=<N> \
  --outcome=<success|failure> \
  --cycle-time-minutes=<N>

# Archive to history
./scripts/orchestrator-manager.sh archive <issue_number>

# Log error
./scripts/orchestrator-manager.sh error <issue_number> \
  --type=<error_type> \
  --message="Error description" \
  --severity=<low|medium|high|critical>
```

### compute-state.py

Returns computed state from active-orchestrations.xml:

```bash
python3 scripts/compute-state.py --level=project
```

**Output**:
```json
{
  "active_count": 2,
  "max_concurrent": 3,
  "capacity_available": 1,
  "can_spawn": true,
  "queued_count": 5,
  "active_orchestrations": [
    {
      "issue": 67,
      "phase": "execute",
      "progress": 60,
      "priority": "critical"
    }
  ],
  "queued_issues": [
    {
      "issue": 70,
      "priority": "high",
      "priority_score": 138,
      "blocks": [71, 72]
    }
  ],
  "metrics": {
    "success_rate": 0.92,
    "average_cycle_time_minutes": 185
  }
}
```

## Capacity Management

### Max Concurrent Enforcement

**Default Limit**: 3 concurrent issue-orchestrators

**Rationale**:
- Prevents resource exhaustion
- Maintains manageable context switching
- Ensures quality over quantity
- Allows for failure isolation

**Override**:
```bash
# Temporary override for current session
/roadmap orchestrate --max-concurrent=5

# Permanent override (edit XML)
vim .orchestration/active-orchestrations.xml
# Update <max_concurrent>5</max_concurrent>
```

### Resource Limits

**Memory**:
- Max total memory: 2048 MB
- Per-orchestration estimate: ~512 MB average
- Prevents spawning if total estimated memory exceeds limit

**Disk**:
- Max total disk: 10 GB
- Per-worktree estimate: ~2-3 GB average
- Checks available disk space before spawning

**CPU**:
- Max CPU utilization: 80%
- Monitors system CPU before spawning
- Warns if system is under heavy load

### Capacity Check Algorithm

```python
def can_spawn_more(state):
    """
    Deterministic capacity check.

    Returns: (can_spawn: bool, reason: str)
    """
    # Check concurrent limit
    if state.active_count >= state.max_concurrent:
        return (False, f"At max capacity ({state.active_count}/{state.max_concurrent})")

    # Check memory
    estimated_memory = sum(o.memory_mb for o in state.active) + 512  # +512 for new
    if estimated_memory > state.limits.max_memory_mb:
        return (False, f"Memory limit reached ({estimated_memory}/{state.limits.max_memory_mb} MB)")

    # Check disk
    estimated_disk = sum(o.disk_gb for o in state.active) + 3  # +3 GB for new
    if estimated_disk > state.limits.max_disk_gb:
        return (False, f"Disk limit reached ({estimated_disk}/{state.limits.max_disk_gb} GB)")

    # Check CPU
    current_cpu = get_system_cpu_percent()
    if current_cpu > state.limits.max_cpu_percent:
        return (False, f"System CPU too high ({current_cpu}% > {state.limits.max_cpu_percent}%)")

    # All checks passed
    return (True, "Capacity available")
```

## Priority Algorithm

### Priority Score Calculation

```python
def calculate_priority_score(issue, roadmap_context, active_issues):
    """
    Calculate priority score for issue selection.

    Higher score = higher priority for spawning.
    """
    score = 0

    # 1. Base priority level
    priority_values = {
        "critical": 100,
        "high": 75,
        "medium": 50,
        "low": 25
    }
    score += priority_values.get(issue.priority, 0)

    # 2. Roadmap alignment bonus
    if issue.number in roadmap_context.current_focus:
        score += 50  # In current focus area
    elif issue.number in roadmap_context.next_quarter:
        score += 25  # In next quarter plan

    # 3. Blocking issues bonus
    blocked_count = count_blocked_by(issue.number, roadmap_context.all_issues)
    score += blocked_count * 10  # +10 per issue blocked

    # 4. Age bonus
    score += issue.age_days * 1  # +1 per day queued

    # 5. Dependencies penalty
    if has_unmet_dependencies(issue, active_issues):
        score -= 50  # Penalize if dependencies not complete

    return score
```

### Selection Algorithm

```python
def select_next_issues(queued_issues, capacity_available, roadmap_context, active_issues):
    """
    LLM-driven issue selection with priority scoring.

    This is one of the few LLM decision points in the system.
    """
    # Calculate priority scores for all queued issues
    scored_issues = [
        {
            "issue": issue,
            "score": calculate_priority_score(issue, roadmap_context, active_issues)
        }
        for issue in queued_issues
    ]

    # Sort by score (descending)
    scored_issues.sort(key=lambda x: x["score"], reverse=True)

    # Select top N (where N = capacity available)
    selected = scored_issues[:capacity_available]

    # LLM reasoning: Explain selection
    rationale = llm_explain_selection(
        selected=selected,
        not_selected=scored_issues[capacity_available:],
        roadmap_context=roadmap_context
    )

    return {
        "selected_issues": [s["issue"] for s in selected],
        "priority_scores": {s["issue"].number: s["score"] for s in selected},
        "rationale": rationale
    }
```

### Example Priority Scores

```
Issue #70: User preferences storage
  Base (high):         +75
  Roadmap (focus):     +50
  Blocks 2 issues:     +20
  Age (3 days):        +3
  ─────────────────────────
  Total:               148

Issue #71: Search feature
  Base (medium):       +50
  Roadmap (next Q):    +25
  Blocks 0 issues:     +0
  Age (1 day):         +1
  ─────────────────────────
  Total:               76

Issue #72: Performance tuning
  Base (low):          +25
  Roadmap (none):      +0
  Blocks 0 issues:     +0
  Age (5 days):        +5
  ─────────────────────────
  Total:               30

Selection (capacity=2): Issues #70, #71
```

## Spawning Protocol

### Explicit Prompt Construction (Factor 2)

The project-orchestrator builds **explicit, complete prompts** for issue-orchestrators:

```python
def spawn_issue_orchestrator(issue, worktree_path, spec_path, priority):
    """
    Spawn issue-orchestrator with explicit prompt.

    Factor 2: Own prompts - never delegate to frameworks.
    """

    prompt = f"""You are an Issue-Orchestrator managing GitHub Issue #{issue.number}.

**Identity**: Single-issue lifecycle manager (discussion → execute → validate → compact → complete)

**Context**:
- Issue: #{issue.number} - {issue.title}
- Priority: {priority}
- Worktree: {worktree_path}
- Spec Path: {spec_path}
- Session Log: {worktree_path}/.context/session-log.xml

**Your Mission**:
Autonomously drive this issue through all phases:

1. **Discussion Phase**:
   - Load or create specification at {spec_path}
   - Resolve all DEBATE markers
   - Request user approval for finalization
   - Transition: spec finalized → execute

2. **Execute Phase**:
   - Spawn task-decomposer to break down spec
   - Spawn implement-agent for direct file operations
   - Track progress in session-log.xml
   - Transition: all tasks complete → validate

3. **Validate Phase**:
   - Spawn spec-sync-validator
   - Present validation report to user
   - Coordinate fixes if needed
   - Transition: validation passing → compact

4. **Compact Phase**:
   - Execute compaction workflow via compact-issue.sh
   - Extract organizational learning
   - Archive session to .orchestration/archived-sessions/
   - Transition: learning preserved → complete

5. **Complete Phase**:
   - Create PR with generated description
   - Link to issue #{issue.number}
   - Report completion to project-orchestrator
   - Update active-orchestrations.xml

**Approval Gates**:
- Request explicit user approval before EVERY phase transition
- Never proceed without approval
- Log all approvals to session-log.xml

**State Management**:
- Single source of truth: {worktree_path}/.context/session-log.xml
- Compute state via: python3 scripts/compute-state.py --level=issue --session-log={worktree_path}/.context/session-log.xml
- Update progress via: ./scripts/orchestrator-manager.sh update {issue.number}

**Error Handling**:
- Load error patterns from .orchestration/orchestration-errors.xml
- Attempt auto-recovery for known patterns
- Request human intervention if auto-recovery fails
- Log all errors to session-log.xml and active-orchestrations.xml

**Success Criteria**:
- PR created and linked to issue #{issue.number}
- All acceptance criteria met
- Organizational learning extracted
- Session archived

Begin: Load session-log.xml and assess current phase. If missing, initialize discussion phase.
"""

    # Spawn via Task tool
    result = Task(
        subagent_type="issue-orchestrator",
        description=f"Orchestrate issue #{issue.number}: {issue.title}",
        prompt=prompt
    )

    return result
```

### Context Passing

**What is passed to spawned orchestrators**:
- Issue number and title
- Priority level
- Worktree path (absolute)
- Spec path (absolute)
- Session log path (absolute)
- Roadmap context (if relevant)
- Error patterns (recent errors for this issue type)

**What is NOT passed** (to keep context lean):
- Full roadmap content
- Other active orchestrations (unless blocking dependency)
- Historical metrics (unless needed for decision)
- Detailed error logs (only recent/relevant patterns)

### Approval Gates

**Required Approvals**:

1. **Before Spawning** (Project-Orchestrator):
   ```
   Request approval: Spawn 3 issue-orchestrators?

   Selection Plan:
   - Issue #70: User preferences (priority=high, score=148)
   - Issue #71: Search feature (priority=medium, score=76)
   - Issue #72: Performance tuning (priority=low, score=30)

   Rationale:
   - #70 blocks 2 other issues, high priority
   - #71 in current focus area, user request
   - #72 has capacity, technical debt cleanup

   Resource Impact:
   - Memory: +1536 MB (total: 2048 MB / 2048 MB limit)
   - Disk: +9 GB (total: 9 GB / 10 GB limit)
   - Concurrent: 3 / 3 (full capacity)

   Approve? [y/n]:
   ```

2. **Phase Transitions** (Issue-Orchestrator):
   Each orchestrator requests approval before transitioning phases.

## Error Handling

### Error Pattern Recognition

All errors are logged to `.orchestration/orchestration-errors.xml`:

```xml
<error_patterns>
  <pattern id="spawn_worktree_exists" frequency="high" auto_recoverable="true">
    <error_type>spawn_failed</error_type>
    <cause>Worktree directory already exists</cause>
    <symptoms>
      <symptom>Error message contains "worktree already exists"</symptom>
      <symptom>git worktree add command fails</symptom>
    </symptoms>
    <recovery_steps>
      <step>Check if worktree is from stale/incomplete orchestration</step>
      <step>Run: git worktree remove worktrees/issue-{N} --force</step>
      <step>Retry spawn with fresh worktree</step>
    </recovery_steps>
    <prevention>
      <action>Always check worktree doesn't exist before spawn</action>
      <action>Cleanup failed spawns immediately</action>
    </prevention>
    <success_rate>95%</success_rate>
    <last_occurred>2025-10-15T14:22:00Z</last_occurred>
  </pattern>
</error_patterns>
```

### Auto-Recovery

**Auto-Recoverable Errors** (success rate > 80%):
- Worktree already exists
- Capacity temporarily exceeded (wait for completion)
- Transient network failures (retry)
- Lock conflicts (wait and retry)

**Human-Required Errors**:
- Spec validation mismatches
- Implementation failures
- Novel/unknown errors
- Complex integration issues

### Recovery Workflow

```python
def handle_error(error, context):
    """
    Error handling workflow with auto-recovery.
    """
    # 1. Load error patterns
    patterns = load_error_patterns(".orchestration/orchestration-errors.xml")

    # 2. Match error to pattern
    matched_pattern = find_matching_pattern(error, patterns)

    if not matched_pattern:
        # Unknown error - escalate to human
        return request_human_intervention(
            error=error,
            reason="Unknown error type, no recovery pattern found"
        )

    # 3. Check if auto-recoverable
    if not matched_pattern.auto_recoverable:
        return request_human_intervention(
            error=error,
            pattern=matched_pattern,
            reason=f"Pattern {matched_pattern.id} requires human intervention"
        )

    # 4. Attempt auto-recovery
    recovery_result = execute_recovery_steps(
        steps=matched_pattern.recovery_steps,
        context=context
    )

    # 5. Update error patterns
    if recovery_result.success:
        update_error_patterns(
            pattern_id=matched_pattern.id,
            outcome="success"
        )
        return {"recovered": True}
    else:
        # Auto-recovery failed - escalate
        update_error_patterns(
            pattern_id=matched_pattern.id,
            outcome="failure"
        )
        return request_human_intervention(
            error=error,
            pattern=matched_pattern,
            recovery_attempts=recovery_result.actions_taken
        )
```

## Monitoring and Metrics

### Real-Time Monitoring

The project-orchestrator continuously monitors active orchestrations:

```bash
# Monitoring loop (runs every 30 seconds)
while true; do
  # Read all active orchestrations
  state=$(python3 scripts/compute-state.py --level=project)

  for orchestration in $state.active_orchestrations; do
    # Check session log for updates
    session_log="${orchestration.worktree}/.context/session-log.xml"
    progress=$(parse_session_log "$session_log")

    # Detect completion
    if [ "$progress.phase" == "complete" ]; then
      ./scripts/orchestrator-manager.sh complete ${orchestration.issue}
      echo "Issue #${orchestration.issue} completed!"
    fi

    # Detect errors
    if [ "$progress.has_errors" == "true" ]; then
      ./scripts/orchestrator-manager.sh error ${orchestration.issue} \
        --type="$progress.error_type" \
        --message="$progress.error_message"
      echo "Issue #${orchestration.issue} encountered error: $progress.error_message"
    fi

    # Update progress
    ./scripts/orchestrator-manager.sh update ${orchestration.issue} \
      --phase="$progress.phase" \
      --tasks-completed="$progress.tasks_completed" \
      --tasks-total="$progress.tasks_total"
  done

  sleep 30
done
```

### Metrics Tracked

**Orchestration Metrics**:
- `total_spawned`: Total issue-orchestrators ever spawned
- `total_completed`: Successfully completed orchestrations
- `total_failed`: Failed orchestrations
- `success_rate`: Percentage of successful completions
- `average_cycle_time_minutes`: Average time from spawn to PR

**Capacity Metrics**:
- `current_active`: Currently running orchestrations
- `capacity_utilization`: Percentage of max capacity in use
- `average_concurrent`: Average concurrent orchestrations over time

**Performance Metrics**:
- `throughput_per_day`: Issues completed per day
- `time_to_first_spawn`: Time from command to first spawn
- `queue_wait_time`: Average time issues spend queued

### Metrics Dashboard

```markdown
## Orchestration Metrics (Last 7 Days)

### Volume
- Issues Spawned: 12
- Issues Completed: 10
- Issues Failed: 1
- Currently Active: 2

### Performance
- Success Rate: 83% (10/12) ✅ Target: >75%
- Average Cycle Time: 3.2 hours ✅ Target: <8 hours
- Throughput: 1.4 issues/day

### Capacity
- Average Concurrent: 2.3 / 3 (77%) 🟡 Target: >80%
- Peak Utilization: 100% (3/3)
- Idle Time: 15% of period

### Quality
- Auto-Recovery Success: 92% (11/12 errors)
- Human Interventions: 2
- Validation Pass Rate: 80% (first attempt)

## Recommendations
🟡 **Capacity Underutilized**: System averages 2.3/3 concurrent. Consider queuing more issues or reducing max_concurrent to 2 for better focus.
✅ **Strong Performance**: Cycle time well below target. Current orchestration strategy is effective.
```

## Tool Catalog and Execution Boundaries

### Overview

The `/roadmap orchestrate` command uses a small, focused tool set (6 tools) with clear boundaries:
- **4 tools are purely deterministic** (state management, spawning)
- **1 tool uses LLM reasoning** (issue selection/prioritization)
- **1 tool formats LLM output for humans** (approval requests)

### Tool Definitions

**1. compute_state** (Deterministic)
- **Purpose**: Read and compute current orchestration state
- **Input**: Path to active-orchestrations.xml
- **Output**: State object (active count, capacity, queued issues, metrics)
- **LLM Involvement**: None

**2. spawn_issue_orchestrator** (Deterministic)
- **Purpose**: Create new issue-orchestrator for specific issue
- **Input**: Issue number, worktree path, spec path, priority
- **Output**: Spawn result (success/failure, orchestrator ID, session log path)
- **LLM Involvement**: None

**3. request_user_approval** (Blocks for Human)
- **Purpose**: Human checkpoint for spawning decisions
- **Input**: Action, context (issues to spawn, rationale, impact)
- **Output**: Approval (granted/denied, timestamp, notes)
- **LLM Involvement**: Formats request only

**4. select_next_issues** (LLM Decision)
- **Purpose**: LLM-driven prioritization of queued issues
- **Input**: Queued issues, capacity available, roadmap context, current active
- **Output**: Selected issues, rationale, priority scores
- **LLM Involvement**: Full decision making

**5. update_orchestration_state** (Deterministic)
- **Purpose**: Write state changes to active-orchestrations.xml
- **Input**: State path, updates (operation, issue number, new state)
- **Output**: Success boolean, updated state snapshot
- **LLM Involvement**: None

**6. monitor_progress** (Deterministic)
- **Purpose**: Read session logs to assess orchestration progress
- **Input**: Orchestrator ID, session log path
- **Output**: Progress (phase, completion %, blocking actions, errors, last activity)
- **LLM Involvement**: None

### 80/20 Rule Application

**80% deterministic**:
- State management (compute, update, monitor)
- File I/O operations
- Spawning orchestrators
- Progress tracking

**20% LLM**:
- Priority reasoning (select_next_issues)
- Approval request formatting (request_user_approval)
- Progress interpretation (monitoring loop)

### LLM Decision Points

The project-orchestrator makes LLM-driven decisions at exactly 2 points:

1. **Issue Selection** (select_next_issues):
   - Reasoning about priority, dependencies, capacity
   - Considering roadmap alignment
   - Explaining selection rationale

2. **Approval Formatting** (request_user_approval):
   - Natural language explanation of plan
   - Impact assessment
   - Recommendation formatting

All other operations are deterministic code execution.

## Control Flow Architecture

### 80/20 Rule

- **80% deterministic**: State management, file I/O, spawning, transitions
- **20% LLM decisions**: Issue selection, spec creation, validation reasoning

### Project-Orchestrator Control Loop

```python
# Project-Orchestrator: Master control loop
def project_orchestrator_loop(roadmap_path, max_concurrent=3):
    """
    80% deterministic loop + 20% LLM decision points
    """

    while True:  # Continuous orchestration mode
        # ========================================
        # DETERMINISTIC: State computation
        # ========================================
        state = compute_state(
            active_file="active-orchestrations.xml",
            roadmap_file=roadmap_path
        )

        capacity_available = state.max_concurrent - state.active_count

        if capacity_available == 0:
            # DETERMINISTIC: No capacity, monitor only
            monitor_active_orchestrations(state.active)
            sleep(30)  # Poll every 30 seconds
            continue

        # ========================================
        # LLM DECISION POINT #1: Issue Selection
        # ========================================
        # This is the 20% where LLM reasoning happens
        selected_issues = llm_select_next_issues(
            queued=state.roadmap_queue,
            capacity=capacity_available,
            context={
                "active": state.active,
                "roadmap_priorities": state.priorities,
                "blocking_dependencies": state.blockers
            }
        )

        if not selected_issues:
            # DETERMINISTIC: Nothing to spawn
            sleep(30)
            continue

        # ========================================
        # LLM DECISION POINT #2: Approval Request
        # ========================================
        # LLM formats natural language approval request
        approval_request = llm_format_approval_request(
            issues=selected_issues,
            rationale=selected_issues.rationale
        )

        # DETERMINISTIC: Block for human approval
        approval = request_user_approval(approval_request)

        if not approval.granted:
            log_rejection(approval.notes)
            continue  # Return to monitoring

        # ========================================
        # DETERMINISTIC: Spawn loop
        # ========================================
        spawned = []
        for issue in selected_issues:
            # Pure function call - no LLM involved
            result = spawn_issue_orchestrator(
                issue_number=issue.number,
                worktree_path=f"worktrees/issue-{issue.number}",
                spec_path=f"docs/specs/issue-{issue.number}.spec.md",
                priority=issue.priority
            )

            if result.success:
                spawned.append(result.orchestrator_id)
            else:
                log_spawn_failure(issue, result.error)

        # ========================================
        # DETERMINISTIC: Atomic state update
        # ========================================
        update_orchestration_state(
            path="active-orchestrations.xml",
            operation="add_batch",
            issues=spawned
        )

        # ========================================
        # DETERMINISTIC: Monitoring loop
        # ========================================
        monitor_active_orchestrations(spawned)

        # Loop continues...
```

### Pause/Resume Capability

Because control flow is owned and explicit:
- Orchestrations can be paused at any phase boundary
- State is fully reconstructible from session-log.xml
- Resume continues from last checkpoint

## Stateless Reducer Architecture

### Overview

Orchestrators are **pure functions** over accumulated state:

```
state_new = f(state_old, action)
```

### Event Sourcing Pattern

- All state changes go through actions/events
- Events are appended to action log (session-log.xml, active-orchestrations.xml)
- Current state is computed by replaying events
- No cached state - always derived from log

### Benefits

1. **Time-travel debugging**: Replay to any point in history
2. **Reproducibility**: Same events → same state always
3. **Auditability**: Complete history of all changes
4. **Testability**: State transformations are pure functions

### Reproducibility Guarantee

Because state is purely derived from action log:
- Tests can replay exact scenarios
- Debugging can rewind to any point
- Production issues are fully reproducible locally

## Context Engineering

### Token Budget Strategy

Orchestrators maintain context under 8000 tokens through:
1. **Compact XML format** (34% smaller than JSON)
2. **Progressive disclosure** (phase-specific context loading)
3. **State summarization** (500 tokens vs 5000 token full log)

### XML Format Benefits

- Attribute-based data (more compact than nested objects)
- No redundant key names in arrays
- Human-readable for debugging
- Easy to parse and validate

### Token Breakdown

```
System Prompt (orchestrator identity):     ~1500 tokens
Tool Catalog (6 tools, XML format):        ~800 tokens
Current State (from session-log.xml):      ~500 tokens
Roadmap Context (queued issues):           ~400 tokens
Error History (last 5 errors):             ~300 tokens
Phase-Specific Instructions:               ~500 tokens
                                          ───────────
Total Context:                             ~4000 tokens

Remaining for:
- User messages                            ~2000 tokens
- Tool responses                           ~2000 tokens
                                          ═══════════
Total Budget:                              ~8000 tokens
```

### Context Monitoring

Every orchestrator spawn logs token usage:
- Estimated tokens in context
- Budget utilization percentage
- Phase-specific context size

This enables continuous optimization of context efficiency.

## Self-Healing Architecture

### Overview

Orchestrators automatically recover from common errors using:
1. **Historical error patterns** (orchestration-errors.xml)
2. **Auto-recovery workflows** (deterministic repair actions)
3. **Human escalation** (when auto-recovery fails or blocked)

### Error → Recovery Loop

```
┌─────────────────────────────────────────────────────────┐
│                  Error Occurs                            │
└────────────────────┬────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────┐
│  Compact error into XML (cause + context + recovery)    │
└────────────────────┬────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────┐
│  Load into context window with historical patterns      │
└────────────────────┬────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────┐
│  LLM reasons about recovery (or requests human help)    │
└────────────────────┬────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────┐
│  Apply recovery action deterministically                │
└────────────────────┬────────────────────────────────────┘
                     ↓
┌─────────────────────────────────────────────────────────┐
│  Update error patterns for future auto-recovery         │
└─────────────────────────────────────────────────────────┘
```

### Auto-Recoverable vs Human-Required

**Auto-recoverable** (success rate > 80%, deterministic recovery):
- Worktree conflicts
- Capacity temporarily exceeded
- Transient failures
- Known error patterns

**Human-required** (complex issues, novel errors):
- Spec mismatches
- Implementation failures
- Novel errors
- Integration issues

### Learning from Errors

Every recovery attempt (success or failure) updates error patterns:
- **Success** → increase confidence, refine steps
- **Failure** → mark for human intervention, request pattern improvement

## Files and Dependencies

### Core Files

- `commands/roadmap.sh` - Roadmap command with orchestrate mode
- `agents/project-orchestrator.md` - Project-orchestrator agent definition
- `.orchestration/active-orchestrations.xml` - Project-level state (runtime)
- `.orchestration/schemas/active-orchestrations.xsd` - State schema
- `.orchestration/orchestration-errors.xml` - Error pattern library
- `scripts/orchestrator-manager.sh` - Deterministic state machine
- `scripts/compute-state.py` - State computation

### Documentation

- `docs/orchestration/roadmap-orchestrate-reference.md` - This document
- `docs/orchestration/hierarchical-orchestration.md` - Hierarchical architecture
- `docs/orchestration/testing-orchestration.md` - Testing guide
- `docs/orchestration/orchestration-dashboard.md` - Dashboard documentation
- `docs/orchestration/USAGE.md` - Usage examples

## See Also

- [Hierarchical Orchestration Architecture](hierarchical-orchestration.md)
- [Integration Testing Guide](testing-orchestration.md)
- [Orchestration Dashboard](orchestration-dashboard.md)
- [Usage Examples](USAGE.md)
- [Compaction System](compaction-system.md)
