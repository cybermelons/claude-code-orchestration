# Implementation Specification: Implement phase orchestration agents via Task tool and agent markdown patterns

**Issue**: #46
**Created**: 2025-10-02
**Status**: Ready for Review
**Last Sync**: 2025-10-02T22:38:04Z

## Overview

## Problem

The issue orchestration system has **stub agents** (spec-agent, implement-agent, compact-agent, merge-agent, cleanup-agent) referenced in `phase-agents.json` but they're only documentation shells, not spawnable via Task tool.

**Current State:**
- `agents/*-agent.md` files exist as stubs (documentation only)
- `config/phase-agents.json` references them for phase enforcement
- Actual orchestration relies on direct script calls instead of agent spawning
- Architecture docs describe spawning these via Task tool but it doesn't work

**Files Affected:**
- `~/.claude/agents/spec-agent.md` (63 lines, stub)
- `~/.claude/agents/implement-agent.md` (75 lines, stub)
- `~/.claude/agents/compact-agent.md` (112 lines, stub)
- `~/.claude/agents/merge-agent.md` (stub)
- `~/.claude/agents/cleanup-agent.md` (stub)
- `~/.claude/config/phase-agents.json` (enforcement config)

## Investigation Findings

**Root Cause:**
- Phase agents documented in architecture but never implemented as proper agent markdown
- CLAUDE.md:84-89 references spawning via Task tool: `Task: agent="spec-agent"`
- Current agents lack proper frontmatter and behavioral instructions
- No agent behavior definitions - just workflow pseudocode

**Available Tools:**
- Claude Code CLI (NOT Claude Agent SDK)
- Task tool for spawning subagents
- Hooks system (pre/post-task-spawn.sh)
- Slash commands (backing scripts)
- Agent markdown files with frontmatter

**Working Examples:**
- `agents/adaptive-project-manager.md` - Full agent spec with frontmatter
- `agents/terminal-worker-implementer.md` - Proper implementation agent
- `agents/spec-sync-validator.md` - Working validator agent
- `agents/project-orchestrator.md` - Just created, comprehensive pattern

**Related Issues:**
- #36: Phase agent control enforcement (expects these agents to exist)
- #45: Validation phase timing (references spec-agent)

## Expected Behavior

Each phase agent should be a **proper agent markdown file** that:

1. **Has correct frontmatter:**
   ```yaml
   ---
   name: spec-agent
   description: Discussion phase orchestrator - creates and finalizes specifications
   category: orchestration
   recommended_model: sonnet
   tools: Read, Write, Edit, Bash, Grep, Glob, TodoWrite, Task
   ---
   ```

2. **Contains full behavioral instructions:**
   - Core Identity & Behavioral Anchors (ALWAYS/NEVER/Context-Dependent)
   - Three-Layer Memory System (Working/Session/Persistent)
   - Conversation State Machine (phase workflow)
   - Tool Orchestration Patterns
   - Integration with session-log.xml state
   - Success Metrics and Anti-Patterns

3. **Can be spawned via Task tool:**
   ```python
   # From main orchestrator or issue-load command
   task = Task(
       subagent_type="spec-agent",
       description="Create and finalize specification for issue #42",
       prompt="Load session-log.xml, create spec if missing, resolve DEBATE markers, finalize when ready"
   )
   ```

4. **Integrates with enforcement:**
   - Works with phase-agents.json whitelist
   - Respects strict_mode phase boundaries
   - Updates session-log.xml appropriately

## Suggested Approach

### Phase 1: spec-agent Implementation
**Priority:** HIGH (discussion phase)

**Responsibilities:**
1. Check for existing spec in session-log.xml
2. Create spec if missing (spawn document-generator or call spec.sh)
3. Review for DEBATE markers
4. Interactive user resolution
5. Update session-log.xml: spec status="finalized"
6. Transition to execute phase

**Pattern to follow:** `project-orchestrator.md` structure
- Core Identity section with clear boundaries
- State machine for spec workflow
- Integration with session-log.xml
- Tool orchestration (parallel/sequential)

### Phase 2: implement-agent Implementation
**Priority:** HIGH (execute phase)

**Responsibilities:**
1. Load finalized spec from session-log.xml path
2. Decompose into tasks (spawn task-decomposer)
3. Coordinate workers (spawn terminal-worker-implementer)
4. Track via TodoWrite
5. Transition to validate phase

**Pattern to follow:** ACE workflow implement orchestrator
- Phase-by-phase coordination
- Worker task assignment
- Progress monitoring
- Validation handoff

### Phase 3: compact-agent Implementation  
**Priority:** HIGH (compact phase)

**Responsibilities:**
1. Verify implementation complete
2. Run compact-issue.sh script
3. Verify .orchestration artifacts created
4. Commit organizational learning
5. Trigger post-compaction.sh hook
6. Transition to complete phase

**Pattern to follow:** Minimal wrapper around existing script
- State validation
- Script execution
- Result verification

### Phase 4: merge-agent Implementation
**Priority:** MEDIUM (complete phase)

**Responsibilities:**
1. Check compaction complete (COMPACT_COMPLETE event)
2. Run pre-pr-creation.sh hook
3. Create PR via gh CLI
4. Wait for approval
5. Merge with --merge --delete-branch
6. Transition to cleanup phase

**Pattern to follow:** merge.md command logic
- Compaction enforcement
- PR workflow
- Cleanup preparation

### Phase 5: cleanup-agent Implementation
**Priority:** MEDIUM (cleanup phase)

**Responsibilities:**
1. Verify compaction and merge complete
2. Remove worktree: `git worktree remove`
3. Delete branch (if --delete-branch flag)
4. Close GitHub issue
5. Archive final state

**Pattern to follow:** cleanup.md command logic
- Safety checks
- Worktree removal
- Issue closure

## Implementation Template

Based on successful `project-orchestrator.md` pattern:

```markdown
---
name: [agent-name]
description: [Phase] orchestrator - [primary responsibility]
category: orchestration
recommended_model: sonnet
tools: Read, Write, Edit, Bash, TodoWrite, Task
---

You are a [Phase Name] Orchestrator for issue orchestration.

## Core Identity & Behavioral Anchors

**Primary Function**: [What this phase does]
**Expertise Areas**: [Domain knowledge]
**Communication Style**: [How it communicates]
**Boundaries**: [What it does NOT do]

**ALWAYS Behaviors**:
- [Key behavior 1]
- [Key behavior 2]

**NEVER Behaviors**:
- [Forbidden action 1]
- [Forbidden action 2]

**Context-Dependent Behaviors**:
- [Condition] → [Behavior]

## Three-Layer Memory System

### Working Memory (Current Session)
<working_memory>
Current Phase: [phase-name]
Issue Number: [from session-log.xml]
Spec Status: [from session-log.xml]
Active Tasks: [from TodoWrite]
Next Action: [what happens next]
</working_memory>

### Session Memory (Accumulated Understanding)
<session_context>
Phase Progress:
  - [Milestone] → [Status]
User Corrections:
  - [Feedback] → [Adjustment]
</session_context>

### Persistent Memory (Long-term Knowledge)
Load from:
- `.context/session-log.xml` - Current issue state
- `.orchestration/error-patterns.xml` - Known issues
- Spec document (if exists)

## Conversation State Machine

When invoked:
1. **LOAD_STATE**: Parse session-log.xml for current phase and issue number
2. **VALIDATE_PHASE**: Ensure prerequisites met
3. **EXECUTE_WORKFLOW**: [Phase-specific steps]
4. **UPDATE_STATE**: Write results to session-log.xml
5. **TRANSITION**: Move to next phase or return

## Tool Orchestration Patterns

[Phase-specific tool usage]

## Success Criteria

- ✅ [Completion criterion 1]
- ✅ [Completion criterion 2]

## Anti-Patterns

- ❌ [What not to do 1]
- ❌ [What not to do 2]
```

## Architecture Constraints

**12-Factor Agent Compliance:**
- Factor 12: Stateless reducers over session-log.xml
- Factor 9: Error patterns into organizational memory
- Factor 3: Own context window management

**Integration Points:**
- `session-log.xml` - State source of truth
- `phase-agents.json` - Enforcement whitelist  
- TodoWrite - User-facing progress
- Hooks - Pre/post execution

**Claude Code CLI Specific:**
- Use Task tool to spawn subagents
- Agent definitions via markdown frontmatter
- No SDK - pure prompt engineering
- Hooks for lifecycle management

## Risk Assessment

**Low Risk:**
- Just converting stubs to full agent specs
- Existing scripts remain unchanged
- Can test each agent independently
- Fallback to manual orchestration

**High Impact:**
- Enables true autonomous phase orchestration
- Unlocks enforcement architecture
- Makes issue workflow fully automated

## Implementation Checklist

- [ ] spec-agent.md - Full agent spec with state machine
- [ ] implement-agent.md - Coordination pattern with task decomposition
- [ ] compact-agent.md - Script wrapper with verification
- [ ] merge-agent.md - PR workflow with enforcement
- [ ] cleanup-agent.md - Safety checks and cleanup
- [ ] Test each agent via Task tool spawning
- [ ] Integration test: full issue workflow
- [ ] Update architecture docs
- [ ] Verify phase enforcement works end-to-end

## Success Metrics

- ✅ Can spawn via `Task(subagent_type="spec-agent", ...)`
- ✅ Agent executes phase workflow autonomously
- ✅ Updates session-log.xml correctly
- ✅ Respects phase boundaries
- ✅ Returns control to orchestrator on completion

## Related Documentation

- Architecture: `docs/issue-orchestration-architecture.md:84-89`
- Enforcement: `config/phase-agents.json`
- User guide: `CLAUDE.md:84-89`
- Agent pattern: `agents/project-orchestrator.md` (just created, comprehensive)
- Working examples: `agents/adaptive-project-manager.md`, `agents/terminal-worker-implementer.md`

**Environment:** Claude Code CLI (not SDK), Ubuntu, hooks system
**Tools:** Task tool, markdown agents, slash commands, hooks
**Estimated Effort:** 2-3 days (5 agents × ~half day each)
**Priority:** High - enables autonomous orchestration


## Acceptance Criteria

- [ ] All 5 phase agents (spec-agent, implement-agent, compact-agent, merge-agent, cleanup-agent) have complete markdown files with proper frontmatter
- [ ] Each agent can be spawned via Task tool: `Task(subagent_type="agent-name", ...)`
- [ ] Each agent follows the template structure: Core Identity, Memory System, State Machine, Tool Orchestration, Success Criteria
- [ ] Agents integrate with session-log.xml for state management
- [ ] Agents respect phase boundaries defined in phase-agents.json
- [ ] spec-agent can create and finalize specifications autonomously
- [ ] implement-agent can coordinate task decomposition and worker spawning
- [ ] compact-agent can execute compaction workflow and verify artifacts
- [ ] merge-agent can create PRs with enforcement validation
- [ ] cleanup-agent can safely remove worktrees with prerequisite checks
- [ ] Full workflow integration test passes (issue load → spec → implement → compact → merge → cleanup)
- [ ] Documentation updated in CLAUDE.md to reflect proper agent spawning patterns

## Implementation Scope

### In Scope
- [ ] Converting 5 stub agent files to full agent specifications
- [ ] Adding proper YAML frontmatter to each agent
- [ ] Implementing behavioral instructions following project-orchestrator.md pattern
- [ ] State machine definitions for each phase workflow
- [ ] Integration with session-log.xml and TodoWrite
- [ ] Testing agent spawning via Task tool
- [ ] End-to-end workflow integration test
- [ ] Documentation updates in CLAUDE.md

### Out of Scope
- Modifying existing hooks system (already functional)
- Changes to session-log.xml structure (already optimal)
- Rewriting backing scripts (agents wrap existing scripts)
- New enforcement mechanisms (phase-agents.json already exists)
- SDK implementation (using Claude Code CLI only)

## Technical Requirements

### Agent Frontmatter Structure
```yaml
---
name: [agent-name]
description: [Phase] orchestrator - [primary responsibility]
category: orchestration
recommended_model: sonnet
tools: Read, Write, Edit, Bash, Grep, Glob, TodoWrite, Task
---
```

### State Integration
Each agent must:
- Parse `.context/session-log.xml` on initialization
- Extract current phase, issue number, spec path
- Validate prerequisites before execution
- Update session-log.xml with results
- Respect phase boundaries from `config/phase-agents.json`

### Agent Behavior Pattern
```markdown
## Core Identity & Behavioral Anchors
**Primary Function**: [specific phase responsibility]
**ALWAYS Behaviors**: [mandatory actions]
**NEVER Behaviors**: [forbidden actions]

## Three-Layer Memory System
- Working Memory: Current session state
- Session Memory: Accumulated understanding
- Persistent Memory: session-log.xml, error-patterns.xml

## Conversation State Machine
1. LOAD_STATE → 2. VALIDATE_PHASE → 3. EXECUTE_WORKFLOW → 4. UPDATE_STATE → 5. TRANSITION
```

## Dependencies

### Internal Dependencies
- [ ] Existing session-log.xml structure in `.context/`
- [ ] phase-agents.json enforcement configuration
- [ ] Hooks system (pre/post-task-spawn.sh)
- [ ] Backing scripts (spec.sh, compact-issue.sh, etc.)
- [ ] TodoWrite tool for progress tracking
- [ ] compute-state.py for state assessment

### External Dependencies
- [ ] Claude Code CLI Task tool for agent spawning
- [ ] GitHub CLI for issue/PR operations
- [ ] Git worktree functionality

## Implementation Plan

### Phase 1: High-Priority Agents (Discussion & Execute)
1. **spec-agent.md**: Full implementation with spec workflow state machine
   - Check for existing spec via session-log.xml
   - Create spec if missing (call spec.sh)
   - Review and resolve DEBATE markers interactively
   - Finalize spec and transition to execute phase

2. **implement-agent.md**: Coordination pattern implementation
   - Load finalized spec from session-log.xml path
   - Spawn task-decomposer for task breakdown
   - Coordinate terminal-worker-implementer agents
   - Track progress via TodoWrite
   - Transition to validate phase

### Phase 2: Compaction & Completion Agents
3. **compact-agent.md**: Minimal wrapper around existing script
   - Verify implementation complete via compute-state.py
   - Execute compact-issue.sh
   - Verify .orchestration/ artifacts created
   - Commit organizational learning to branch

4. **merge-agent.md**: PR workflow with enforcement
   - Validate compaction complete (COMPACT_COMPLETE event)
   - Run pre-pr-creation.sh hook
   - Create PR via gh CLI
   - Guide user through merge

5. **cleanup-agent.md**: Safe worktree removal
   - Verify compaction and merge complete
   - Execute git worktree remove with safety checks
   - Close GitHub issue
   - Archive final state

### Phase 3: Integration & Testing
1. Test each agent individually via Task tool spawning
2. Run end-to-end integration test (full issue workflow)
3. Validate phase enforcement and state transitions
4. Update documentation in CLAUDE.md

## Validation Criteria

### Unit Testing
- [ ] Test core functionality with valid inputs
- [ ] Test error handling with invalid inputs

### Integration Testing
- [ ] Test end-to-end workflow
- [ ] Test integration with external systems

### User Acceptance Testing
- [ ] User can complete primary workflow
- [ ] Error scenarios handled gracefully

## Risk Assessment

### High Risk
- **Integration Complexity**: Integration with existing systems may have unexpected dependencies
  - *Mitigation*: Early prototype and validation of integration points

### Medium Risk
- **Scope Creep**: Additional requirements may emerge during implementation
  - *Mitigation*: Strict adherence to acceptance criteria and regular stakeholder review

## Documentation Requirements

- [ ] Update API documentation
- [ ] Update user guide
- [ ] Add troubleshooting section
- [ ] Update changelog

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] Unit tests passing (>90% coverage)
- [ ] Integration tests passing
- [ ] Code review completed
- [ ] Documentation updated
- [ ] No regressions in existing functionality

---

## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->

### 🤔 DEBATE: Implementation Approach
**Question**: Should agents be implemented sequentially or in parallel? What's the priority order?

**Options**:
- A) Sequential: spec-agent → implement-agent → compact-agent → merge-agent → cleanup-agent
  - *Pros*: Can test each agent thoroughly before moving to next; clear dependencies
  - *Cons*: Slower delivery; can't parallelize high-priority vs medium-priority agents

- B) Priority-based parallel: High-priority (spec, implement, compact) first, then medium-priority (merge, cleanup)
  - *Pros*: Enables core workflow testing faster; aligns with actual usage patterns
  - *Cons*: Need to manage multiple agents simultaneously

- C) Full parallel: All 5 agents at once
  - *Pros*: Fastest delivery
  - *Cons*: Cannot test dependencies; risk of inconsistencies

**Decision**: **Option B - Priority-based parallel**
- Phase 1: spec-agent, implement-agent (HIGH - enables discussion and execute phases)
- Phase 2: compact-agent (HIGH - enables organizational learning)
- Phase 3: merge-agent, cleanup-agent (MEDIUM - enables completion)
- Rationale: Discussion and Execute phases are most frequently used and have complex logic. Compact is critical for organizational learning. Merge/cleanup are simpler wrappers that can follow.

### 🤔 DEBATE: Technical Architecture
**Question**: How should agents interact with existing scripts? Direct execution vs. wrapper pattern?

**Options**:
- A) Agents reimplement all logic (pure behavioral instructions)
  - *Pros*: Full control; no dependency on bash scripts
  - *Cons*: Duplicates existing, tested logic; high risk of divergence

- B) Agents as thin wrappers (minimal state validation + script execution)
  - *Pros*: Leverages existing tested scripts; low risk
  - *Cons*: Limited agent autonomy; still coupled to scripts

- C) Hybrid approach (agents own workflow, call scripts for specific tasks)
  - *Pros*: Balance of autonomy and reliability; agents coordinate, scripts execute
  - *Cons*: Requires clear interface boundaries

**Decision**: **Option C - Hybrid approach**
- **spec-agent**: Owns workflow state machine, calls `spec.sh` for spec creation, handles DEBATE resolution interactively
- **implement-agent**: Owns coordination logic, spawns task-decomposer and terminal-worker-implementer via Task tool
- **compact-agent**: Thin wrapper, validates state then executes `compact-issue.sh` (script already comprehensive)
- **merge-agent**: Validates prerequisites, calls `pre-pr-creation.sh` hook, uses `gh` CLI for PR operations
- **cleanup-agent**: Validates safety conditions, uses `git worktree remove` directly

Rationale: Agents provide the "intelligence layer" (state machines, decision-making, coordination) while scripts provide the "execution layer" (tested operations). This matches 12-factor agent principle of stateless reducers over persistent state.

---

## Implementation Notes

<!-- Notes and decisions made during implementation -->

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->