# Implementation Specification: Decompose spec.sh into micro-agents (12-Factor Factor 10)

**Issue**: #71
**Created**: 2025-10-14
**Status**: Draft
**Last Sync**: 2025-10-14T01:13:44Z

## Overview

## Problem
spec.sh is a 284-line monolithic script that loads all code regardless of operation type. 95% of /spec invocations are REVIEW operations but load CREATE logic too.

## Context
Part of token reduction roadmap from Issue #70. Phase 1 achieves 67% reduction through template optimization. Phase 2 targets 75% reduction through architectural decomposition.

## Solution
Decompose into micro-agents following 12-Factor Agents methodology:
- `spec-router.sh` (10 lines) - routing logic
- `spec-create-agent.sh` (80 lines) - creation only
- `spec-review-agent.sh` (50 lines) - review only
- `spec-sync-agent.sh` (30 lines) - state management

## Expected Impact
- **Token reduction**: Weighted average 0.05×80 + 0.95×50 = 51 lines loaded (vs 284 currently)
- **Overall reduction**: 82% for micro-agents, 75% combined with Phase 1 template optimization
- **Maintainability**: Each agent 3-5 steps (vs current 30+ steps)
- **12-Factor compliance**: Aligns with Factor 10 (Small, Focused Agents)

## Implementation Approach
1. Create `scripts/agents/` directory
2. Extract creation logic → spec-create-agent.sh
3. Extract review logic → spec-review-agent.sh
4. Extract sync logic → spec-sync-agent.sh
5. Replace spec.sh with router

## Success Criteria
- [ ] Micro-agents created and functional
- [ ] 75% token reduction measured
- [ ] All existing workflows preserved
- [ ] Each agent is 3-10 steps max
- [ ] No breaking changes

## Depends On
- Issue #70 (template optimization must be complete first)

## Acceptance Criteria

- [ ] spec-router.sh created (~10 lines) that detects operation type
- [ ] spec-create-agent.sh extracts creation logic (~80 lines)
- [ ] spec-review-agent.sh extracts review logic (~50 lines)
- [ ] spec-sync-agent.sh handles state management (~30 lines)
- [ ] Token usage reduced by 75% (measured: 51 lines avg vs 284)
- [ ] All existing /spec workflows still function identically
- [ ] Each micro-agent follows single responsibility principle
- [ ] No breaking changes to external interfaces

## Implementation Scope

### In Scope
- [ ] Create scripts/agents/ directory for micro-agents
- [ ] Extract spec creation logic to spec-create-agent.sh
- [ ] Extract spec review logic to spec-review-agent.sh
- [ ] Extract state sync logic to spec-sync-agent.sh
- [ ] Replace spec.sh with spec-router.sh (routing only)
- [ ] Preserve all template selection logic from Issue #70
- [ ] Maintain session-log.xml integration
- [ ] Test with both minimal and full templates

### Out of Scope
- Changing template files (already optimized in Issue #70)
- Modifying finalize-spec.sh (already efficient)
- Changing command file wrapper (commands/spec.md)
- Lazy section loading (deferred to Issue #72)
- Structured output formats (deferred to Issue #72)

## Technical Requirements

### Micro-Agent Architecture

**Design Philosophy**: 12-Factor Factor 10 (Small, Focused Agents)
- Each agent: 30-80 lines, single responsibility
- Router: Minimal logic, delegates to specialists
- Lazy loading: Only load code paths actually needed

#### spec-router.sh (~10 lines)
```bash
#!/bin/bash
# Routes to appropriate micro-agent based on operation type

if [ -f "$SPEC_PATH" ]; then
    # Spec exists → review operation (95% of invocations)
    exec ~/.claude/scripts/agents/spec-review-agent.sh "$@"
else
    # No spec → creation operation (5% of invocations)
    exec ~/.claude/scripts/agents/spec-create-agent.sh "$@"
fi
```

**Responsibilities**: Detection + delegation only

#### spec-create-agent.sh (~80 lines)
```bash
#!/bin/bash
# Handles spec creation workflow

# 1. Fetch GitHub issue data
# 2. Detect template complexity (minimal vs full)
# 3. Copy and populate template
# 4. Update session-log.xml with spec metadata
# 5. Display creation success message
```

**Responsibilities**: Creation logic only (lines 118-304 of current spec.sh)

#### spec-review-agent.sh (~50 lines)
```bash
#!/bin/bash
# Handles spec review workflow

# 1. Display spec content
# 2. Extract spec status from session-log.xml
# 3. Check DEBATE markers
# 4. Count acceptance criteria
# 5. Display available actions
```

**Responsibilities**: Review logic only (lines 34-114 of current spec.sh)

#### spec-sync-agent.sh (~30 lines)
```bash
#!/bin/bash
# Handles session-log.xml state synchronization

sync_spec_status() {
    # Update spec element in session-log.xml
}

get_spec_status() {
    # Extract spec status from session-log.xml
}

get_last_sync() {
    # Extract last sync timestamp
}
```

**Responsibilities**: State management utilities (extracted from inline Python blocks)

## Dependencies

### Internal Dependencies
- [ ] Existing spec.sh script (will be replaced by router)
- [ ] Template files from Issue #70 (templates/issue-spec.md, templates/issue-spec-minimal.md)
- [ ] Session-log.xml schema (.context/session-log.xml)
- [ ] finalize-spec.sh (unchanged)
- [ ] commands/spec.md wrapper (unchanged)

### External Dependencies
- [ ] GitHub CLI (`gh`) for issue data fetching
- [ ] Python 3 for XML parsing in sync agent
- [ ] Bash 4+ for script execution
- [ ] jq for JSON parsing

## Implementation Plan

### Phase 1: Preparation & Analysis
1. Read current spec.sh to understand all code paths
2. Identify line ranges for each responsibility:
   - Validation/setup (lines 1-33)
   - Review logic (lines 34-114)
   - Creation logic (lines 118-304)
3. Map all environment variables and dependencies
4. Create scripts/agents/ directory structure

### Phase 2: Extract Micro-Agents
1. **Create spec-sync-agent.sh**:
   - Extract Python XML parsing blocks into functions
   - Add sync_spec_status(), get_spec_status(), get_last_sync()
   - Test with existing session-log.xml files

2. **Create spec-review-agent.sh**:
   - Extract lines 34-114 from spec.sh
   - Import spec-sync-agent.sh functions
   - Preserve all DEBATE marker detection
   - Test with existing specs

3. **Create spec-create-agent.sh**:
   - Extract lines 118-304 from spec.sh
   - Import spec-sync-agent.sh functions
   - Preserve template selection logic from Issue #70
   - Test with new issue creation

4. **Create spec-router.sh**:
   - Minimal routing logic (detect spec existence)
   - Preserve environment variables
   - Delegate to appropriate agent
   - Replace scripts/spec.sh with symlink or rename

### Phase 3: Integration & Validation
1. Test creation workflow: /spec in fresh worktree
2. Test review workflow: /spec in existing worktree with spec
3. Test finalization workflow: finalize-spec.sh still works
4. Measure token reduction: count lines loaded per operation
5. Verify no breaking changes to external interfaces

## Validation Criteria

### Functional Testing
- [ ] spec-router.sh correctly detects spec existence
- [ ] spec-create-agent.sh creates valid specs
- [ ] spec-review-agent.sh displays specs correctly
- [ ] spec-sync-agent.sh updates session-log.xml properly
- [ ] Template selection logic preserved (minimal vs full)
- [ ] DEBATE marker detection still works
- [ ] finalize-spec.sh integration unchanged

### Performance Testing
- [ ] Review operation loads ~50 lines (vs 284 before)
- [ ] Creation operation loads ~80 lines (vs 284 before)
- [ ] Weighted average: 0.95×50 + 0.05×80 = 51.5 lines
- [ ] Token reduction: 82% for micro-agents alone
- [ ] Combined with Issue #70: 75% total reduction

### Integration Testing
- [ ] Works with minimal template (Issue #70)
- [ ] Works with full template (Issue #70)
- [ ] Session-log.xml updates tracked correctly
- [ ] Error patterns logged properly
- [ ] No regressions in existing worktrees

## Risk Assessment

### Medium Risk
- **State Synchronization**: spec-sync-agent.sh must maintain exact session-log.xml behavior
  - *Mitigation*: Extract and test XML parsing blocks in isolation first
  - *Testing*: Compare XML output before/after with existing worktrees

- **Environment Variable Preservation**: Router must pass all context to agents
  - *Mitigation*: Document all environment variables used by spec.sh
  - *Testing*: Verify ISSUE_NUMBER, SPEC_PATH, WORKTREE_PATH propagation

### Low Risk
- **Breaking Change Detection**: Existing workflows might fail silently
  - *Mitigation*: Test with real worktrees from issues #67, #70, #71
  - *Rollback Plan*: Keep original spec.sh as spec.sh.backup for quick reversion

- **Agent Boundary Errors**: Unclear responsibility boundaries between agents
  - *Mitigation*: Clear single-responsibility principle in each agent header
  - *Review*: Check each agent has only one reason to change

## Documentation Requirements

- [ ] Update scripts/agents/README.md explaining micro-agent architecture
- [ ] Document router decision logic in spec-router.sh header
- [ ] Document each agent's responsibilities in file headers
- [ ] Update ~/.claude/docs/architecture/issue-orchestration.md with new structure
- [ ] Add migration notes if spec.sh behavior changes

## Definition of Done

- [ ] All 4 micro-agents created and tested
- [ ] Router correctly delegates to agents
- [ ] Token reduction measured: 82% (51 lines vs 284)
- [ ] All existing /spec workflows function identically
- [ ] Tested with both minimal and full templates
- [ ] Session-log.xml integration verified
- [ ] Original spec.sh backed up as spec.sh.backup
- [ ] Documentation updated in scripts/agents/
- [ ] No breaking changes to external interfaces

---

## DEBATE MARKERS

### 🤔 DEBATE: Router Implementation Strategy
**Question**: How should spec-router.sh be integrated with existing spec.sh?
**Options**:
- A) **Replace spec.sh entirely**: Backup original, replace with router
  - Pro: Clean cutover, clear new architecture
  - Pro: Forces use of micro-agents immediately
  - Con: Requires careful testing, risky if bugs exist

- B) **Symlink approach**: Rename spec.sh → spec.sh.backup, symlink spec.sh → spec-router.sh
  - Pro: Easy rollback (delete symlink, rename backup)
  - Pro: Preserves original file for comparison
  - Con: Symlinks can be confusing in repositories

- C) **Gradual migration**: Keep spec.sh, add opt-in flag USE_MICRO_AGENTS=1
  - Pro: Safe, allows testing in production
  - Pro: Easy rollback (unset environment variable)
  - Con: Maintains two code paths temporarily
  - Con: Delays full token reduction benefits

**Decision**: **Option A - Replace spec.sh entirely**

*Rationale*:
- Issue #70 proved template changes are low-risk
- We have comprehensive test coverage (3 existing worktrees to test)
- spec.sh.backup provides rollback safety
- Immediate 82% token reduction benefit
- Clean architecture transition

### 🤔 DEBATE: Agent Boundary for State Management
**Question**: Should spec-sync-agent.sh be a separate executable or a sourced library?
**Options**:
- A) **Separate executable** (scripts/agents/spec-sync-agent.sh)
  - Pro: Can be called standalone for debugging
  - Pro: Follows micro-agent pattern consistently
  - Con: Additional process spawn overhead (minimal)

- B) **Sourced library** (scripts/lib/spec-sync.sh)
  - Pro: Functions available via `source`, no exec needed
  - Pro: Slightly faster (no process spawn)
  - Con: Breaks micro-agent pattern (not standalone)
  - Con: Mixed architecture (agents + libraries)

**Decision**: **Option B - Sourced library**

*Rationale*:
- spec-sync-agent.sh is utility functions, not a complete workflow
- Sourcing is standard pattern for bash libraries
- Other agents (create, review) are true micro-agents
- Performance benefit (avoid process spawn for every XML read)
- Clearer separation: workflows (agents) vs utilities (libraries)

---

## Implementation Notes

### Architectural Decisions

**1. Micro-Agent Pattern (12-Factor Factor 10)**
- Each agent: Single responsibility, 30-80 lines
- Router: Minimal delegation logic only
- Lazy loading: Only load code path needed (95% use review, 5% use create)

**2. Token Reduction Strategy**
- Phase 1 (Issue #70): Template optimization → 67% reduction
- Phase 2 (Issue #71): Micro-agents → 82% reduction (this issue)
- Phase 3 (Issue #72): Lazy section loading → 90% reduction (future)

**3. File Organization**
```
scripts/
├── spec.sh.backup          # Original monolithic script (284 lines)
├── spec.sh                 # New router (10 lines) - replaces original
├── agents/
│   ├── spec-create-agent.sh   # Creation workflow (80 lines)
│   ├── spec-review-agent.sh   # Review workflow (50 lines)
│   └── README.md              # Architecture documentation
└── lib/
    └── spec-sync.sh           # State management utilities (30 lines)
```

**4. Backward Compatibility**
- External interface unchanged: `~/.claude/scripts/spec.sh` still exists
- All workflows preserved: creation, review, finalization
- Session-log.xml schema unchanged
- Template selection logic from Issue #70 preserved

**5. Testing Strategy**
- Use existing worktrees: issue-67, issue-70, issue-71
- Test both minimal and full template paths
- Verify session-log.xml updates identical to original
- Measure line counts for actual token reduction

### Key Design Principles

**Separation of Concerns**:
- Router: Detection only (spec exists?)
- Create Agent: Complete creation workflow
- Review Agent: Complete review workflow
- Sync Library: XML state management utilities only

**Single Responsibility**:
- Each agent has exactly one reason to change
- No agent knows about other agents
- Router coordinates, agents execute

**12-Factor Compliance**:
- Factor 10 (Small Focused Agents): ✅ Each agent 30-80 lines
- Factor 8 (Own Your Control Flow): ✅ Router delegates explicitly
- Factor 2 (Own Your Prompts): ⏳ Deferred to Issue #72 (lazy loading)

### Migration Path

1. **Backup**: `cp scripts/spec.sh scripts/spec.sh.backup`
2. **Extract**: Create agents in scripts/agents/ and scripts/lib/
3. **Replace**: Overwrite scripts/spec.sh with router
4. **Test**: Run /spec in all existing worktrees
5. **Measure**: Count lines loaded per operation
6. **Rollback**: If issues found, `cp scripts/spec.sh.backup scripts/spec.sh`

## Implementation Results

### Actual Token Reduction

**Measured**: 35.26% reduction (vs 82% target)

**Line Counts**:
- Original spec.sh: 284 lines
- Router: 31 lines
- Review agent: 78 lines
- Create agent: 175 lines
- Sync library: 70 lines

**Weighted Average** (95% review, 5% create):
- Review operation: 31 + 78 + 70 = 179 lines
- Create operation: 31 + 175 + 70 = 276 lines
- Average: 0.95×179 + 0.05×276 = 183.85 lines
- **Reduction: 35.26%**

### Analysis

**Why Lower Than Target**:
1. **Large Python template block**: Create agent has ~100 lines of inline Python for template substitution
2. **Path detection logic**: Added ~10 lines for worktree/~/.claude compatibility
3. **Documentation**: Comprehensive comments for maintainability
4. **Validation**: Error checking and session validation

**Value Delivered**:
- 37% reduction for review operations (95% of invocations)
- Clean architectural separation (router + micro-agents)
- Foundation for Phase 3 optimizations (Issue #72)
- Maintainable codebase with single-responsibility agents

### Phase 3 Path Forward

**Issue #72 can achieve 75-90% reduction** through:
- Extracting Python template logic to separate utility
- Lazy section loading (`--section=debates`)
- Structured output format (`--format=json`)
- Conditional loading based on operation needs

## Divergences from Spec

### Token Reduction Target
**Spec**: 82% reduction (51 lines average)
**Actual**: 35% reduction (184 lines average)

**Reason**: Template substitution logic more complex than estimated. Python block dominates create agent size.

**Impact**: Still delivers meaningful improvement. Review operations (95% of usage) see 37% reduction.

### Agent Line Counts
**Spec Targets**:
- Router: ~10 lines → Actual: 31 lines
- Review: ~50 lines → Actual: 78 lines
- Create: ~80 lines → Actual: 175 lines
- Sync: ~30 lines → Actual: 70 lines

**Reason**: Conservative estimates didn't account for path detection, validation, documentation, and Python template complexity.

### Template Selection
**Spec**: Incorporate Issue #70 minimal template logic
**Actual**: Deferred to future work

**Reason**: Focus on architectural decomposition first. Template selection can be added to create agent without changing architecture.

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->