# Implementation Specification: Enforce strict phase agent control and add orchestrator action visibility

**Issue**: #36
**Created**: 2025-10-01
**Status**: Draft
**Last Sync**: 2025-10-01T20:53:31Z

## Overview

This specification defines a phase enforcement and action logging system for issue orchestration. The system ensures orchestrators follow documented workflow patterns by:

1. **Enforcing phase-agent whitelists**: Only designated agents can run in each orchestration phase
2. **Logging orchestrator actions**: All direct file operations and agent spawns are tracked
3. **Providing visibility**: Action data exposed via compute-state.py for monitoring
4. **Preventing drift**: Architectural decisions are enforced programmatically

**Implementation Approach**: Hook-based enforcement with XML action logging, building on existing session-log.xml infrastructure.

**Key Decision**: Block unauthorized agent spawns + Log all orchestrator actions for visibility.

## Problem

The current orchestration system allows orchestrators to perform undocumented actions outside of the defined phase agents, leading to:
- **Lack of enforcement**: Orchestrators can make ad-hoc edits directly instead of spawning designated agents
- **Poor visibility**: Direct orchestrator actions (file edits, reads, etc.) aren't tracked or audited
- **Workflow divergence**: Actual behavior can drift from documented architecture

## Investigation Findings

### Current Architecture Analysis
- **Files examined**: 
  - `~/.claude/docs/issue-orchestration-architecture.md` - Defines 5-phase workflow with specific agents
  - `~/.claude/commands/prime_issue_orchestration.md` - Shows agent spawning patterns
  - `~/.claude/CLAUDE.md` - Lists phase agents but no enforcement mechanism

- **Key findings**:
  - 5 defined phase agents: `spec-agent`, `implement-agent`, `compact-agent`, `merge-agent`, `cleanup-agent`
  - Session-log.xml tracks tasks with agent attribution
  - No mechanism prevents orchestrator from editing files directly
  - Previous approval gates work (issue-1) provides foundation but doesn't address this gap

### Current State
```
Phase Agent Usage (from CLAUDE.md):
- Discussion phase → Task: agent="spec-agent"
- Execute phase → Task: agent="implement-agent"  
- Compact phase → Task: agent="compact-agent"
- Complete phase → Task: agent="merge-agent"
- Cleanup phase → Task: agent="cleanup-agent"
```

**Gap**: Nothing enforces that ONLY these agents run during their phases.

## Expected Behavior

1. **Phase-exclusive agent enforcement**: Each phase should ONLY allow its designated agent(s) to run
2. **Action visibility**: ALL orchestrator actions (especially file operations) should be logged
3. **Audit trail**: Complete record of who (orchestrator vs agent) performed each action
4. **Validation hooks**: Pre-phase checks ensuring only approved agents can be spawned

## Suggested Approach

### 1. Phase State Machine with Agent Whitelist
```python
PHASE_AGENTS = {
    'discussion': ['spec-agent', 'spec-sync-validator'],
    'execute': ['implement-agent', 'terminal-worker-implementer', 'task-decomposer'],
    'compact': ['compact-agent'],
    'complete': ['merge-agent'],
    'cleanup': ['cleanup-agent']
}
```

### 2. Orchestrator Action Logging
- Create `.context/orchestrator-actions.xml` alongside session-log.xml
- Log ALL Tool usage by orchestrator: Read, Write, Edit, Bash
- Include timestamp, tool, parameters, phase context

### 3. Enforcement Mechanisms
- **Prompt engineering**: Update orchestrator instructions to forbid direct edits
- **Hook validation**: Pre-agent-spawn hook checks against whitelist
- **State computation**: Add `unauthorized_actions` field to compute-state.py
- **Visibility layer**: Show orchestrator actions in `/issue` dashboard

### 4. Implementation Files to Modify
- `~/.claude/scripts/session-helpers.sh` - Add orchestrator action logging
- `~/.claude/scripts/compute-state.py` - Add phase enforcement validation
- `~/.claude/hooks/pre-agent-spawn.sh` - New hook for agent whitelist checking
- `~/.claude/templates/orchestrator-instructions.md` - Strict phase behavior rules

## Benefits

- **Predictable behavior**: Orchestration follows documented patterns exactly
- **Better debugging**: All actions visible when issues arise  
- **Compliance**: Ensures architectural decisions are enforced
- **Learning**: Captured patterns reflect actual agent work, not ad-hoc edits

## Risk Assessment

**Low risk** - Changes are additive:
- No breaking changes to existing workflows
- Logging adds visibility without altering behavior
- Enforcement can be rolled out progressively
- Builds on existing approval gates foundation

## Related Issues
- Builds upon approval gates architecture from previous work
- Complements session-log.xml tracking system
- Enhances compaction process with better attribution

## Acceptance Criteria

- [ ] Only whitelisted agents can run in each phase
- [ ] All orchestrator file operations are logged to `.context/orchestrator-actions.xml`
- [ ] Unauthorized agent spawn attempts are blocked and reported
- [ ] Action visibility integrated into `/issue` dashboard (compute-state.py output)
- [ ] Documentation updated with enforcement rules

## Implementation Scope

### In Scope
- Phase-agent whitelist enforcement via hooks
- Orchestrator action logging system (`.context/orchestrator-actions.xml`)
- State computation integration (`compute-state.py` extensions)
- Prompt engineering updates to orchestrator instructions
- Validation and testing framework
- Documentation updates

### Out of Scope
- SDK migration dependencies (handled separately in issues #15-24)
- Retroactive analysis of existing archived sessions
- Performance optimizations beyond basic implementation
- UI dashboard for action visualization (Phase 2 feature)

## Technical Requirements

### Data Model Changes

**New XML Schema: `.context/orchestrator-actions.xml`**
```xml
<orchestrator-actions>
  <action id="A{timestamp}" ts="2025-10-01T20:00:00Z" phase="execute">
    <tool>Edit</tool>
    <file>src/auth.ts</file>
    <description>Direct file edit by orchestrator</description>
    <authorized>false</authorized>
  </action>
  <action id="A{timestamp}" ts="2025-10-01T20:05:00Z" phase="execute">
    <tool>Task</tool>
    <agent>terminal-worker-implementer</agent>
    <description>Spawned authorized agent</description>
    <authorized>true</authorized>
  </action>
</orchestrator-actions>
```

**compute-state.py Output Extension**
```python
{
  "orchestrator_actions": {
    "total_actions": 15,
    "unauthorized_actions": 2,
    "actions_by_phase": {...},
    "recent_violations": [...]
  },
  "phase_compliance": {
    "current_phase": "execute",
    "allowed_agents": ["implement-agent", "terminal-worker-implementer"],
    "violations": []
  }
}
```

### Hook Integration

**New Hook: `~/.claude/hooks/pre-task-spawn.sh`**
- Triggers before every Task tool use
- Validates agent against phase whitelist
- Blocks unauthorized agent spawns
- Logs validation results to orchestrator-actions.xml

**New Hook: `~/.claude/hooks/log-orchestrator-action.sh`**
- Logs ALL orchestrator tool usage
- Captures: Read, Write, Edit, MultiEdit, Bash operations
- Records to `.context/orchestrator-actions.xml`
- Called via PreToolUse hook for non-Task tools

## Dependencies

### Internal Dependencies
- session-log.xml schema (exists)
- compute-state.py state computation (exists)
- Hook system in settings.local.json (configured)
- Phase definitions in prime_issue_orchestration.md (exists)

### External Dependencies
- Python 3 with xml.etree.ElementTree
- Bash 4+ for hook scripts
- Git worktree functionality

## Implementation Plan

### Phase 1: Action Logging Infrastructure
**Goal**: Create orchestrator action logging system

1. **Create orchestrator-actions.xml schema**
   - Define XML structure for action logging
   - Create template initialization in session-helpers.sh
   - Add to `.context/` directory structure

2. **Implement log-orchestrator-action.sh hook**
   - Parse tool usage from Claude Code hook context
   - Extract: tool name, parameters, file paths, phase
   - Append to `.context/orchestrator-actions.xml`
   - Handle concurrent access (file locking)

3. **Configure PreToolUse hook in settings.local.json**
   - Add matcher for Read, Write, Edit, MultiEdit tools
   - Call log-orchestrator-action.sh for each invocation
   - Ensure Task tool is excluded (handled separately)

### Phase 2: Phase Enforcement System
**Goal**: Implement agent whitelist validation

1. **Define PHASE_AGENTS whitelist**
   - Create `~/.claude/config/phase-agents.json`
   - Map each phase to allowed agent list
   - Include validation helper functions

2. **Implement pre-task-spawn.sh hook**
   - Parse Task tool parameters for agent type
   - Load current phase from session-log.xml
   - Validate against PHASE_AGENTS whitelist
   - Block if unauthorized, log to orchestrator-actions.xml
   - Return error message for Claude

3. **Configure PreToolUse hook for Task tool**
   - Add Task-specific matcher in settings.local.json
   - Call pre-task-spawn.sh before agent spawning
   - Handle hook failure gracefully

### Phase 3: State Computation Integration
**Goal**: Expose action data via compute-state.py

1. **Extend compute-state.py parser**
   - Parse `.context/orchestrator-actions.xml`
   - Count total actions, unauthorized actions
   - Group by phase and tool type
   - Identify recent violations

2. **Add phase_compliance field**
   - Load PHASE_AGENTS configuration
   - Report current phase's allowed agents
   - List any violations in current session

3. **Update /issue dashboard**
   - Display orchestrator action summary
   - Highlight unauthorized actions
   - Show phase compliance status

### Phase 4: Prompt Engineering & Documentation
**Goal**: Update orchestrator behavior instructions

1. **Update prime_issue_orchestration.md**
   - Add "NEVER make direct file edits" rule
   - Emphasize agent spawning for all operations
   - Document action logging system

2. **Update CLAUDE.md**
   - Document phase enforcement system
   - Explain when violations occur
   - Provide troubleshooting guide

3. **Create enforcement guide**
   - Document for future contributors
   - Explain architecture decisions
   - Provide examples of compliant workflows

## Validation Criteria

### Unit Testing
- [ ] Test orchestrator-actions.xml logging with various tool types
- [ ] Test phase-agent whitelist validation logic
- [ ] Test compute-state.py parsing of action log
- [ ] Test hook error handling (missing files, invalid XML)
- [ ] Test concurrent access to orchestrator-actions.xml

### Integration Testing
- [ ] Run full issue workflow with enforcement enabled
- [ ] Verify unauthorized agent spawn is blocked
- [ ] Verify authorized agent spawn succeeds
- [ ] Test action logging across phase transitions
- [ ] Validate compute-state.py output includes action data

### Manual Validation Testing
- [ ] Attempt direct file edit as orchestrator → Should be logged
- [ ] Spawn correct agent in discussion phase → Should succeed
- [ ] Spawn wrong agent in discussion phase → Should be blocked
- [ ] Verify `/issue` dashboard shows action summary
- [ ] Check that session-log.xml and orchestrator-actions.xml remain in sync

## Testing Strategy

### Test Issue Setup
Create test issue (#999 or similar) with controlled scenario:
1. Initialize worktree with enforcement enabled
2. Attempt various authorized/unauthorized actions
3. Verify logging and blocking behavior
4. Validate state computation accuracy
5. Clean up test worktree

### Regression Testing
- [ ] Verify existing workflows still function
- [ ] Confirm no performance degradation
- [ ] Check backward compatibility with archived sessions

## Documentation Requirements

- [ ] Update `prime_issue_orchestration.md` with enforcement behavior
- [ ] Update `CLAUDE.md` with phase agent rules
- [ ] Create `docs/orchestration-enforcement-guide.md`
- [ ] Add troubleshooting section to orchestration docs
- [ ] Update CHANGELOG.md with enforcement features
- [ ] Document hook configuration in settings reference
- [ ] Add examples of compliant vs non-compliant workflows

## Definition of Done

- [ ] All acceptance criteria implemented and validated
- [ ] orchestrator-actions.xml logging operational in test scenario
- [ ] Phase-agent whitelist enforcement blocks unauthorized spawns
- [ ] compute-state.py includes action metrics in output
- [ ] Manual testing completed with test issue workflow
- [ ] Integration tests passing (no regressions in existing issues)
- [ ] Documentation updated (prime_issue_orchestration.md, CLAUDE.md, enforcement guide)
- [ ] Hook configuration committed to settings.local.json
- [ ] phase-agents.json config file created and documented
- [ ] Code review completed (if applicable)
- [ ] No regressions in existing orchestration workflows

---

## DEBATE MARKERS

### 🤔 DEBATE: Enforcement Mechanism
**Question**: Should we block unauthorized actions or just log them?

**Options**:
- A) **Block + Log**: Prevent unauthorized agent spawns, log all orchestrator actions
- B) **Log Only**: Allow everything but create visibility through logging
- C) **Progressive**: Start with logging, add blocking in Phase 2

**Decision**: **Option A - Block + Log**

**Rationale**:
- Blocking unauthorized agent spawns prevents workflow violations immediately
- Logging orchestrator actions provides visibility without breaking current workflows
- Orchestrator can still use Read/Grep (observation tools) but Write/Edit should go through agents
- Clear enforcement boundary: agent spawning must follow rules, direct edits are visible

### 🤔 DEBATE: Action Logging Scope
**Question**: Which orchestrator actions should be logged?

**Options**:
- A) **All Tools**: Read, Write, Edit, MultiEdit, Bash, Grep, Glob, Task
- B) **Mutating Only**: Write, Edit, MultiEdit, Bash (with side effects)
- C) **Strategic**: Task (agents), Write/Edit (direct changes), Bash (commands)

**Decision**: **Option C - Strategic Logging**

**Rationale**:
- Task tool = agent spawning decisions (enforcement point)
- Write/Edit/MultiEdit = direct orchestrator changes (visibility need)
- Bash = potential side effects (audit trail)
- Read/Grep/Glob = observation only, would create excessive noise
- Balances visibility with log bloat

### 🤔 DEBATE: Hook Configuration Location
**Question**: Where should PHASE_AGENTS whitelist be defined?

**Options**:
- A) **settings.local.json**: Alongside other hook configuration
- B) **Separate config file**: `~/.claude/config/phase-agents.json`
- C) **Embedded in compute-state.py**: Single source with state logic

**Decision**: **Option B - Separate Config File**

**Rationale**:
- Clean separation of concerns
- Easy to update without touching hooks or state computation
- Can be version controlled separately
- Allows future expansion (agent capabilities, permissions, etc.)
- JSON format is easy to parse in both Python and Bash

---

## Implementation Notes

### Implementation Progress (2025-10-01)

**Phase 1-2-4: Complete** ✅
- orchestrator-actions.xml schema implemented and working
- pre-task-spawn.sh hook blocks unauthorized agent spawns correctly
- log-orchestrator-action.sh hook captures all orchestrator actions
- phase-agents.json configuration created with 6 phases
- Comprehensive documentation in docs/orchestration-enforcement-guide.md
- CLAUDE.md updated with enforcement rules
- Hook configuration in settings.local.json operational

**Phase 3: Partial** ⚠️
- compute-state.py DOES NOT parse orchestrator-actions.xml yet
- Missing functions:
  - `parse_orchestrator_actions()` - Parse action log and compute metrics
  - `load_phase_compliance()` - Load phase-agents.json and validate current phase
- Dashboard integration ready but receiving empty data

**Commits**:
- 05ef884: Documentation updates (T010-T012)
- 88c2331: Placeholder for action metrics (incomplete implementation)
- fdf4d89: Hook configuration (T005, T006)
- 0719300: orchestrator-actions.xml initialization (T002)

### Validation Findings (spec-sync-validator, 2025-10-01)

**Coverage**: 80% (4/5 acceptance criteria met)

**✅ Working**:
1. Phase-agent whitelist enforcement (pre-task-spawn.sh)
2. Orchestrator action logging (log-orchestrator-action.sh)
3. Unauthorized spawn blocking with clear error messages
4. Documentation comprehensive

**❌ Missing**:
5. compute-state.py integration incomplete - no orchestrator_actions or phase_compliance fields in output

**Critical Gap**: Dashboard expects these fields but gets empty {} because compute-state.py only parses session-log.xml, not orchestrator-actions.xml.

### Implementation Decisions

**DEBATE Resolution: Strategic Logging (Option C)**
- Implemented: Task, Write, Edit, MultiEdit, Bash logging only
- Rationale: Read/Grep/Glob excluded to prevent log bloat
- Result: Works well, action log stays manageable

**DEBATE Resolution: Block + Log (Option A)**
- Implemented: pre-task-spawn.sh blocks unauthorized spawns
- Implemented: log-orchestrator-action.sh logs all actions
- Result: Clear enforcement boundary, visibility without breaking workflows

**DEBATE Resolution: Separate Config File (Option B)**
- Implemented: ~/.claude/config/phase-agents.json
- Result: Clean separation, easy updates, version controllable

### Remaining Work

**T007**: Extend compute-state.py (HIGH PRIORITY)
- Add `parse_orchestrator_actions()` function
- Add `load_phase_compliance()` function
- Integrate into main state computation at line 135
- Test with existing orchestrator-actions.xml

**T008**: Manual validation testing
- Execute test scenarios from enforcement guide
- Verify dashboard displays metrics correctly
- Document results

**T009**: Update CHANGELOG.md
- ~~Add enforcement system features~~ (N/A - no CHANGELOG.md in project)
- ~~Reference issue #36~~
- **Note**: Project does not maintain a CHANGELOG.md file. PR description will serve as release notes.

## Divergences from Spec

### No Major Divergences

The implementation follows the spec closely with one incomplete component:

**Incomplete vs Divergent**: Phase 3 (State Computation Integration) is partially implemented. The dashboard code and hook infrastructure are in place, but the core parsing functions in compute-state.py were not completed in the initial implementation commits.

This is not a divergence from the spec (the spec correctly describes what needs to happen), but rather incomplete execution that needs to be finished.

All architectural decisions (DEBATE resolutions) were implemented as specified:
- Strategic logging (Task, Write, Edit, MultiEdit, Bash) ✅
- Block + Log enforcement ✅
- Separate config file (phase-agents.json) ✅

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->