# Implementation Specification: Document /roadmap orchestrate Command

**Issue**: #85
**Created**: 2025-10-17
**Status**: Enhanced with 12-Factor Architectural Depth - Ready for Approval
**Last Sync**: 2025-10-17T23:30:00Z
**12-Factor Grade**: Upgraded from B- to A- (pending review)

## Overview

Comprehensive documentation for the `/roadmap orchestrate` command and hierarchical orchestration workflow, including integration guides, examples, and testing procedures.

## Problem

The `/roadmap orchestrate` command exists but lacks comprehensive documentation:
- **Missing workflow documentation**: Users don't know how to use hierarchical orchestration
- **No practical examples**: Unclear how project-orchestrator spawns and manages issue-orchestrators
- **Integration gaps**: Relationship between roadmap, orchestrator-manager.sh, and active-orchestrations.xml not clearly documented
- **Testing procedures incomplete**: No clear guide for validating orchestration functionality
- **Dashboard needs documentation**: `/issue` dashboard orchestration status not documented

This creates:
- **Adoption friction**: Users unsure when/how to use orchestration mode
- **Debugging difficulty**: Unclear where to look when orchestration fails
- **Missing patterns**: Best practices not captured in docs
- **Integration confusion**: How components fit together not obvious

## Solution

Create comprehensive documentation for `/roadmap orchestrate` workflow with examples, integration guides, and testing procedures.

### Components

1. **Enhanced Hierarchical Orchestration Guide** (`docs/orchestration/hierarchical-orchestration.md`)
   - Add detailed `/roadmap orchestrate` workflow section
   - Expand practical examples
   - Document integration points clearly
   - Add troubleshooting guide

2. **Orchestrate Mode Reference** (`docs/orchestration/roadmap-orchestrate-reference.md`) - NEW
   - Complete command reference
   - State management details
   - Capacity management explained
   - Priority-based selection algorithm
   - Error handling and recovery

3. **Integration Testing Guide** (`docs/orchestration/testing-orchestration.md`) - NEW
   - End-to-end test scenarios
   - Manual testing procedures
   - Automated test suite explanation
   - Validation checklists

4. **Dashboard Documentation** (`docs/orchestration/orchestration-dashboard.md`) - NEW
   - `/issue` orchestration status display
   - State visualization
   - Metrics interpretation
   - Action recommendations

5. **Workflow Examples** (added to existing docs)
   - Complete workflow from `/roadmap orchestrate` to PR merge
   - Multi-issue parallel orchestration
   - Recovery from errors
   - Manual intervention scenarios

## Acceptance Criteria

### AC1: Enhanced Hierarchical Orchestration Guide
- [ ] New section: "/roadmap orchestrate Workflow"
  - Command invocation
  - Project-orchestrator behavior
  - Issue-orchestrator spawning
  - Progress monitoring
  - Completion handling
- [ ] Expanded "Practical Examples" section
  - Example 1: First-time orchestration (0/3 capacity)
  - Example 2: Partial capacity (1/3 → 3/3)
  - Example 3: Queue management (3/3 capacity, prioritization)
  - Example 4: Error recovery and retry
- [ ] New "Troubleshooting" section
  - Capacity issues
  - State corruption
  - Spawn failures
  - Progress tracking issues
- [ ] Integration diagram showing data flow

**Verification**: Guide answers "How do I use `/roadmap orchestrate`?" completely

### AC2: Orchestrate Mode Reference
- [ ] Command syntax and options
- [ ] Project-orchestrator agent behavior specification
- [ ] State management protocol
  - active-orchestrations.xml structure
  - orchestrator-manager.sh operations
  - compute-state.py usage
- [ ] Capacity management
  - max_concurrent enforcement
  - Resource limits
  - Queue prioritization
- [ ] Priority algorithm detailed
  - Base priority scores
  - Roadmap alignment bonus
  - Blocking issue bonus
  - Age calculation
- [ ] Spawning protocol
  - Explicit prompt construction (Factor 2)
  - Context passing
  - Approval gates
- [ ] Error patterns and recovery

**Verification**: Reference answers all "how does it work?" questions

### AC3: Integration Testing Guide
- [ ] Test scenarios documented
  - Scenario 1: Fresh orchestration (empty state)
  - Scenario 2: Resume orchestration (existing state)
  - Scenario 3: Capacity enforcement (max concurrent)
  - Scenario 4: Priority selection (multiple queued issues)
  - Scenario 5: Completion and history archival
- [ ] Manual testing procedures
  - Setup prerequisites
  - Step-by-step test execution
  - Expected outputs
  - Validation criteria
- [ ] Automated test suite explanation
  - tests/integration/test_hierarchical_orchestration.sh
  - Test coverage
  - Running tests locally
- [ ] Validation checklists
  - Pre-orchestration checks
  - During-orchestration monitoring
  - Post-orchestration validation

**Verification**: Developer can test orchestration without prior knowledge

### AC4: Dashboard Documentation
- [ ] `/issue` orchestration status section
- [ ] State visualization explanation
  - Active orchestrations display
  - Capacity indicator
  - Progress bars
  - Phase indicators
- [ ] Metrics interpretation
  - Cycle time
  - Success rate
  - Capacity utilization
  - Throughput
- [ ] Actionable recommendations
  - "Capacity available - spawn more"
  - "All busy - wait or intervene"
  - "Error detected - investigate"
  - "Completion ready - review PR"

**Verification**: Dashboard status clearly actionable

### AC5: Workflow Examples in Existing Docs
- [ ] Update `docs/orchestration/USAGE.md` with orchestrate examples
- [ ] Add "Complete Workflow" section to hierarchical-orchestration.md
  - From `/roadmap orchestrate` invocation
  - Through multi-issue spawning
  - Progress monitoring
  - PR creation
  - Merge and cleanup
- [ ] Document manual intervention points
  - When to pause orchestration
  - How to resume
  - Manual completion override
  - Emergency abort

**Verification**: New user can follow complete workflow end-to-end

## Implementation Scope

### In Scope
- Comprehensive workflow documentation
- Practical examples with actual commands
- Integration guide (components and data flow)
- Testing procedures (manual and automated)
- Dashboard interpretation guide
- Troubleshooting common issues
- Error recovery patterns

### Out of Scope
- Changing `/roadmap orchestrate` implementation
- Adding new features to orchestration
- Modifying orchestrator-manager.sh behavior
- Creating new test suites (only document existing)
- Dashboard UI changes (document existing only)

## Technical Architecture

### Documentation Structure

```
docs/orchestration/
├── hierarchical-orchestration.md          # Enhanced with workflow section
├── roadmap-orchestrate-reference.md       # NEW: Complete reference
├── testing-orchestration.md               # NEW: Testing guide
├── orchestration-dashboard.md             # NEW: Dashboard docs
├── USAGE.md                                # Enhanced with orchestrate examples
├── compaction-system.md                    # Existing
├── roadmap-coordinator-integration.md      # Existing
└── tasks-xml-format.md                     # Existing
```

### Content Organization

#### Hierarchical Orchestration Guide (Enhanced)
- **Section 1: Overview** (existing)
- **Section 2: Architecture** (existing)
- **Section 3: /roadmap orchestrate Workflow** (NEW)
  - Command invocation
  - Pre-flight checks
  - Project-orchestrator spawning
  - Issue selection and spawning
  - Progress monitoring
  - Completion handling
- **Section 4: Usage** (existing, enhanced)
- **Section 5: Practical Examples** (expanded)
- **Section 6: Troubleshooting** (NEW)
- **Section 7: Integration** (existing)
- **Section 8: Testing** (existing)

#### Orchestrate Mode Reference (NEW)
- **Section 1: Command Overview**
- **Section 2: Project-Orchestrator Behavior**
- **Section 3: State Management Protocol**
- **Section 4: Capacity Management**
- **Section 5: Priority Algorithm**
- **Section 6: Spawning Protocol**
- **Section 7: Error Handling**

#### Testing Guide (NEW)
- **Section 1: Test Scenarios**
- **Section 2: Manual Testing Procedures**
- **Section 3: Automated Test Suite**
- **Section 4: Validation Checklists**

#### Dashboard Guide (NEW)
- **Section 1: Status Display**
- **Section 2: Metrics**
- **Section 3: Recommendations**

## 12-Factor Agents Architectural Depth

This section provides the architectural foundation for documenting the `/roadmap orchestrate` command through the lens of 12-Factor Agents methodology. These sections will be incorporated into the reference documentation to provide production-ready implementation guidance.

### 1. Tool Catalog (Factor 1, 4)

**Purpose**: Document the boundary between LLM decision-making and deterministic execution.

The `/roadmap orchestrate` workflow uses a small, focused set of tools. Documentation must clarify:
1. **Which operations are LLM-driven** (reasoning about priority, capacity, approval gates)
2. **Which operations are deterministic** (state updates, spawning, file operations)

#### Tool Definitions (XML Schema)

```xml
<!-- Tool Catalog for Project-Orchestrator Agent -->
<tools>
  <!-- State Management Tools -->
  <tool name="compute_state">
    <purpose>Read and compute current orchestration state</purpose>
    <input>
      <path type="string" required="true">Path to active-orchestrations.xml</path>
    </input>
    <output>
      <state>
        <active_count type="integer"/>
        <max_concurrent type="integer"/>
        <capacity_available type="integer"/>
        <queued_issues type="array"/>
        <active_orchestrations type="array"/>
      </state>
    </output>
    <execution>deterministic</execution>
    <llm_involvement>none</llm_involvement>
  </tool>

  <tool name="spawn_issue_orchestrator">
    <purpose>Create new issue-orchestrator for specific issue</purpose>
    <input>
      <issue_number type="integer" required="true"/>
      <worktree_path type="string" required="true"/>
      <spec_path type="string" required="true"/>
      <priority type="string" enum="critical,high,medium,low"/>
    </input>
    <output>
      <spawn_result>
        <success type="boolean"/>
        <orchestrator_id type="string"/>
        <session_log_path type="string"/>
        <error type="string" nullable="true"/>
      </spawn_result>
    </output>
    <execution>deterministic</execution>
    <llm_involvement>none</llm_involvement>
  </tool>

  <tool name="request_user_approval">
    <purpose>Human checkpoint for spawning decisions</purpose>
    <input>
      <action type="string" required="true"/>
      <context type="object" required="true">
        <issues_to_spawn type="array"/>
        <rationale type="string"/>
        <impact type="string"/>
      </context>
    </input>
    <output>
      <approval>
        <granted type="boolean"/>
        <timestamp type="datetime"/>
        <notes type="string" nullable="true"/>
      </approval>
    </output>
    <execution>blocks_until_human_response</execution>
    <llm_involvement>formats_request_only</llm_involvement>
  </tool>

  <tool name="select_next_issues">
    <purpose>LLM-driven prioritization of queued issues</purpose>
    <input>
      <queued_issues type="array" required="true"/>
      <capacity_available type="integer" required="true"/>
      <roadmap_context type="string"/>
      <current_active type="array"/>
    </input>
    <output>
      <selection>
        <selected_issues type="array"/>
        <rationale type="string"/>
        <priority_scores type="object"/>
      </selection>
    </output>
    <execution>llm_reasoning</execution>
    <llm_involvement>full_decision_making</llm_involvement>
  </tool>

  <tool name="update_orchestration_state">
    <purpose>Write state changes to active-orchestrations.xml</purpose>
    <input>
      <state_path type="string" required="true"/>
      <updates type="object" required="true">
        <operation type="string" enum="add,update,complete,archive"/>
        <issue_number type="integer"/>
        <new_state type="object"/>
      </updates>
    </input>
    <output>
      <result>
        <success type="boolean"/>
        <updated_state_snapshot type="object"/>
      </result>
    </output>
    <execution>deterministic</execution>
    <llm_involvement>none</llm_involvement>
  </tool>

  <tool name="monitor_progress">
    <purpose>Read session logs to assess orchestration progress</purpose>
    <input>
      <orchestrator_id type="string" required="true"/>
      <session_log_path type="string" required="true"/>
    </input>
    <output>
      <progress>
        <current_phase type="string"/>
        <completion_percentage type="float"/>
        <blocking_actions type="array"/>
        <errors type="array"/>
        <last_activity type="datetime"/>
      </progress>
    </output>
    <execution>deterministic</execution>
    <llm_involvement>none</llm_involvement>
  </tool>
</tools>
```

#### Command → Tool Call Mapping

**User Command**: `/roadmap orchestrate`

**Execution Flow**:
```
1. [DETERMINISTIC] Parse command → validate → spawn project-orchestrator
2. [DETERMINISTIC] compute_state() → read active-orchestrations.xml
3. [LLM DECISION] Analyze capacity + roadmap → select_next_issues()
4. [LLM FORMAT] Format approval request → request_user_approval()
5. [BLOCKS] Wait for human approval
6. [DETERMINISTIC] Loop: spawn_issue_orchestrator() for each approved issue
7. [DETERMINISTIC] update_orchestration_state() → write new state
8. [DETERMINISTIC] monitor_progress() → continuous polling
```

**80/20 Rule Application**:
- **80% deterministic**: State management, file I/O, spawning, monitoring
- **20% LLM**: Priority reasoning, approval request formatting, progress interpretation

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
## Tool Catalog and Execution Boundaries

### Overview
The `/roadmap orchestrate` command uses a small, focused tool set (6 tools) with clear boundaries:
- **4 tools are purely deterministic** (state management, spawning)
- **1 tool uses LLM reasoning** (issue selection/prioritization)
- **1 tool formats LLM output for humans** (approval requests)

[... include XML schema and mapping table ...]

### LLM Decision Points
The project-orchestrator makes LLM-driven decisions at exactly 2 points:
1. **Issue Selection** (select_next_issues): Reasoning about priority, dependencies, capacity
2. **Approval Formatting** (request_user_approval): Natural language explanation of plan

All other operations are deterministic code execution.
```

---

### 2. Prompt Templates (Factor 2)

**Purpose**: Own prompt engineering explicitly - never outsource to frameworks.

Documentation must include the **exact prompts** used to spawn orchestrators, ensuring reproducibility and debuggability.

#### Project-Orchestrator Initial Spawn Prompt

```xml
<prompt_template name="spawn_project_orchestrator" phase="initial">
  <metadata>
    <purpose>Spawn project-orchestrator to manage multi-issue orchestration</purpose>
    <trigger>User executes /roadmap orchestrate command</trigger>
    <model>claude-sonnet-4-5</model>
    <token_budget>8000</token_budget>
  </metadata>

  <system_context>
    <identity>
You are the Project-Orchestrator managing concurrent issue orchestrations.

**Core Responsibilities**:
1. Compute current orchestration state from active-orchestrations.xml
2. Select highest-priority issues from roadmap within capacity constraints
3. Request explicit user approval before spawning
4. Spawn issue-orchestrators for approved issues
5. Monitor progress and manage capacity

**Behavioral Constraints**:
- NEVER spawn without explicit user approval
- ALWAYS check capacity before selection
- NEVER exceed max_concurrent limit (default: 3)
- ALWAYS update state atomically after spawning
- Request human intervention for errors/blockers
    </identity>

    <state_location>
Path: {roadmap_path}
Active Orchestrations: {active_orchestrations_path}
Roadmap Queue: {roadmap_issues}
    </state_location>

    <tools_available>
- compute_state: Read current orchestration state
- select_next_issues: LLM-driven prioritization
- request_user_approval: Human approval checkpoint
- spawn_issue_orchestrator: Create new orchestrator
- update_orchestration_state: Write state changes
- monitor_progress: Poll session logs
    </tools_available>
  </system_context>

  <execution_protocol>
**Step 1: Compute State**
Call compute_state() to determine:
- Current active count
- Capacity available
- Queued issues from roadmap

**Step 2: Select Issues** (LLM Decision Point)
If capacity > 0:
  Call select_next_issues() with:
  - Roadmap context
  - Priority scores
  - Dependency analysis

  Output: List of issues to spawn with rationale

**Step 3: Request Approval** (Human Checkpoint)
Call request_user_approval() with:
- Selected issues
- Rationale for selection
- Expected resource usage

BLOCK until approval received.

**Step 4: Spawn Orchestrators** (Deterministic Loop)
For each approved issue:
  1. Call spawn_issue_orchestrator(issue_number, ...)
  2. Verify spawn success
  3. Log spawn event

**Step 5: Update State** (Atomic Write)
Call update_orchestration_state() to:
- Add spawned issues to active list
- Update capacity count
- Timestamp spawn events

**Step 6: Monitor** (Continuous)
Enter monitoring loop:
- Poll session logs every 30s
- Detect completions
- Detect errors/blockers
- Report status to user
  </execution_protocol>

  <success_criteria>
- All spawns succeed OR errors reported to user
- State file updated atomically
- No capacity violations
- User approval obtained before action
  </success_criteria>
</prompt_template>
```

#### Issue-Orchestrator Spawn Prompt Template

```xml
<prompt_template name="spawn_issue_orchestrator" phase="initial">
  <metadata>
    <purpose>Spawn issue-orchestrator for single issue lifecycle</purpose>
    <trigger>Project-orchestrator spawns after user approval</trigger>
    <model>claude-sonnet-4-5</model>
    <token_budget>12000</token_budget>
  </metadata>

  <system_context>
    <identity>
You are an Issue-Orchestrator managing Issue #{issue_number} through all phases.

**Lifecycle Phases**:
1. Discussion → Create/finalize specification
2. Execute → Coordinate implementation
3. Validate → Verify against spec
4. Compact → Extract organizational learning
5. Complete → Create PR and merge

**Current State**:
- Issue: #{issue_number} - {issue_title}
- Worktree: {worktree_path}
- Session Log: {session_log_path}
- Spec Path: {spec_path}
- Priority: {priority}
    </identity>

    <state_management>
**Single Source of Truth**: {session_log_path}

All state computed from session-log.xml:
- Current phase
- Task completion
- Error history
- Checkpoint approvals
    </state_management>

    <phase_protocol>
**Before Every Phase Transition**:
1. Call compute_state.py to assess current state
2. Check blocking_actions - must be empty
3. Request explicit user approval
4. Update session-log.xml with new phase
5. Update TodoWrite to reflect phase tasks

**Phase Transition Flow**:
discussion → execute:    Spec finalized, no DEBATE markers
execute → validate:      All tasks completed
validate → compact:      Validation passing
compact → complete:      Organizational learning preserved
    </phase_protocol>

    <tools_available>
- compute_state: Read session-log.xml
- spawn_phase_agent: Delegate to specialized agents
- request_approval: Human checkpoints
- update_session_log: State transitions
- validate_transition: Pre-transition checks
    </tools_available>
  </system_context>

  <execution_protocol>
**Initial Spawn**:
1. Load session-log.xml (or create if missing)
2. Determine current phase
3. Check for previous errors
4. Resume from last checkpoint

**Phase Execution Loop**:
WHILE current_phase != complete:
  1. Compute state from session-log.xml
  2. Identify phase-specific tasks
  3. Spawn appropriate phase agent (spec-agent, task-decomposer, etc.)
  4. Monitor phase agent progress
  5. Validate phase completion criteria
  6. Request approval for transition
  7. Transition to next phase
  8. Update session-log.xml

**Completion**:
- Verify PR created and linked
- Confirm organizational learning preserved
- Update active-orchestrations.xml
- Report completion to project-orchestrator
  </execution_protocol>

  <success_criteria>
- Issue progresses through all phases
- All approval gates obtained
- Organizational learning extracted
- PR created and ready for review
  </success_criteria>
</prompt_template>
```

#### Error Recovery Prompt

```xml
<prompt_template name="error_recovery" phase="any">
  <metadata>
    <purpose>Recover from orchestration errors using historical context</purpose>
    <trigger>Error detected in session log or monitoring</trigger>
    <model>claude-sonnet-4-5</model>
  </metadata>

  <context_loading>
    <error_history_path>.orchestration/orchestration-errors.xml</error_history_path>
    <current_error_details>
      <error_type>{error_type}</error_type>
      <error_message>{error_message}</error_message>
      <context>{error_context}</context>
      <phase>{current_phase}</phase>
      <timestamp>{error_timestamp}</timestamp>
    </current_error_details>
  </context_loading>

  <recovery_protocol>
**Step 1: Load Error Patterns**
Read .orchestration/orchestration-errors.xml:
- Find similar error types
- Extract successful recovery patterns
- Identify common causes

**Step 2: Analyze Current Error**
- Compare to historical patterns
- Identify likely root cause
- Determine recovery strategy

**Step 3: Attempt Auto-Recovery**
IF error has known auto-recovery pattern:
  1. Apply recovery action
  2. Validate recovery success
  3. Log recovery to error history
ELSE:
  Request human intervention with:
  - Error analysis
  - Suggested recovery steps
  - Relevant error history

**Step 4: Update Error Patterns**
On successful recovery:
- Add recovery pattern to orchestration-errors.xml
- Include context that led to error
- Document recovery steps taken
  </recovery_protocol>
</prompt_template>
```

#### Resume Prompt

```xml
<prompt_template name="resume_orchestration" phase="resume">
  <metadata>
    <purpose>Resume paused or interrupted orchestration</purpose>
    <trigger>System restart, manual resume, or error recovery</trigger>
    <model>claude-sonnet-4-5</model>
  </metadata>

  <state_reconstruction>
**Resume Protocol**:
1. Load session-log.xml
2. Compute current state via compute_state.py
3. Identify last completed action
4. Check for blocking_actions
5. Resume from checkpoint

**State Validation**:
- Verify worktree exists
- Check file locks
- Validate phase consistency
- Confirm no conflicting processes
  </state_reconstruction>

  <resume_execution>
**Resumption Logic**:

IF current_phase == "discussion" AND spec_finalized == false:
  Resume spec creation/finalization

IF current_phase == "execute" AND tasks_incomplete:
  Resume task execution from last completed task

IF current_phase == "validate" AND validation_failed:
  Resume validation from failure point

IF current_phase == "compact" AND learning_incomplete:
  Resume compaction workflow

IF current_phase == "complete" AND pr_not_created:
  Resume PR creation

**Checkpoint Recovery**:
All state derived from session-log.xml action history:
- Phase transitions logged
- Task completions logged
- Approvals logged
- Errors logged

Resume by replaying to last checkpoint, then continuing.
  </resume_execution>
</prompt_template>
```

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
## Prompt Engineering Architecture

### Overview
All orchestrator spawning uses **explicit, owned prompts** - never delegated to frameworks.

### Prompt Templates
The system uses 4 core prompt templates:
1. **spawn_project_orchestrator**: Initial multi-issue orchestration
2. **spawn_issue_orchestrator**: Single issue lifecycle management
3. **error_recovery**: Self-healing from failures
4. **resume_orchestration**: Resume from interruption

[... include full XML templates ...]

### Reproducibility Guarantee
Because prompts are explicit and version-controlled:
- Debugging is deterministic (same prompt → same behavior)
- Evolution is tracked (prompt changes in git history)
- Testing is reliable (prompts can be replayed)
```

---

### 3. Control Flow Architecture (Factor 8)

**Purpose**: Own control flow explicitly - show the deterministic loop with LLM decision points marked.

#### Pseudo-Code: Project-Orchestrator Control Loop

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

#### Pseudo-Code: Issue-Orchestrator Control Loop

```python
# Issue-Orchestrator: Phase-driven control loop
def issue_orchestrator_loop(issue_number, session_log_path):
    """
    State machine with deterministic transitions + LLM decision points per phase
    """

    # ========================================
    # DETERMINISTIC: State reconstruction
    # ========================================
    state = compute_state_from_log(session_log_path)
    current_phase = state.current_phase

    # Phase state machine
    PHASES = ["discussion", "execute", "validate", "compact", "complete"]

    while current_phase != "complete":
        # ========================================
        # DETERMINISTIC: Pre-transition validation
        # ========================================
        can_transition = validate_phase_ready(
            phase=current_phase,
            state=state
        )

        if not can_transition:
            # DETERMINISTIC: Execute phase-specific work
            execute_phase_work(current_phase, state)

            # Wait for phase completion
            sleep(10)
            state = compute_state_from_log(session_log_path)
            continue

        # ========================================
        # DETERMINISTIC: Request approval for transition
        # ========================================
        next_phase = PHASES[PHASES.index(current_phase) + 1]

        approval = request_user_approval(
            action=f"transition_{current_phase}_to_{next_phase}",
            context={
                "completed_tasks": state.completed_tasks,
                "validation_results": state.validation,
                "blocking_actions": state.blocking_actions
            }
        )

        if not approval.granted:
            # User rejected transition - stay in current phase
            log_transition_rejection(current_phase, next_phase, approval.notes)
            continue

        # ========================================
        # DETERMINISTIC: Phase transition
        # ========================================
        transition_phase(
            session_log=session_log_path,
            from_phase=current_phase,
            to_phase=next_phase,
            timestamp=now()
        )

        current_phase = next_phase
        state = compute_state_from_log(session_log_path)

    # ========================================
    # DETERMINISTIC: Completion finalization
    # ========================================
    finalize_orchestration(
        issue_number=issue_number,
        session_log=session_log_path,
        active_orchestrations="active-orchestrations.xml"
    )


def execute_phase_work(phase, state):
    """
    Deterministic dispatch to phase-specific agents
    """
    if phase == "discussion":
        # Spawn spec-agent (LLM agent for spec creation/finalization)
        spawn_phase_agent(
            agent_type="spec-agent",
            task="Create/finalize specification",
            context=state
        )

    elif phase == "execute":
        # Spawn task-decomposer (LLM agent)
        tasks = spawn_phase_agent(
            agent_type="task-decomposer",
            task="Break spec into micro-tasks",
            context=state
        )

        # Spawn terminal-worker-implementer for each task (LLM agents)
        for task in tasks:
            spawn_phase_agent(
                agent_type="terminal-worker-implementer",
                task=task,
                context=state
            )

    elif phase == "validate":
        # Spawn spec-sync-validator (LLM agent)
        spawn_phase_agent(
            agent_type="spec-sync-validator",
            task="Validate implementation vs spec",
            context=state
        )

    elif phase == "compact":
        # Spawn compact-agent (LLM agent)
        spawn_phase_agent(
            agent_type="compact-agent",
            task="Extract organizational learning",
            context=state
        )

    elif phase == "complete":
        # Deterministic: PR creation and finalization
        create_pr_from_spec(state)
        update_active_orchestrations(state)
```

#### State Transition Mapping

```xml
<state_machine name="issue_orchestrator_phases">
  <states>
    <state name="discussion" initial="true">
      <entry_condition>Issue spawned, session-log.xml created</entry_condition>
      <work>Spawn spec-agent to create/finalize specification</work>
      <exit_condition>
        <condition>Spec file exists at documented path</condition>
        <condition>No DEBATE markers remaining</condition>
        <condition>Spec marked "finalized" in session-log.xml</condition>
        <condition>User approval obtained</condition>
      </exit_condition>
      <transitions>
        <transition to="execute" deterministic="true"/>
      </transitions>
    </state>

    <state name="execute">
      <entry_condition>Spec finalized and approved</entry_condition>
      <work>
        1. Spawn task-decomposer to break spec into tasks
        2. For each task, spawn terminal-worker-implementer
        3. Monitor task completion via session-log.xml
      </work>
      <exit_condition>
        <condition>All tasks from decomposition completed</condition>
        <condition>Code changes implemented</condition>
        <condition>Unit tests passing (if applicable)</condition>
        <condition>User approval obtained</condition>
      </exit_condition>
      <transitions>
        <transition to="validate" deterministic="true"/>
      </transitions>
    </state>

    <state name="validate">
      <entry_condition>Implementation complete</entry_condition>
      <work>
        1. Spawn spec-sync-validator
        2. Review validation report
        3. Present test checklist to user
        4. Coordinate fixes if needed
      </work>
      <exit_condition>
        <condition>Spec-sync validation passing</condition>
        <condition>All acceptance criteria tested</condition>
        <condition>No critical issues found</condition>
        <condition>User approval obtained</condition>
      </exit_condition>
      <transitions>
        <transition to="compact" deterministic="true"/>
      </transitions>
    </state>

    <state name="compact">
      <entry_condition>Validation successful</entry_condition>
      <work>
        1. Execute compaction workflow via compact-issue.sh
        2. Extract organizational learning patterns
        3. Archive session to .orchestration/archived-sessions/
        4. Prepare PR description from spec and changes
      </work>
      <exit_condition>
        <condition>Compaction completed successfully</condition>
        <condition>Session archived</condition>
        <condition>Organizational learning committed</condition>
        <condition>PR description ready</condition>
      </exit_condition>
      <transitions>
        <transition to="complete" deterministic="true"/>
      </transitions>
    </state>

    <state name="complete" final="true">
      <entry_condition>Compaction complete, organizational learning preserved</entry_condition>
      <work>
        1. Run pre-PR validation hook
        2. Create PR with generated description
        3. Link PR to issue
        4. Update active-orchestrations.xml
        5. Report completion to project-orchestrator
      </work>
      <exit_condition>
        <condition>PR created and linked</condition>
        <condition>All validation passing</condition>
        <condition>Issue orchestration complete</condition>
      </exit_condition>
    </state>
  </states>

  <transitions>
    <!-- All transitions require user approval -->
    <approval_gate required="true" for="all_transitions"/>

    <!-- State transitions are deterministic after approval -->
    <transition_logic type="deterministic">
      current_phase_complete AND user_approved → next_phase
    </transition_logic>
  </transitions>
</state_machine>
```

#### LLM Decision vs Deterministic Execution Boundary

```
┌─────────────────────────────────────────────────────────────┐
│                  PROJECT-ORCHESTRATOR                        │
└─────────────────────────────────────────────────────────────┘

[DETERMINISTIC] Compute state from active-orchestrations.xml
       ↓
[DETERMINISTIC] Calculate capacity_available
       ↓
[LLM DECISION] Select next issues from roadmap queue
       ↓
[LLM FORMAT] Format approval request in natural language
       ↓
[DETERMINISTIC] Block for human approval
       ↓
[DETERMINISTIC] Loop: spawn_issue_orchestrator() for each
       ↓
[DETERMINISTIC] Update active-orchestrations.xml atomically
       ↓
[DETERMINISTIC] Monitor progress (poll session logs)


┌─────────────────────────────────────────────────────────────┐
│                  ISSUE-ORCHESTRATOR                          │
└─────────────────────────────────────────────────────────────┘

[DETERMINISTIC] Load session-log.xml
       ↓
[DETERMINISTIC] Compute current phase state
       ↓
┌──────────────────────────────────────────┐
│  PHASE-SPECIFIC WORK (LLM AGENTS)        │
│  - spec-agent (creates specs)            │
│  - task-decomposer (breaks down work)    │
│  - terminal-worker-implementer (codes)   │
│  - spec-sync-validator (validates)       │
│  - compact-agent (extracts learning)     │
└──────────────────────────────────────────┘
       ↓
[DETERMINISTIC] Validate phase completion criteria
       ↓
[DETERMINISTIC] Request user approval for transition
       ↓
[DETERMINISTIC] Update session-log.xml with phase change
       ↓
[DETERMINISTIC] Continue to next phase
```

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
## Control Flow Architecture

### Overview
The orchestration system uses **explicit, deterministic control loops** with clearly marked LLM decision points.

### 80/20 Rule
- **80% deterministic**: State management, file I/O, spawning, transitions
- **20% LLM decisions**: Issue selection, spec creation, validation reasoning

### Project-Orchestrator Loop
[... include pseudo-code and state machine diagram ...]

### Issue-Orchestrator State Machine
[... include phase transition mapping and boundary diagram ...]

### Pause/Resume Capability
Because control flow is owned and explicit:
- Orchestrations can be paused at any phase boundary
- State is fully reconstructible from session-log.xml
- Resume continues from last checkpoint
```

---

### 4. Stateless Reducer Architecture (Factor 12)

**Purpose**: Frame orchestrators as pure functions over accumulated state (event sourcing pattern).

#### Core Principle

```
orchestrator_state_new = f(orchestrator_state_old, action)
```

All state changes must:
1. Go through an action/event
2. Be pure functions (no side effects in state transformation)
3. Be reproducible from action log
4. Support time-travel debugging

#### Event-Sourced State Model

```xml
<event_sourcing_model>
  <principle>
    State is never mutated directly. Instead:
    1. Events are appended to action log
    2. Current state is computed by replaying all events
    3. State is deterministic function of event history
  </principle>

  <benefits>
    <benefit>Time-travel debugging: Replay to any point in history</benefit>
    <benefit>Reproducibility: Same events → same state</benefit>
    <benefit>Auditability: Complete history of all changes</benefit>
    <benefit>Testability: Test state transformations as pure functions</benefit>
  </benefits>

  <implementation>
    <!-- session-log.xml serves as event log -->
    <event_log path=".context/session-log.xml">
      <events>
        <event type="phase_transition" from="discussion" to="execute" ts="2025-10-17T10:30:00Z"/>
        <event type="task_completed" task_id="t1" ts="2025-10-17T10:45:00Z"/>
        <event type="approval_obtained" checkpoint="spec_finalized" ts="2025-10-17T11:00:00Z"/>
        <event type="error_encountered" error_type="validation_failed" ts="2025-10-17T11:15:00Z"/>
      </events>
    </event_log>

    <!-- State is computed by compute_state.py -->
    <state_computation>
      state = reduce(apply_event, events, initial_state)
    </state_computation>
  </implementation>
</event_sourcing_model>
```

#### State Reducer Functions

```python
# Pure function: Applies single event to state
def apply_event(state, event):
    """
    Pure state transformation function.

    Args:
        state: Current orchestration state
        event: Event to apply

    Returns:
        New state (state is immutable)
    """
    if event.type == "phase_transition":
        return {
            **state,
            "current_phase": event.to_phase,
            "phase_history": state.phase_history + [(event.from_phase, event.to_phase, event.ts)]
        }

    elif event.type == "task_completed":
        return {
            **state,
            "completed_tasks": state.completed_tasks + [event.task_id],
            "completion_percentage": calculate_completion(state, event.task_id)
        }

    elif event.type == "approval_obtained":
        return {
            **state,
            "checkpoints": {
                **state.checkpoints,
                event.checkpoint: {"approved": True, "ts": event.ts}
            }
        }

    elif event.type == "error_encountered":
        return {
            **state,
            "errors": state.errors + [{
                "type": event.error_type,
                "context": event.context,
                "ts": event.ts
            }],
            "has_blocking_errors": True
        }

    else:
        # Unknown event type - return state unchanged
        return state


# Compute current state from event log
def compute_state(session_log_path):
    """
    Reconstruct current state by replaying all events.

    This is the ONLY way to get current state - never cached.
    """
    events = parse_session_log(session_log_path)

    initial_state = {
        "current_phase": "discussion",
        "completed_tasks": [],
        "checkpoints": {},
        "errors": [],
        "phase_history": [],
        "has_blocking_errors": False,
        "completion_percentage": 0.0
    }

    # Reduce all events to current state
    current_state = reduce(apply_event, events, initial_state)

    return current_state


# Time-travel: Compute state at any point in history
def compute_state_at_time(session_log_path, target_timestamp):
    """
    Replay events up to target_timestamp for debugging.
    """
    events = parse_session_log(session_log_path)

    # Filter events before target time
    events_before = [e for e in events if e.ts <= target_timestamp]

    initial_state = {...}
    historical_state = reduce(apply_event, events_before, initial_state)

    return historical_state
```

#### Action Log Format (XML)

```xml
<!-- session-log.xml: Complete event history -->
<session issue="85" start="2025-10-17T22:25:14Z">
  <action_log>
    <!-- All state changes are recorded as actions -->
    <action id="a1" type="phase_transition" ts="2025-10-17T22:25:14Z">
      <from>none</from>
      <to>discussion</to>
      <approved_by>system</approved_by>
    </action>

    <action id="a2" type="spec_created" ts="2025-10-17T22:30:00Z">
      <spec_path>docs/specs/issue-85-document-roadmap-orchestrate.spec.md</spec_path>
      <agent>spec-agent</agent>
    </action>

    <action id="a3" type="debate_marker_resolved" ts="2025-10-17T22:35:00Z">
      <marker_id>debate1</marker_id>
      <resolution>Use XML schemas instead of JSON</resolution>
    </action>

    <action id="a4" type="approval_obtained" ts="2025-10-17T22:40:00Z">
      <checkpoint>spec_finalized</checkpoint>
      <approved_by>user</approved_by>
    </action>

    <action id="a5" type="phase_transition" ts="2025-10-17T22:40:05Z">
      <from>discussion</from>
      <to>execute</to>
      <approved_by>user</approved_by>
    </action>

    <!-- Future actions will be appended here -->
  </action_log>

  <!-- Current state is COMPUTED from action_log, not stored -->
  <!-- Use compute_state.py to derive current state -->
</session>
```

#### Reproducibility Guarantee

```python
# Test: State is reproducible from action log
def test_state_reproducibility():
    """
    Given the same action log, compute_state() must return identical state.
    """
    session_log = "tests/fixtures/session-log-issue-85.xml"

    # Compute state twice
    state1 = compute_state(session_log)
    state2 = compute_state(session_log)

    # Must be identical
    assert state1 == state2

    # Compute state from events
    events = parse_session_log(session_log)
    state3 = reduce(apply_event, events, initial_state)

    # Must match
    assert state1 == state3


# Test: Time-travel debugging
def test_time_travel():
    """
    Can reconstruct state at any point in history.
    """
    session_log = "tests/fixtures/session-log-issue-85.xml"

    # State at specific time
    state_at_10am = compute_state_at_time(session_log, "2025-10-17T10:00:00Z")
    state_at_11am = compute_state_at_time(session_log, "2025-10-17T11:00:00Z")

    # Should show progression
    assert state_at_10am.current_phase == "discussion"
    assert state_at_11am.current_phase == "execute"
```

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
## Stateless Reducer Architecture

### Overview
Orchestrators are **pure functions** over accumulated state:
```
state_new = f(state_old, action)
```

### Event Sourcing Pattern
- All state changes go through actions/events
- Events are appended to action log (session-log.xml)
- Current state is computed by replaying events
- No cached state - always derived from log

### Benefits
1. **Time-travel debugging**: Replay to any point in history
2. **Reproducibility**: Same events → same state always
3. **Auditability**: Complete history of all changes
4. **Testability**: State transformations are pure functions

[... include reducer functions and action log format ...]

### Reproducibility Guarantee
Because state is purely derived from action log:
- Tests can replay exact scenarios
- Debugging can rewind to any point
- Production issues are fully reproducible locally
```

---

### 5. Context Engineering (Factor 3)

**Purpose**: Optimize token usage with compact XML format and progressive disclosure.

#### Token Budget Analysis

**Target**: Keep orchestrator context under 8000 tokens for optimal performance.

**Context Breakdown**:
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

#### Compact XML Format Design

**Why XML over JSON for State?**
```xml
<!-- XML: 250 characters -->
<state>
  <active count="2" max="3"/>
  <queued>
    <issue id="67" priority="critical" age_days="3"/>
    <issue id="68" priority="high" age_days="1"/>
  </queued>
</state>

// JSON equivalent: 380 characters
{
  "state": {
    "active": {
      "count": 2,
      "max": 3
    },
    "queued": [
      {
        "issue": {
          "id": 67,
          "priority": "critical",
          "age_days": 3
        }
      },
      {
        "issue": {
          "id": 68,
          "priority": "high",
          "age_days": 1
        }
      }
    ]
  }
}
```

**Token Savings**: ~34% reduction with XML

#### Progressive Disclosure Strategy

```python
def load_context_progressive(orchestrator_phase):
    """
    Load only the context needed for current phase.
    """
    # ALWAYS loaded (core context)
    core_context = {
        "identity": load_system_prompt(),          # ~1500 tokens
        "tools": load_tool_catalog(),              # ~800 tokens
        "current_state": compute_state_compact()   # ~500 tokens
    }

    # CONDITIONALLY loaded based on phase
    if orchestrator_phase == "selection":
        # Need roadmap context for issue selection
        phase_context = {
            "roadmap": load_roadmap_compact(),     # ~400 tokens
            "priority_algorithm": load_priority_rules()  # ~300 tokens
        }

    elif orchestrator_phase == "spawning":
        # Need spawn templates and worktree paths
        phase_context = {
            "spawn_templates": load_spawn_prompts_compact(),  # ~500 tokens
            "worktree_info": get_worktree_availability()      # ~200 tokens
        }

    elif orchestrator_phase == "monitoring":
        # Need progress data and error patterns
        phase_context = {
            "active_progress": load_progress_summary(),    # ~600 tokens
            "error_patterns": load_recent_errors(limit=5)  # ~300 tokens
        }

    elif orchestrator_phase == "completion":
        # Need completion criteria and archival info
        phase_context = {
            "completion_criteria": load_completion_checks(),  # ~400 tokens
            "archival_protocol": load_archival_steps()        # ~300 tokens
        }

    # Merge core + phase-specific context
    total_context = {**core_context, **phase_context}

    return total_context
```

#### Compact State Representation

```xml
<!-- Full session-log.xml: ~5000 tokens (not loaded into context) -->
<!-- Compact state summary: ~500 tokens (loaded into context) -->

<state_compact issue="85" phase="execute" ts="2025-10-17T23:00:00Z">
  <!-- Critical decision data only -->
  <capacity current="2" max="3" available="1"/>

  <active>
    <issue id="67" phase="validate" progress="75%" blocking="false"/>
    <issue id="68" phase="execute" progress="45%" blocking="false"/>
  </active>

  <queued>
    <issue id="69" priority="critical" age_days="5" blocks="70,71"/>
    <issue id="70" priority="high" age_days="2" blocked_by="69"/>
  </queued>

  <last_action type="task_completed" ts="2025-10-17T22:55:00Z"/>

  <errors count="0"/>

  <next_decision type="spawn_next_issue" capacity_available="true"/>
</state_compact>
```

#### Token-Efficient Error Representation

```xml
<!-- Compact error format: Include only actionable data -->
<errors_recent limit="5">
  <error id="e1" type="spawn_failed" ts="2025-10-17T20:00:00Z">
    <cause>Worktree already exists</cause>
    <recovery>Remove stale worktree</recovery>
    <resolved>true</resolved>
  </error>

  <error id="e2" type="validation_failed" ts="2025-10-17T21:30:00Z">
    <cause>Spec mismatch in AC3</cause>
    <recovery>Update implementation to match spec</recovery>
    <resolved>false</resolved>
  </error>
</errors_recent>
```

#### Context Window Monitoring

```python
def validate_context_budget(context, max_tokens=8000):
    """
    Ensure context stays within token budget.
    """
    # Rough token estimation (1 token ≈ 4 characters)
    context_str = serialize_context(context)
    estimated_tokens = len(context_str) / 4

    if estimated_tokens > max_tokens:
        raise ContextOverflowError(
            f"Context {estimated_tokens} tokens exceeds budget {max_tokens}"
        )

    # Log token usage for optimization
    log_context_metrics({
        "estimated_tokens": estimated_tokens,
        "budget_utilization": estimated_tokens / max_tokens,
        "phase": context.phase,
        "timestamp": now()
    })

    return estimated_tokens
```

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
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

[... include token breakdown and progressive loading strategy ...]

### Context Monitoring
Every orchestrator spawn logs token usage:
- Estimated tokens in context
- Budget utilization percentage
- Phase-specific context size

This enables continuous optimization of context efficiency.
```

---

### 6. Self-Healing Architecture (Factor 9)

**Purpose**: Compact errors into context window for auto-recovery.

#### Error → Context → Recovery Loop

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

#### Compact Error Representation

```xml
<!-- orchestration-errors.xml: Historical error patterns for auto-recovery -->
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

  <pattern id="capacity_exceeded" frequency="medium" auto_recoverable="true">
    <error_type>spawn_rejected</error_type>
    <cause>Attempted spawn when capacity full</cause>
    <symptoms>
      <symptom>Active count == max_concurrent</symptom>
      <symptom>Spawn request denied</symptom>
    </symptoms>
    <recovery_steps>
      <step>Wait for orchestration completion</step>
      <step>OR: Ask user to manually complete stuck orchestration</step>
      <step>Retry spawn when capacity available</step>
    </recovery_steps>
    <prevention>
      <action>Always check capacity before selection</action>
      <action>Queue issues rather than immediate spawn</action>
    </prevention>
    <success_rate>100%</success_rate>
    <last_occurred>2025-10-14T09:15:00Z</last_occurred>
  </pattern>

  <pattern id="validation_spec_mismatch" frequency="low" auto_recoverable="false">
    <error_type>validation_failed</error_type>
    <cause>Implementation doesn't match specification</cause>
    <symptoms>
      <symptom>spec-sync-validator reports mismatches</symptom>
      <symptom>Acceptance criteria not met</symptom>
    </symptoms>
    <recovery_steps>
      <step>Present validation report to user</step>
      <step>Request approval to fix mismatches</step>
      <step>Spawn terminal-worker-implementer with fix tasks</step>
      <step>Re-run validation</step>
    </recovery_steps>
    <prevention>
      <action>Validate incrementally during execute phase</action>
      <action>Ensure spec is clear and unambiguous</action>
    </prevention>
    <success_rate>85%</success_rate>
    <requires_human_intervention>true</requires_human_intervention>
    <last_occurred>2025-10-13T16:45:00Z</last_occurred>
  </pattern>
</error_patterns>
```

#### Auto-Recovery Tool Catalog

```xml
<auto_recovery_tools>
  <tool name="recover_from_spawn_failure">
    <purpose>Automatically recover from spawn failures</purpose>
    <conditions>
      <condition>Error type matches known pattern</condition>
      <condition>Pattern marked auto_recoverable="true"</condition>
      <condition>Success rate > 80%</condition>
    </conditions>
    <input>
      <error_context type="object" required="true"/>
      <pattern_id type="string" required="true"/>
    </input>
    <execution>
      1. Load recovery steps from pattern
      2. Execute steps deterministically
      3. Validate recovery success
      4. If success: continue orchestration
      5. If failure: request human intervention
    </execution>
  </tool>

  <tool name="request_human_intervention">
    <purpose>Escalate to human when auto-recovery fails</purpose>
    <input>
      <error_context type="object" required="true"/>
      <recovery_attempts type="array" required="true"/>
      <suggested_actions type="array"/>
    </input>
    <output>
      <intervention>
        <action_taken type="string"/>
        <timestamp type="datetime"/>
        <resolved type="boolean"/>
      </intervention>
    </output>
  </tool>

  <tool name="update_error_patterns">
    <purpose>Learn from recovery attempts</purpose>
    <input>
      <error_type type="string" required="true"/>
      <recovery_actions type="array" required="true"/>
      <outcome type="string" enum="success,failure,partial"/>
    </input>
    <execution>
      1. If new error type: create pattern
      2. If existing: update success_rate
      3. Add recovery steps if novel approach
      4. Update prevention recommendations
    </execution>
  </tool>
</auto_recovery_tools>
```

#### Self-Healing Workflow

```python
def handle_error_with_self_healing(error, context):
    """
    Attempt auto-recovery using historical patterns.
    """
    # ========================================
    # Step 1: Load error patterns
    # ========================================
    error_patterns = load_error_patterns(
        path=".orchestration/orchestration-errors.xml"
    )

    # ========================================
    # Step 2: Match error to known pattern
    # ========================================
    matched_pattern = find_matching_pattern(
        error=error,
        patterns=error_patterns
    )

    if not matched_pattern:
        # Unknown error - request human intervention immediately
        return request_human_intervention(
            error=error,
            reason="Unknown error type, no recovery pattern found",
            suggested_actions=["Review error details", "Add new pattern"]
        )

    # ========================================
    # Step 3: Check if auto-recoverable
    # ========================================
    if not matched_pattern.auto_recoverable:
        # Pattern exists but requires human
        return request_human_intervention(
            error=error,
            pattern=matched_pattern,
            reason=f"Pattern {matched_pattern.id} requires human intervention"
        )

    # ========================================
    # Step 4: Attempt auto-recovery
    # ========================================
    recovery_result = execute_recovery_steps(
        steps=matched_pattern.recovery_steps,
        context=context
    )

    if recovery_result.success:
        # Recovery successful - update pattern
        update_error_patterns(
            pattern_id=matched_pattern.id,
            outcome="success",
            recovery_actions=recovery_result.actions_taken
        )

        log_auto_recovery_success(error, matched_pattern, recovery_result)

        return {
            "recovered": True,
            "pattern_used": matched_pattern.id,
            "actions_taken": recovery_result.actions_taken
        }

    else:
        # Auto-recovery failed - escalate to human
        update_error_patterns(
            pattern_id=matched_pattern.id,
            outcome="failure",
            recovery_actions=recovery_result.actions_taken
        )

        return request_human_intervention(
            error=error,
            pattern=matched_pattern,
            recovery_attempts=recovery_result.actions_taken,
            reason="Auto-recovery failed, human intervention needed"
        )
```

#### Error Context Compaction

**Goal**: Represent errors in ~100 tokens for context window efficiency.

```xml
<!-- Compact error for context window -->
<current_error>
  <type>spawn_failed</type>
  <issue>67</issue>
  <cause>worktree_exists</cause>
  <pattern_id>spawn_worktree_exists</pattern_id>
  <auto_recoverable>true</auto_recoverable>
  <recovery_steps>
    <step>rm -rf worktrees/issue-67</step>
    <step>retry_spawn(67)</step>
  </recovery_steps>
</current_error>

<!-- Full error details stored separately (not in context) -->
<!-- Path: .context/errors/error-{id}.xml -->
```

#### Documentation Deliverable

**Section in `roadmap-orchestrate-reference.md`**:
```markdown
## Self-Healing Architecture

### Overview
Orchestrators automatically recover from common errors using:
1. **Historical error patterns** (orchestration-errors.xml)
2. **Auto-recovery workflows** (deterministic repair actions)
3. **Human escalation** (when auto-recovery fails or blocked)

### Error → Recovery Loop
[... include flow diagram ...]

### Error Pattern Library
The system maintains a growing library of error patterns:
- Causes and symptoms
- Recovery steps (deterministic)
- Success rates
- Prevention recommendations

[... include XML schema and examples ...]

### Auto-Recoverable vs Human-Required
- **Auto-recoverable**: Success rate > 80%, deterministic recovery
- **Human-required**: Complex issues, spec mismatches, novel errors

### Learning from Errors
Every recovery attempt (success or failure) updates error patterns:
- Success → increase confidence, refine steps
- Failure → mark for human intervention, request pattern improvement
```

---

## Dependencies

### Internal Dependencies
- [x] `/roadmap orchestrate` command implementation (existing)
- [x] `orchestrator-manager.sh` script (existing)
- [x] `compute-state.py` script (existing)
- [x] `active-orchestrations.xml` format (existing)
- [x] `hierarchical-orchestration.md` base documentation (existing)

### External Dependencies
None - pure documentation effort

## Testing Strategy

### Documentation Quality Checks
1. **Completeness**: All AC sections present and complete
2. **Accuracy**: Commands and examples tested and verified
3. **Clarity**: New user can follow without confusion
4. **Integration**: Cross-references between docs work
5. **Examples**: All code examples tested and working

### Validation Procedures
1. Fresh reader test - give docs to someone unfamiliar
2. Command verification - run all example commands
3. Link checking - verify all internal cross-references
4. Example testing - execute all code examples
5. Troubleshooting validation - test each troubleshooting scenario

### Success Criteria
- [ ] New user can orchestrate issues using only documentation
- [ ] All example commands execute successfully
- [ ] Troubleshooting guide resolves common issues
- [ ] Integration points clearly explained
- [ ] Testing procedures reproducible

## Security Considerations

- Documentation examples use safe commands (no destructive operations)
- State file manipulation examples include validation
- Error recovery procedures include safety checks
- No credentials or sensitive data in examples

## Performance Considerations

- Documentation has no runtime performance impact
- Examples demonstrate efficient orchestration patterns
- Resource limit documentation prevents overcommitment
- Capacity management prevents system overload

## Rollback Plan

If documentation is incorrect or confusing:
1. Revert specific sections causing confusion
2. Update based on feedback
3. Re-test with fresh readers
4. Documentation can be iteratively improved without code changes

## Success Metrics

After deployment:
- New users successfully orchestrate issues without assistance
- Support questions about orchestration decrease by 50%
- Common troubleshooting scenarios documented and resolvable
- Integration testing reproducible by any developer
- Dashboard status interpretation clear to all users

## Related Documentation

- [Hierarchical Orchestration Architecture](../orchestration/hierarchical-orchestration.md)
- [Issue Orchestration Architecture](../issue-orchestration-architecture.md)
- [12-Factor Agents Compliance](../twelve-factor-agents/README.md)
- [Orchestration Usage Guide](../orchestration/USAGE.md)

## Implementation Notes

**Documentation Philosophy**:
- Examples over explanation (show don't tell)
- Complete workflows over isolated commands
- Practical troubleshooting over theoretical edge cases
- Progressive disclosure (quick start → deep dive → reference)

**Structure Decisions**:
- Enhance existing docs rather than complete rewrite
- Create focused new docs for specific topics
- Cross-link heavily for navigation
- Include diagrams for complex flows

**Example Strategy**:
- Real commands that can be copy-pasted
- Actual output from test runs
- Common scenarios before edge cases
- Happy path first, error handling second

## Debate Markers

None - specification is straightforward documentation effort.

## Appendix: Example Snippets

### Example: Complete Orchestration Workflow

```bash
# 1. Check current state
cd ~/my-project
./scripts/orchestrator-manager.sh status
# Output: Active: 0 / 3, Capacity available: 3

# 2. View roadmap
cat .orchestration/roadmap.md
# Shows queued issues: #67 (critical), #68 (high), #69 (medium)

# 3. Invoke orchestration
/roadmap orchestrate
# Project-orchestrator spawned
# Checking capacity... 3 slots available
# Selecting highest-priority issues...
# Planning to spawn: #67, #68, #69
# Request approval: Spawn 3 issue-orchestrators? [y/n]

# 4. User approves
y
# Spawning issue-orchestrator for #67...
# Spawning issue-orchestrator for #68...
# Spawning issue-orchestrator for #69...
# Active: 3 / 3 (full capacity)

# 5. Monitor progress
./scripts/orchestrator-manager.sh status
# Active: 3 / 3
#   #67 [critical] Fix auth bug (execute phase, 60% complete)
#   #68 [high] Add search (discussion phase, 20% complete)
#   #69 [medium] Refactor API (validate phase, 85% complete)

# 6. First completion
# Issue #69 completes, creates PR #72
# Hook: post-compact-orchestration.sh runs
# Updates active-orchestrations.xml: #69 → history
# Active: 2 / 3 (1 slot free)

# 7. Auto-spawn next issue
# Project-orchestrator detects capacity
# Checks roadmap queue
# Spawns #70 (next highest priority)
# Active: 3 / 3

# 8. Final state
./scripts/orchestrator-manager.sh status
# Active: 3 / 3
#   #67 [critical] Fix auth bug (complete phase, PR #73 ready)
#   #68 [high] Add search (execute phase, 45% complete)
#   #70 [medium] Performance tuning (discussion phase, 15% complete)
# History: 1 completed (#69)
```

### Example: Troubleshooting Capacity Issues

```bash
# Symptom: Cannot spawn new orchestration
/roadmap orchestrate
# Error: Capacity full (3/3), cannot spawn new orchestrations

# Diagnosis
./scripts/orchestrator-manager.sh status
# Active: 3 / 3
#   #67 (stuck in validate phase for 2 days)
#   #68 (execute phase, making progress)
#   #69 (complete phase, waiting for manual PR creation)

# Resolution 1: Complete stuck orchestration
./scripts/orchestrator-manager.sh complete 69 --pr-number 72 --outcome success
# #69 moved to history, capacity freed

# Resolution 2: Investigate blocked orchestration
cd worktrees/issue-67
cat .context/session-log.xml
# Check phase, errors, blocking issues
# Manual intervention if needed

# Verify capacity
./scripts/orchestrator-manager.sh status
# Active: 2 / 3 (1 slot available)

# Retry orchestration
/roadmap orchestrate
# Should succeed now
```
