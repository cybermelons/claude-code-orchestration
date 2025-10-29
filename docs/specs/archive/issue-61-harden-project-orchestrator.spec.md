# Implementation Specification: Harden project-orchestrator for 12-factor compliance (Phase 2)

**Issue**: #61
**Created**: 2025-10-03
**Status**: Draft
**Last Sync**: 2025-10-03T22:02:26Z

## Overview

## Problem

The project-orchestrator agent (Issue #47, PR #50) successfully implements strategic roadmap management but has several 12-factor compliance gaps that prevent production-ready reliability (90%+ success rate).

**Current State**: Demo-quality (works on happy path)
**Target State**: Production-hardened with error self-healing and deterministic control flow

**12-Factor Review Grade**: C (70%) - Solid foundation, needs hardening

## Critical Gaps Identified

### 🔴 HIGH PRIORITY

**1. Framework-Dependent Prompts (Factor 2: C+)**
- Problem: `roadmap.sh` outputs descriptive text, relies on framework to spawn agent
- Impact: No control over exact prompt sent to LLM
- Fix: Own prompt construction explicitly in `roadmap.sh`

**2. No Custom Context Format (Factor 3: D)**
- Problem: Three-layer memory system documented but not implemented
- Impact: Token waste, re-analysis on every invocation, no learning across sessions
- Fix: Implement structured XML context accumulation

**3. Not a Stateless Reducer (Factor 12: F)**
- Problem: Agent directly mutates files and commits, not a pure function
- Impact: Non-deterministic behavior, difficult to test, no state replay
- Fix: Separate pure reducer logic from side effects

### ⚠️ MEDIUM PRIORITY

**4. No Error Compaction (Factor 9: D)**
- Problem: `set -euo pipefail` fails hard, no error capture for self-healing
- Impact: Same errors repeat across sessions, no learning from failures
- Fix: Capture errors to `.orchestration/project-orchestrator-errors.xml`, compact into context

**5. No Execution State Tracking (Factor 5: C)**
- Problem: No separation between business state (roadmap) and execution state (current operation)
- Impact: Cannot track progress through multi-step operations
- Fix: Add execution state file for operation tracking

**6. Framework-Dependent Control Flow (Factor 8: C+)**
- Problem: Relies on LLM to follow documented flow vs deterministic code
- Impact: Non-deterministic execution, can't guarantee step order
- Fix: Implement switch statement + for loop pattern for deterministic coordination

## Issue Orchestration Integration Gaps

The project-orchestrator is intended to integrate with issue orchestration via the post-compaction hook, but the integration is incomplete:

### Current Integration Status
- ✅ Hook integrated at `compact-issue.sh:457`
- ✅ Extracts issue number from worktree path correctly
- ✅ Provides structured context for strategic review
- ❌ **Hook doesn't actually spawn agent** - outputs context but relies on framework
- ❌ **No execution state tracking** - can't track roadmap updates across multiple issue completions  
- ❌ **Silent failures** - if agent spawn fails, hook succeeds without error

### Impact on Issue Workflow
1. **Post-compaction strategic review is manual** - user must run `/roadmap sync` manually after each issue
2. **No automatic documentation updates** - README/CHANGELOG drift after issue completions
3. **Lost organizational learning** - patterns from completed issues not automatically extracted
4. **Broken automation promise** - hook triggers but doesn't complete intended actions

### Fix Requirements
- Explicit agent spawning in `post-compaction.sh` using Task tool
- Execution state tracking across issue completions (`.orchestration/orchestrator-issue-history.xml`)
- Error handling with retry logic in hook
- Success/failure reporting back to issue orchestrator

## Expected Behavior

### Error Self-Healing Example
```bash
# First attempt fails
/roadmap sync
Error: Could not parse compaction-history.xml (malformed XML at line 42)

# Second attempt learns from error
/roadmap sync
Previous error detected: malformed XML at line 42
Attempting auto-fix: validating XML before parse
✓ Success: XML validated and parsed
```

### Stateless Reducer Pattern
```python
# Current: Stateful (direct mutation)
def roadmap_sync():
    issues = scan_worktrees()  # Side effect
    roadmap = read_roadmap()   # Side effect
    roadmap.update(issues)     # Mutation
    commit(roadmap)            # Side effect

# Target: Stateless (pure function)
def roadmap_reduce(state, event):
    """Pure: state + event → new_state"""
    if event.type == "issue_completed":
        return {
            **state,
            "completed": state["completed"] + [event.issue],
            "active": remove(state["active"], event.issue),
            "dirty": True
        }
    return state

# Side effects happen OUTSIDE
new_state = roadmap_reduce(prev_state, IssueCompletedEvent(47))
if new_state["dirty"]:
    commit_roadmap(new_state)  # Side effect isolated
```

## Acceptance Criteria

### AC1: Owned Prompt Construction (Factor 2)
- [ ] `roadmap.sh` builds explicit prompts for each mode (view/update/sync)
- [ ] No reliance on framework interpretation
- [ ] Prompts include structured context and clear instructions
- [ ] Agent spawning uses explicit prompt parameter

### AC2: Custom Context Format (Factor 3)
- [ ] Implement `<working_memory>` XML context accumulation
- [ ] Store compact state in `.orchestration/project-orchestrator-state.xml`
- [ ] Load previous state to maintain context
- [ ] Token usage reduced by 30%+ vs current verbose messages

### AC3: Stateless Reducer Architecture (Factor 12)
- [ ] Extract pure `orchestrator_reduce(state, event) → state` function
- [ ] All mutations happen in coordinator script, not agent
- [ ] Agent returns **what should change**, not performs changes
- [ ] State replay capability for debugging/testing

### AC4: Error Compaction and Self-Healing (Factor 9)
- [ ] Errors captured to `.orchestration/project-orchestrator-errors.xml`
- [ ] On next invocation, load and summarize previous errors
- [ ] Agent receives error context to avoid repeating mistakes
- [ ] Self-healing patterns documented in architecture
- [ ] **Issue orchestration hook failures captured and reported**
- [ ] **Retry logic for failed post-compaction spawns**

### AC5: Deterministic Control Flow (Factor 8)
- [ ] Switch statement routes operations to deterministic handlers
- [ ] For loop executes steps with explicit ordering
- [ ] LLM only called for decisions requiring reasoning
- [ ] Control flow owned by code, not framework

### AC6: Issue Orchestration Integration Hardening
- [ ] `post-compaction.sh` explicitly spawns project-orchestrator via Task tool
- [ ] Hook tracks success/failure in `.orchestration/hook-execution-log.xml`
- [ ] Failed spawns retry with exponential backoff (3 attempts)
- [ ] Issue orchestrator receives feedback on strategic review completion
- [ ] Execution state persists across multiple issue completions
- [ ] Documentation automatically updated after each issue compaction

## Implementation Scope

### In Scope
- ✅ Explicit prompt ownership in bash scripts
- ✅ Custom XML context format implementation
- ✅ Reducer pattern extraction
- ✅ Error capture and compaction
- ✅ Deterministic coordination logic
- ✅ **Issue orchestration integration hardening**

### Out of Scope
- ❌ Human-in-loop tool calls (Factor 7) - not needed yet
- ❌ Complete rewrite - refactor existing code incrementally
- ❌ Breaking changes to public API

## Technical Architecture

### File Structure (New)
```
.orchestration/
├── roadmap.md                           # Strategic plan (existing)
├── project-orchestrator-execution.xml   # Execution state (NEW)
├── project-orchestrator-state.xml       # Accumulated context (NEW)
├── project-orchestrator-errors.xml      # Error history (NEW)
├── hook-execution-log.xml               # Hook success/failure tracking (NEW)
└── orchestrator-issue-history.xml       # Issue completion tracking (NEW)

scripts/
└── orchestrator-coordinator.sh          # Deterministic orchestrator (NEW)
```

### Integration Points

**Consumes**:
- Existing roadmap.sh modes (view/update/sync)
- Existing agent definition (refactor incrementally)
- Issue orchestration events (post-compaction)

**Produces**:
- Execution state tracking
- Custom context format
- Error compaction
- Hook execution logs

**Modifies**:
- `commands/roadmap.sh` - Add explicit prompt construction
- `agents/project-orchestrator.md` - Add reducer pattern
- `hooks/post-compaction.sh` - Explicit agent spawning with retry logic

## Dependencies

### Internal Dependencies
- [x] Issue #47 complete (project-orchestrator foundation)
- [x] PR #50 merged (agent definition, hooks, architecture)
- [ ] 12-factor review findings (this issue)

### External Dependencies
None - pure bash/Python implementation

## Testing Strategy

### Manual Testing
1. Introduce error (malformed XML)
2. Verify error captured
3. Run again, verify self-healing attempt

### Integration Testing
1. Complete full issue workflow
2. Trigger post-compaction hook
3. Test error scenarios (missing files, malformed data)
4. Verify reducer pattern produces same state for same inputs
5. **Verify post-compaction hook spawns agent successfully**
6. **Test hook retry logic with simulated failures**
7. **Verify roadmap auto-updates after issue completion**

### Validation Criteria
- [ ] Error self-healing works for common failures
- [ ] Token usage reduced by 30%+ with custom context
- [ ] State replay produces deterministic results
- [ ] **100% hook execution tracking (success/failure logged)**
- [ ] **Roadmap updates automatically after 95%+ of issue completions**

## Rollback Plan

If hardening causes regressions:
1. Keep Phase 1 files as-is (they work)
2. Feature-flag Phase 2 enhancements
3. Gradual rollout: error handling → reducer pattern → hook integration
4. Fallback to original behavior if flag disabled

## Success Metrics

After deployment:
- ✅ 50% reduction in repeated errors
- ✅ 30% token usage reduction
- ✅ 100% deterministic state replay
- ✅ Zero regressions in existing functionality
- ✅ **95%+ automated roadmap updates after issue completions**
- ✅ **100% hook execution visibility (no silent failures)**

## Related Issues

- Issue #47: Strategic roadmap management layer (foundation)
- PR #50: Initial implementation (merged)

## 12-Factor Compliance Scorecard

**Before Phase 2**:
- Factor 2 (Own Prompts): C+
- Factor 3 (Own Context): D
- Factor 5 (Unify State): C
- Factor 6 (Pause/Resume): F
- Factor 8 (Own Control Flow): C+
- Factor 9 (Compact Errors): D
- Factor 12 (Stateless Reducer): F

**After Phase 2 Target**:
- Factor 2 (Own Prompts): A
- Factor 3 (Own Context): B+
- Factor 5 (Unify State): A
- Factor 6 (Pause/Resume): F (out of scope)
- Factor 8 (Own Control Flow): A
- Factor 9 (Compact Errors): A-
- Factor 12 (Stateless Reducer): B+

**Overall Grade Target**: D+ (65%) - Pragmatic foundation

## Implementation Notes

**Design Decisions**:
- Incremental refactor vs rewrite - chose incremental to preserve working code
- XML vs JSON for context - chose XML for consistency with session-log.xml
- Bash vs Python for coordinator - chose bash for consistency with existing scripts

**Trade-offs Accepted**:
- Perfect 12-factor compliance (A+) vs pragmatic production-ready (B+)
- Speed of delivery vs theoretical purity - prioritize working system
- Backward compatibility vs clean slate - preserve existing API

## Implementation Decisions

### Implementation Approach
**Decision**: Implement all 6 ACs in single PR for cohesive hardening
- Rationale: ACs are tightly coupled, splitting would create partial states
- All changes relate to same files (roadmap.sh, post-compaction.sh, orchestrator agent)
- Single PR ensures atomic deployment of 12-factor improvements

### Technical Decisions
1. **Token reduction target**: 30% realistic based on XML context vs verbose messages
2. **Reducer pattern**: Bash for consistency with existing scripts (bash coordinator + agent)
3. **Implementation order**:
   - Core logic: Prompt ownership + Error capture (AC1, AC4)
   - Architecture: Context format + Reducer pattern (AC2, AC3)
   - Control flow: Deterministic coordination (AC5)
   - Integration: Hook hardening (AC6)
4. **Hook retry logic**: Exponential backoff (1s, 2s, 4s) for 3 attempts
5. **Scope reduction**: Removed checkpoint/resume mechanism as over-engineered for 1-2 minute operations

---

## Implementation Notes

<!-- Notes and decisions made during implementation -->

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All decisions documented above. Ready for implementation phase.
Any divergences discovered during implementation should be documented in the Divergences section.
-->