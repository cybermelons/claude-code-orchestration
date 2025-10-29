# Issue Orchestration Architecture

## Overview

The issue orchestration system enables parallel development workflows where each GitHub issue gets its own orchestrator agent operating in an isolated worktree. This architecture follows 12-factor agent principles and spec-driven development to maintain clean boundaries and prevent interference between concurrent work streams.

## Core Principles

- **One orchestrator per issue**: Clean boundaries prevent interference
- **Worktree isolation**: Enables true parallel development on single repo
- **Idempotent design**: Multiple instances can run simultaneously safely
- **Spec-driven**: GitHub issue → spec → implementation → PR flow
- **12-factor compliant**: Stateless reducer pattern with external state

## Architecture Overview

```
GitHub Issue #N → Orchestrator Agent → Worktree → Spec → Implementation → PR → Merge
     ↓                    ↓              ↓        ↓           ↓           ↓       ↓
Acceptance Criteria → Task Assignment → Isolation → Contract → Code Changes → Review → Integration
```

## Alignment Layers Implementation

Each orchestrator maintains alignment across all layers:

🎯 **Vision**: GitHub issue acceptance criteria define success metrics
🏗️ **Foundation**: Spec creation/finalization with DEBATE resolution (Factors 1-4)
⚙️ **Operations**: Worktree setup + agent task assignment + validation (Factors 5-8)
🔧 **Architecture**: PR creation + review + merge + cleanup (Factors 9-12)

## Worktree Structure

Each issue gets isolated development environment with two-tier context architecture:

### Issue-Specific Context (Ephemeral)
```
worktrees/issue-{N}-{slug}/
├── .context/                    # Issue-specific state (never committed)
│   ├── session-log.xml         # Issue coordination history
│   ├── spec.md                 # Implementation contract
│   └── hooks/                  # Pre/post-agent automation
├── src/                        # Source code changes
└── [other repo files]          # Full repo context
```
**Lifecycle**: Created with worktree, deleted after PR merge

### Organizational Context (Persistent)
```
.orchestration/                  # Shared knowledge base (committed to git)
├── error-patterns.xml          # Accumulated failure/solution patterns
├── compaction-history.xml      # PR summaries for organizational context
├── agent-metrics.json          # Performance tracking across issues
└── archived-sessions/          # Post-mortem reference logs
    ├── issue-42-session.xml
    ├── issue-43-session.xml
    └── ...
```
**Lifecycle**: Permanent, version-controlled, grows organizational intelligence

### Context Flow
```
Issue Start: .orchestration/ → .context/ (inject prior learning)
Issue End:   .context/ → .orchestration/ (extract new learning)
```

## Memory Architecture

### Two-Tier Context System

**Issue-Specific Context (Ephemeral)**:
- **session-log.xml**: Issue-specific coordination log (`.context/session-log.xml`)
- **orchestrator-state**: Computed from current issue's session-log.xml
- **TodoWrite**: Real-time UI view of current issue progress
- **Lifecycle**: Created with worktree → deleted after PR merge

**Organizational Context (Persistent)**:
- **error-patterns.xml**: Accumulated knowledge base (`.orchestration/error-patterns.xml`)
- **compaction-history.xml**: PR summaries for org context (`.orchestration/compaction-history.xml`)
- **archived-sessions/**: Post-mortem reference logs (`.orchestration/archived-sessions/`)
- **Lifecycle**: Permanent, version-controlled, grows organizational intelligence

### Process Memory Coordination

#### Dual Log Architecture

The orchestration system maintains two distinct logs with separate purposes:

**session-log.xml (Orchestration State)**:
- Issue-specific coordination and phase tracking
- Contains phases, tasks, spec references, agent assignments
- Used by orchestrator to compute current state and next actions
- Archived after compaction, then removed from .context/
- Location: `.context/session-log.xml` (active) → `.orchestration/archived-sessions/` (archived)

**event-log.xml (Command Enforcement)**:
- Bash command validation and enforcement audit trail
- Records hook executions, command approvals, enforcement gates
- Persistent enforcement history for compliance and debugging
- Separate lifecycle from orchestration (enforcement != orchestration)
- Location: `.context/event-log.xml` (active), persists through session

**Key Insight**: These logs complement each other - orchestration tracks *what* should happen, enforcement tracks *what* was validated. Both are necessary for different aspects of the system.

**session-log.xml (Issue-Specific - Factor 3)**:
- Single source of truth for current issue orchestration state
- Compact XML format optimized for token efficiency
- Machine-parseable with 50-70% size reduction vs markdown
- Append-only log enabling complete state recovery within issue scope

**orchestrator-state (Computed State - Factor 12)**:
- Pure function over current issue's session-log.xml (stateless reducer)
- Never stored directly, always computed on demand
- Derived via `computeOrchestratorState(sessionLogXML)`
- No drift possible - state = function(current-issue-log)

**TodoWrite (Volatile UI View)**:
- Real-time interface for active orchestration
- Computed from orchestrator-state
- One-way flow: XML → State → TodoWrite
- Automatically reconstructed on session recovery

**Data Flow Pattern**:
```
session-log.xml (append-only)
    ↓ compute
orchestrator-state (derived)
    ↓ compute
TodoWrite (UI view)
```

Example XML session log:
```xml
<session issue="42" start="2025-09-26T14:00:00Z">
  <phase name="discussion" status="completed" end="2025-09-26T14:30:00Z"/>
  <phase name="implementation" status="in_progress">
    <task id="t1" agent="terminal-1" status="completed" commit="abc123" files="src/auth.ts">
      <assign ts="14:30">Fix auth validation per spec 2.1</assign>
      <update ts="14:35">Added email regex</update>
      <complete ts="14:40">Validation complete</complete>
    </task>
    <task id="t2" agent="terminal-2" status="in_progress" files="src/login.svelte">
      <assign ts="14:45">Update login form component</assign>
    </task>
  </phase>
  <spec status="finalized" path="docs/specs/iss-42-authentication-system.spec.md" last_sync="14:20"/>
  <locks>
    <file path="src/auth.ts" agent="terminal-1" since="14:30"/>
  </locks>
</session>
```

## Hook System Integration

### Claude Code Hooks Configuration

**Automatic Hook Triggering**: Configured in `~/.claude/settings.local.json`:
```json
{
  "hooks": {
    "PreToolUse": [{
      "matcher": "Task",
      "hooks": [{"type": "command", "command": "~/.claude/hooks/pre-agent.sh"}]
    }],
    "PostToolUse": [{
      "matcher": "Task",
      "hooks": [{"type": "command", "command": "~/.claude/hooks/post-agent.sh"}]
    }]
  }
}
```

### Pre-Agent Hook (`~/.claude/hooks/pre-agent.sh`)
**Triggers**: Before every Task tool use
**Context-Aware**: Only logs when `.context/session-log.xml` exists
**Actions**:
- Extracts `subagent_type` and `description` from Claude Code JSON input
- Generates unique task ID with timestamp
- Updates session-log.xml with task assignment
- Logs: `✅ Task T123456789 assigned to {agent-type}`

### Post-Agent Hook (`~/.claude/hooks/post-agent.sh`)
**Triggers**: After every Task tool completion
**Context-Aware**: Only logs when `.context/session-log.xml` exists
**Actions**:
- Finds most recent assigned task in session-log.xml
- Analyzes Task tool result for success/failure
- Updates task status with completion timestamp
- Records current git commit hash
- Logs: `✅ Task T123456789 marked as completed`

**Result**: Every Task tool use in orchestration context is automatically logged to session-log.xml with zero manual intervention required.

## State Management

### Stateless Reducer Pattern (Factor 12)

**No External State Files**: orchestrator-state.json eliminated to prevent sync issues.

**State Computation Function**:
```python
# Implementation: ~/.claude/scripts/compute-state.py
def compute_orchestrator_state(session_log_path='.context/session-log.xml'):
    tree = ET.parse(session_log_path)
    root = tree.getroot()

    return {
        'issue_number': int(root.get('issue', '0')),
        'worktree_path': root.get('worktree', ''),
        'current_phase': get_current_phase(root),
        'spec_status': get_spec_status(root),
        'task_queue': extract_tasks(root),
        'file_locks': extract_file_locks(root),
        'completion_metrics': calculate_metrics(root)
    }

# Usage Pattern:
# Load state: python3 ~/.claude/scripts/compute-state.py
# Returns JSON with complete orchestrator state
```

### Agent Behavior (12-Factor Compliant)
- **Pure function over accumulated state**: No instance variables
- **No internal memory between sessions**: All context from session-log.xml
- **Resumes identically**: computeOrchestratorState() is deterministic
- **Stateless reducer pattern**: state = f(session-log.xml)
- **No sync drift possible**: Single source of truth eliminates inconsistency

## Multi-Orchestrator Coordination

### Shared Resource Management
- Main branch: Read-only reference point
- Each orchestrator owns its worktree exclusively
- GitHub issues: Single source of truth for priorities
- Merge conflicts resolved during PR review phase

### Synchronization Points
- GitHub issue updates trigger spec review
- Main branch changes trigger rebase evaluation
- Completion of dependent issues triggers priority update

## Compaction Strategy

### Error Pattern Learning (Factor 9)

Failed tasks are compacted into reusable patterns for organizational self-healing:

```xml
<!-- .orchestration/error-patterns.xml (persistent across all issues) -->
<error-patterns>
  <pattern id="auth-validation-001" occurrences="3" last-seen="issue-42">
    <context>Email validation in auth service</context>
    <failure>Regex doesn't handle plus-addressing</failure>
    <solution>Use RFC 5322 compliant regex</solution>
    <feed-to-future-tasks>auth, validation, email</feed-to-future-tasks>
  </pattern>
  <pattern id="reactive-store-002" occurrences="2" last-seen="issue-38">
    <context>Svelte store updates not triggering UI</context>
    <failure>Direct mutation instead of .set() or .update()</failure>
    <solution>Always use store methods: $store.set(newValue)</solution>
    <feed-to-future-tasks>svelte, store, reactive</feed-to-future-tasks>
  </pattern>
</error-patterns>
```

**Usage**: When assigning new tasks, orchestrator searches `.orchestration/error-patterns.xml` (organizational knowledge base) by keywords from task.files and task.description, then injects relevant patterns into worker prompts for proactive error prevention. Patterns persist across all issues and accumulate organizational learning.

### Phase-by-Phase Compaction

### Phase 1: During Implementation
- **session-log.xml**: Append-only, full detail for recovery and pause/resume
- **TodoWrite**: Compacted to active tasks only (computed view)
- **Commits**: Granular after each worker run, preserves exact checkpoints
- **Context Window**: Prune completed task details, preserve error patterns
- **File Growth**: Monitor .context/ directory size, trigger cleanup at 10MB

### Phase 2: Pre-PR Compaction
- **session-log.xml**: Extract key decisions → generate pr-summary.md
- **Commits**: Squash implementation commits into logical feature units
- **Error Patterns**: Extract failures → update error-patterns.xml knowledge base
- **Documentation**: Update CLAUDE.md with new patterns, update CHANGELOG.md
- **Campaign Status**: Update CLAUDE.md "Current Architecture Status" section if part of epic
- **Spec Finalization**: Record final divergences in spec.md

### Phase 3: Post-Merge Compaction (Organizational Learning)
- **Extract Learning**: Parse `.context/session-log.xml` for error patterns and task failures
- **Merge Patterns**: Update `.orchestration/error-patterns.xml` with new failure/solution pairs
- **Archive Session**: Copy session log to `.orchestration/archived-sessions/issue-{N}-session.xml`
- **Update History**: Add PR summary to `.orchestration/compaction-history.xml`
- **Commit Learning**: Add `.orchestration/` changes to git (preserves org knowledge)
- **Cleanup Worktree**: Remove `worktrees/issue-{N}/` (ephemeral context deleted)
- **Result**: Clean repo with accumulated institutional knowledge in version control

### Compaction Workflow Discovery (Issue #6 Findings)

**Critical Insight**: Compaction is the natural end of session-based orchestration, not the beginning of a "complete" phase.

**Workflow Philosophy**:
- **During Implementation**: session-log.xml tracks active orchestration state
- **Compaction**: Archive session-log.xml and remove from .context/ (session ends)
- **PR Creation**: Completion declaration (no further orchestration needed)
- **PR Merge**: Issue completion commit (final step)

**Key Behavioral Changes**:
- After compaction, `.context/session-log.xml` no longer exists (archived)
- Phase transitions are not possible or needed after compaction
- Error handling should gracefully explain this is normal post-compaction state
- Scripts should reference archived sessions when .context is missing

**Error Handling Improvements**:
```bash
if [ ! -f .context/session-log.xml ]; then
    echo "ℹ️  No active session found (.context/session-log.xml missing)"
    NEWEST_ARCHIVE=$(find .orchestration/archived-sessions -name "*session.xml" ...)
    if [ -n "$NEWEST_ARCHIVE" ]; then
        echo "📁 Found archived session: $NEWEST_ARCHIVE"
        echo "✅ This is normal after compaction - session already complete!"
        echo "💡 Phase transitions not needed after compaction (PR = completion)"
    fi
fi
```

**Implementation Impact**: Updated session-helpers.sh, compute-state.py, and hooks to handle missing session logs gracefully with helpful user guidance.

### Automatic Triggers
- **During Implementation**: Task completion (micro-compaction)
- **Major Milestone**: Phase transitions (session-log pruning)
- **Commit compaction**: All PRs merged via squash.
- **Size-based**: .context/ directory exceeds 10MB
- **Manual**: `/compact` command for immediate cleanup

### Organizational Context Maintenance

**Growth Management**:
- **error-patterns.xml**: Keep most recent 100 patterns, archive older ones
- **archived-sessions/**: Compress sessions older than 6 months
- **compaction-history.xml**: Rotate entries older than 1 year
- **agent-metrics.json**: Aggregate old metrics into summary statistics

**Maintenance Schedule**:
- **Weekly**: Auto-compact patterns with 0 occurrences in last 30 days (manual for now)
- **Monthly**: Archive session logs older than 6 months to compressed format (manual for now)
- **Quarterly**: Review and merge duplicate error patterns (manual for now)
- **Annually**: Major cleanup with stakeholder review of pattern relevance (manual for now)

**Version Control Strategy**:
- **Commit .orchestration/ changes**: After each issue completion
- **Branch protection**: Require review for direct .orchestration/ modifications
- **Backup strategy**: Regular exports of error-patterns.xml for disaster recovery
- **Team sync**: .orchestration/ committed to main branch, shared across team

### Compaction Benefits
- **Token Efficiency**: Pruned context windows for agent performance
- **Knowledge Preservation**: Error patterns become persistent organizational memory
- **Clean History**: Logical commits in main branch
- **Recovery Capability**: Archived session logs for post-mortem analysis
- **Team Learning**: Shared error patterns across all team members and repos
- **Institutional Memory**: Knowledge survives team member turnover

## Data Flow Architecture

```mermaid
GitHub Issue → Spec Creation → Worktree Setup → Agent Assignment →
Implementation → Validation → Compaction → PR Creation → Review →
Merge → Cleanup → Issue Closure
```

Each phase appends progress to session-log.xml. Orchestrator state is computed on-demand from the XML log, ensuring perfect consistency and recovery capability.

## Agent API Index

**Architecture Note**: Most orchestration operations use git/gh CLI commands directly. Only complex logic that benefits from agent abstraction is implemented as separate agents.

### Required Agents
- **implement-agent**: ✅ EXISTS - Executes concrete code changes directly
  - Performs file operations using Read, Edit, Write tools
  - Handles implementation tasks within worktree isolation
  - Logs all changes to session-log.xml in real-time

### Available Agents
- **task-decomposer**: ✅ EXISTS - Breaks features into 3-10 step tasks
  - Analyzes spec sections and creates granular, dependency-ordered tasks
  - Outputs structured JSON with task dependencies

- **spec-sync-validator**: ✅ EXISTS - Detects spec/implementation discrepancies
  - Compares spec.md requirements against actual code changes
  - Generates validation reports for orchestrator review

### Operations Handled by CLI (Not Agents)
- **Worktree Management**: `git worktree add/remove` commands
- **GitHub Integration**: `gh issue` and `gh pr` commands
- **Commit Management**: `git commit`, `git rebase -i` commands
- **Session Recovery**: `computeOrchestratorState()` function (not agent)
- **Human Interaction**: Direct terminal prompts (no agent wrapper needed)
- **Context Compaction**: `/compact-issue` command with automated git operations

## Divergence Protocol

Following existing spec-driven workflow patterns:
divergence is measured by the magnitude of changes 
from the spec implementation to the final PR.

### Minor Divergence
- Human updates spec.md in same worktree
- Document reason in spec "Divergences from Spec" section
- Continue implementation with amended spec

### Major Divergence
accept defeat and move on. keep it tracked,
noting it for future visibility.

- note large divergence in PR title
- create new related issue to address divergence
- add visibility to divergences
- add issue reference in PR closing
- Merge Pr

### Blocking Divergence
- Stop current implementation
- Create new design issue
- Archive current worktree state
- Start fresh orchestration cycle

## Session Recovery Protocol

### Automatic Recovery
1. Load session-log.xml from worktree/.context/
2. Parse session-log.xml for last known state via computeOrchestratorState()
3. Populate TodoWrite from pending tasks
4. Resume orchestration from interruption point

### Manual Recovery
```bash
/issue {number} 
```
should automatically resume the session,
because the dir is already created.

### Recovery Validation
- Verify worktree integrity via git
- Check file lock consistency
- Validate spec alignment
- Confirm agent availability

## Success Metrics

- **Parallel Development**: Multiple issues progress simultaneously
- **Clean Integration**: PRs merge without conflicts
- **State Recovery**: Orchestration resumes flawlessly after interruption
- **Spec Compliance**: Implementation matches finalized specifications
- **Resource Isolation**: No cross-orchestrator interference

## Pseudocode Flow Outline

```pseudocode
FUNCTION issue_orchestration(issue_number):
    // Initialize Phase (Vision → Foundation)
    worktree = create_worktree(issue_number)
    orchestrator_state = init_orchestrator_state(issue_number)
    spec = sync_github_issue_to_spec(issue_number)

    WHILE spec.has_debate_markers():
        spec = resolve_debates_with_stakeholders(spec)
        log_to_session("SPEC: Resolved debates for issue " + issue_number)

    finalize_spec(spec)
    update_orchestrator_state(phase="implementation")

    // Execute Phase (Operations)
    WHILE implementation_incomplete():
        tasks = decompose_next_milestone(spec, orchestrator_state)

        FOR EACH task IN tasks:
            // TodoWrite coordination
            add_to_todowrite(task, status="assigned")
            log_to_session("ASSIGN: " + task.description + " → Terminal " + task.terminal)

            // Worker execution
            worker_result = assign_to_worker(task)

            // Validation coordination
            update_todowrite(task, status="in_progress")
            log_to_session("UPDATE: Terminal " + task.terminal + " working on " + task.description)

            IF worker_result.success:
                update_todowrite(task, status="completed")
                log_to_session("COMPLETE: " + task.description + " → " + worker_result.commit_hash)
            ELSE:
                log_to_session("FAILED: " + task.description + " → " + worker_result.error)
                handle_task_failure(task, worker_result)

    // Validate Phase (Architecture - Part 1)
    validation_results = validate_implementation(spec, worktree)
    log_to_session("VALIDATE: " + validation_results.summary)

    IF validation_results.has_divergences():
        update_spec_with_divergences(spec, validation_results.divergences)
        log_to_session("DIVERGENCE: Updated spec with implementation reality")

    // Complete Phase (Architecture - Part 3)
    pr = create_pull_request(worktree, spec)
    log_to_session("PR: Created #" + pr.number + " for issue #" + issue_number)

    WAIT FOR pr.approved():
        log_to_session("PR: Awaiting review for #" + pr.number)

    merge_result = merge_to_main(pr)
    cleanup_worktree(worktree)
    log_to_session("COMPLETE: Issue #" + issue_number + " merged and closed")
    close_github_issue(issue_number)
    archive_orchestrator_state(orchestrator_state)


    RETURN orchestration_summary(issue_number, merge_result)

// Memory Coordination Functions
FUNCTION add_to_todowrite(task, status):
    todowrite.add(content=task.description, status=status, activeForm=task.active_description)

FUNCTION log_to_session(message):
    timestamp = current_timestamp()
    session_log.append(timestamp + ": " + message)

FUNCTION recover_orchestration_state(issue_number):
    session_history = load_file("worktrees/issue-" + issue_number + "/.context/session-log.xml")
    orchestrator_state = computeOrchestratorState(session_history)

    // Rebuild TodoWrite from orchestrator state
    FOR EACH task IN orchestrator_state.task_queue:
        IF task.status != "completed":
            add_to_todowrite(task, task.status)

    // Resume from last known phase
    RETURN orchestrator_state.current_phase

// Hook Integration
FUNCTION pre_agent_hook(task):
    log_to_session("PRE-AGENT: Starting " + task.description)
    lock_files(task.file_list)
    update_todowrite(task, status="in_progress")
    capture_git_state()

FUNCTION post_agent_hook(task, result):
    log_to_session("POST-AGENT: " + task.description + " → " + result.status)
    release_file_locks(task.file_list)
    commit_changes()
    update_todowrite(task, status=result.status)
    validate_no_regressions()
    update_orchestrator_state(task.id, result)
```
