# Implementation Specification: Rewrite /spec command for Claude Code compatibility

**Issue**: #67
**Created**: 2025-10-10
**Status**: Draft
**Last Sync**: 2025-10-10T17:36:21Z

## Overview

The current /spec command uses direct bash script execution which is not fully compatible with Claude Code's agent-based architecture and phase enforcement system.

## Acceptance Criteria

- [ ] /spec command spawns spec-agent instead of running bash script
- [ ] Spec creation workflow still works (template copying, GitHub data fetching)
- [ ] Spec review workflow still works (status checking, DEBATE marker counting)
- [ ] Spec finalization still works
- [ ] Phase enforcement respected (spec-agent in discussion phase whitelist)
- [ ] User experience remains the same or improves

## Implementation Scope

### In Scope
- [ ] Rewrite commands/spec.md to spawn spec-agent via Task tool
- [ ] Create comprehensive prompt for spec-agent covering all workflows
- [ ] Maintain backward compatibility with existing spec files
- [ ] Preserve all existing functionality (create, review, finalize)

### Out of Scope
- Changing the spec template structure or format
- Modifying the session-log.xml schema
- Altering the phase-agents.json configuration (already has spec-agent)

## Technical Requirements

### Command File Changes

**Simple Command Structure**:
```markdown
---
title: /spec
description: Create new or review existing implementation specification
author: Claude
version: 2.0
category: orchestration
dependencies: spec-agent
context_required: worktree
---

# Spec Command

Spawn spec-agent to handle spec operations. The agent will execute the existing
deterministic bash scripts to maintain predictable behavior.

## Implementation
Check for worktree context, then spawn agent:

if not exists .context/session-log.xml:
    error "Not in an issue worktree. Run /issue-load {number} first."

Task(
    subagent_type="spec-agent",
    description="Handle spec operations",
    prompt="Execute ~/.claude/scripts/spec.sh to create or review spec.
            If user wants to finalize, execute ~/.claude/scripts/finalize-spec.sh"
)
```

The agent provides:
- **Confinement**: Operations restricted to spec-agent
- **Phase enforcement**: Respects discussion phase whitelist
- **Claude Code compatibility**: Works with Task tool

The scripts provide:
- **Determinism**: Predictable template substitution
- **Reliability**: Well-tested bash operations
- **Consistency**: Same behavior as before

### Spec-Agent Prompt Requirements

**Simple Agent Prompt**:
```
You are the spec-agent operating in discussion phase. Your role is to execute
the deterministic spec scripts to maintain consistent behavior.

1. First, execute: ~/.claude/scripts/spec.sh
   - This will either create a new spec or review an existing one
   - Display all output to the user

2. If the user requests finalization after review, execute:
   ~/.claude/scripts/finalize-spec.sh

3. Use Bash tool to run these scripts, not manual operations

4. Do not attempt to replicate script logic - just execute them

The scripts handle:
- Template fetching and substitution (deterministic)
- GitHub data integration
- Session-log.xml updates
- DEBATE marker checking
- Status reporting

Your role is confinement and phase enforcement, not reimplementation.
```

### Dependencies

### Internal Dependencies
- [ ] Existing spec-agent in Task tool subagent types
- [ ] Existing spec.sh script at ~/.claude/scripts/spec.sh
- [ ] Existing finalize-spec.sh script at ~/.claude/scripts/finalize-spec.sh
- [ ] Template file at ~/.claude/templates/issue-spec.md
- [ ] Session-log.xml schema in worktrees
- [ ] Phase-agents.json whitelist (spec-agent already allowed in discussion phase)

### External Dependencies
- [ ] GitHub CLI (`gh`) for fetching issue data (used by spec.sh)
- [ ] Python 3 for XML parsing (used by spec.sh)
- [ ] Standard Unix tools (grep, wc, sed) for spec operations (used by spec.sh)

## Implementation Plan

### Phase 1: Specification Enhancement
1. Complete spec with all clarifications
2. Finalize and transition to Execute phase

### Phase 2: Simple Implementation
1. Rewrite commands/spec.md to spawn spec-agent
2. Agent prompt simply executes existing scripts
3. Add basic pre-validation (worktree check)
4. Test with existing worktrees

### Phase 3: Testing & Validation
1. Test spec creation in test worktree
2. Test spec review with existing spec
3. Test spec finalization
4. Verify phase enforcement
5. Validate backward compatibility

## Validation Criteria

### Functional Testing
- [ ] /spec executes spec.sh script successfully
- [ ] Spec creation works (script output displayed to user)
- [ ] Spec review works (script output displayed to user)
- [ ] Spec finalization works (finalize-spec.sh executes successfully)
- [ ] Error handling: not in worktree shows clear error

### Integration Testing
- [ ] Full workflow: /issue-load → /spec → finalize works end-to-end
- [ ] Phase enforcement: spec-agent allowed in discussion phase
- [ ] Backward compatibility: existing specs continue to work
- [ ] Scripts execute with same behavior as before

### Success Metrics
- [ ] User experience identical or better
- [ ] No regressions in existing functionality
- [ ] Phase enforcement working correctly

## Risk Assessment

### Low Risk
- **Script Execution**: Agent might fail to execute scripts properly
  - *Mitigation*: Simple agent prompt with clear instructions; use Bash tool directly; test with both create and review scenarios

- **Backward Compatibility**: Existing workflows might break
  - *Mitigation*: Scripts remain unchanged; only wrapper changes; test with existing worktrees

- **Phase Enforcement**: Verification needed
  - *Mitigation*: spec-agent already verified in discussion phase whitelist per ~/.claude/config/phase-agents.json

## Documentation Requirements

- [ ] Update commands/spec.md with Task tool invocation
- [ ] Keep script documentation in spec.sh (unchanged)
- [ ] No changes to other documentation needed

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] Spec creation, review, and finalization tested
- [ ] Phase enforcement verified
- [ ] No regressions in existing spec workflows

---

## Implementation Notes

**Simplified Approach**:
- Command file (~10 lines): Check worktree, spawn agent
- Agent prompt (~10 lines): Execute spec.sh, optionally finalize-spec.sh
- Scripts (unchanged): spec.sh and finalize-spec.sh provide deterministic behavior
- **Key insight**: Agent is for confinement and phase enforcement, not reimplementation

**Design Philosophy**:
- Scripts = determinism and reliability
- Agent wrapper = Claude Code compatibility and phase enforcement
- Keep it simple, leverage existing working code

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->
