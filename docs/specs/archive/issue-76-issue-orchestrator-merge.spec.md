# Implementation Specification: Issue orchestrator merge conflicts cause silent PR reversions

**Issue**: #76
**Created**: 2025-10-18
**Status**: Draft
**Last Sync**: 2025-10-18T01:43:26Z

## Overview

**Problem**: When issue-orchestrator creates PRs that conflict with main, improper conflict resolution can silently revert previously merged PRs without detection.

**Real-World Incident**: 
In life-hud repo, PR #213 (issue-211) merged with conflicts. The orchestrator used git checkout --ours which kept the old branch version, silently reverting:
- PR #210 (condensed chat spacing) - 30-40% UI improvement lost
- PR #213 itself (pill badges) - feature never actually applied

**Root Cause**:
1. Issue-211 branch created before PRs #210 and #213 merged to main
2. When PR #213 created, it had stale base
3. Merge conflicts resolved with --ours blindly
4. No validation that PR changes were actually present post-merge
5. Both merged PRs silently reverted

**Impact**: High - user-visible regressions can slip through without detection

**Suggested Improvements**:
1. Pre-merge validation: Check if branch is behind main before creating PR
2. Conflict resolution safeguards: Never use --ours/--theirs without inspection
3. Post-merge verification: Verify PR diff is still present after merge
4. Orchestrator enhancements: Add --rebase-on-main step before PR creation

**Files to Enhance**:
- ~/.claude/agents/merge-agent.md - Add conflict detection
- ~/.claude/scripts/session-helpers.sh - Add validation functions
- ~/.claude/hooks/pre-pr-creation.sh - Add staleness check

**Priority**: Medium-High - affects workflow reliability and code quality

## Acceptance Criteria

### Detection & Prevention
- [ ] Branch staleness detected before PR creation (check if behind origin/main)
- [ ] Pre-PR hook blocks creation if branch is critically out of sync
- [ ] Merge conflicts predicted before merge attempt
- [ ] Clear warnings displayed when branch diverges from main

### Conflict Resolution
- [ ] Blind `git checkout --ours/--theirs` patterns eliminated
- [ ] Interactive conflict resolution guidance provided
- [ ] Safe sync-with-main script for updating branches
- [ ] Automatic rebase attempted with fallback to merge

### Verification & Recovery
- [ ] Post-merge validation confirms PR changes are present
- [ ] Discrepancy detection alerts if changes were lost
- [ ] Recovery commands generated if reversions detected
- [ ] Sync events logged to session-log.xml

### User Experience
- [ ] Clear error messages explain staleness issues
- [ ] Suggested commands provided for sync/resolution
- [ ] No silent failures or reversions possible
- [ ] Workflow remains smooth for non-conflict cases

## Implementation Scope

### In Scope
- [ ] Branch staleness detection library (`scripts/lib/git-sync-helpers.sh`)
- [ ] Enhanced pre-PR creation hook with staleness checks
- [ ] Interactive sync-with-main script for safe branch updates
- [ ] Updated merge-agent with conflict safeguards
- [ ] Post-merge validation script
- [ ] Session-log integration for sync events
- [ ] Integration tests for conflict scenarios

### Out of Scope
- Automatic conflict resolution (requires human judgment)
- GUI/web interface for conflict management
- Historical PR analysis and recovery
- Cross-repository conflict detection

## Technical Requirements

### New Bash Functions (git-sync-helpers.sh)
```bash
# Check if current branch is behind origin/main
check_branch_staleness() -> (status_code, commits_behind, commits_ahead)

# Predict merge conflicts before attempting merge
detect_merge_conflicts() -> (has_conflicts: bool, conflicting_files: array)

# Verify PR changes survive post-merge
verify_pr_changes(pr_number) -> (verified: bool, missing_changes: array)

# Safe interactive sync with main
safe_sync_with_main() -> (success: bool, method_used: "rebase"|"merge"|"manual")
```

### Session-Log Event Types
```xml
<!-- New event types for sync operations -->
<event>
  <type>SYNC_INITIATED</type>
  <timestamp>2025-10-18T...</timestamp>
  <details>
    <commits_behind>5</commits_behind>
    <commits_ahead>3</commits_ahead>
    <method>rebase</method>
  </details>
</event>

<event>
  <type>SYNC_COMPLETE</type>
  <timestamp>2025-10-18T...</timestamp>
  <details>
    <method>rebase</method>
    <success>true</success>
  </details>
</event>

<event>
  <type>CONFLICT_DETECTED</type>
  <timestamp>2025-10-18T...</timestamp>
  <details>
    <files>["file1.md", "file2.sh"]</files>
    <resolution_status>pending</resolution_status>
  </details>
</event>
```

### Exit Codes and Status
```bash
# Staleness check exit codes
0 - Branch up to date
1 - Branch behind main (can sync)
2 - Branch diverged (manual intervention needed)
3 - Cannot determine status

# Merge validation exit codes
0 - All PR changes present
1 - Some changes missing (potential reversion)
2 - Cannot validate (missing data)
```

## Dependencies

### Internal Dependencies
- [ ] Existing merge-agent.md workflow
- [ ] Session-log.xml structure and parsing
- [ ] Pre-pr-creation.sh hook mechanism
- [ ] Session-helpers.sh utility functions
- [ ] Git worktree isolation pattern

### External Dependencies
- [ ] Git CLI (version 2.23+ for modern commands)
- [ ] GitHub CLI (gh) for PR operations
- [ ] Python 3.x for XML parsing
- [ ] Bash 4.0+ for modern array syntax

## Implementation Plan

### Phase 1: Foundation - Detection Library
**Goal**: Create reusable bash functions for branch staleness and conflict detection

1. Create `scripts/lib/git-sync-helpers.sh`
   - Implement `check_branch_staleness()` function
   - Implement `detect_merge_conflicts()` function
   - Implement `get_divergence_summary()` for user display
   - Add comprehensive error handling
   - Write function-level documentation

2. Test detection functions in isolation
   - Test with up-to-date branch
   - Test with behind branch
   - Test with diverged branch
   - Test error cases (no remote, etc.)

### Phase 2: Prevention - Pre-PR Hook Enhancement
**Goal**: Block stale PRs before creation

1. Update `hooks/pre-pr-creation.sh`
   - Source git-sync-helpers.sh library
   - Add staleness check after existing validations
   - Display clear warning messages
   - Suggest sync command if behind
   - Block if critically diverged (>10 commits behind)

2. Create `scripts/sync-with-main.sh` helper
   - Fetch origin/main
   - Show divergence status
   - Attempt automatic rebase
   - Fall back to merge if rebase fails
   - Log sync events to session-log.xml
   - Validate no changes lost

### Phase 3: Detection - Merge Agent Enhancement
**Goal**: Add conflict safeguards to merge workflow

1. Update `agents/merge-agent.md`
   - Add new state: `CHECK_STALENESS` (before VALIDATE_COMPACTION)
   - Add new state: `DETECT_CONFLICTS` (before merge attempt)
   - Update `MERGE_PR` state to use safe resolution
   - Add post-merge verification step
   - Provide clear conflict resolution guidance

2. Remove any blind `--ours/--theirs` patterns
   - Replace with interactive resolution requests
   - Guide user through manual resolution
   - Validate resolution before proceeding

### Phase 4: Verification - Post-Merge Validation
**Goal**: Detect and alert on silent reversions

1. Create `scripts/validate-merge.sh`
   - Implement `verify_pr_changes()` function
   - Compare PR diff with post-merge git log
   - Detect missing changes
   - Generate recovery commands if needed
   - Report validation results

2. Integrate with merge-agent workflow
   - Call after successful merge
   - Alert on discrepancies
   - Provide rollback commands if needed

### Phase 5: Logging & Integration
**Goal**: Track sync operations in session memory

1. Update `scripts/session-helpers.sh`
   - Add `log_sync_event()` function
   - Add `log_conflict_event()` function
   - Support new event types (SYNC_INITIATED, SYNC_COMPLETE, CONFLICT_DETECTED)

2. Update `scripts/compute-state.py`
   - Parse new sync event types
   - Include sync status in state output
   - Track conflict resolution state

### Phase 6: Testing & Validation
**Goal**: Ensure solution handles all edge cases

1. Create integration tests
   - Test stale branch detection
   - Test conflict prediction
   - Test post-merge validation
   - Test sync workflow
   - Test error recovery

2. Test with real scenarios
   - Simulate life-hud incident
   - Verify prevention mechanisms work
   - Confirm clear user guidance
   - Validate no silent reversions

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
**Question**: What is the preferred implementation strategy?
**Options**:
- A) Prevention-focused: Add pre-PR staleness checks only
- B) Detection-focused: Add post-merge validation only
- C) Comprehensive: Multi-layer approach with prevention, detection, and recovery

**Decision**: **Option C - Comprehensive Approach** ✓

**Rationale**: The life-hud incident shows that a single layer of defense is insufficient. A comprehensive approach provides:
- **Prevention**: Pre-PR hook catches staleness before creation
- **Detection**: Merge-agent detects conflicts before merge
- **Recovery**: Post-merge validation catches silent reversions
- **Defense in depth**: Multiple layers ensure safety

### 🤔 DEBATE: Technical Architecture
**Question**: Where should these safeguards be implemented?
**Options**:
- A) Agent-only: Enhance merge-agent.md behavioral logic
- B) Script-only: Add validation functions to session-helpers.sh and hooks
- C) Multi-layer: Both agent enhancements + reusable script library

**Decision**: **Option C - Multi-layer Architecture** ✓

**Rationale**:
- **Reusable library** (`git-sync-helpers.sh`): Core detection logic can be used by multiple components
- **Hook integration** (`pre-pr-creation.sh`): Prevents bad PRs at creation time
- **Agent safeguards** (`merge-agent.md`): Provides interactive guidance and validation
- **Separation of concerns**: Detection logic (scripts) separate from workflow orchestration (agents)
- **Testability**: Individual functions can be tested in isolation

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