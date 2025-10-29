# Specification: Complete Spec Location Cleanup

**Issue**: #121
**Status**: finalized
**Created**: 2025-10-22

## Problem Statement

Issue #111 added prohibition against using `.orchestration/spec.md` but didn't remove the original instructions that told agents TO use that path. This creates contradictory guidance in multiple files.

### Current Contradictions

1. **agents/spec-agent.md**
   - Line 28: "Use paths like `.orchestration/spec.md`" (OLD - instructs usage)
   - Line 365: "NEVER use `.orchestration/spec.md` path" (NEW - prohibits usage)

2. **scripts/spec.sh**
   - Lines 14, 18, 28: Still checks for and mentions `.orchestration/spec.md`

3. **commands/spec.md**
   - Line 128: Example shows `.orchestration/spec.md` path

## Goals

Remove all positive references to `.orchestration/spec.md` while keeping validation code that **rejects** its usage.

## Solution Design

### Change Strategy

**Keep**: Validation/detection/rejection code (needed for migration and enforcement)
**Remove**: Instructions, examples, and positive references that tell agents to use the old path

### Files to Modify

#### 1. agents/spec-agent.md

**Remove**:
- Line 28: "Use paths like `.orchestration/spec.md`" from NEVER section
- Lines 55, 78, 81: Examples and checks using old path

**Keep**:
- Line 365: The NEVER prohibition (this is correct enforcement)

#### 2. scripts/spec.sh

**Keep**:
- Validation that detects `.orchestration/spec.md` (for migration)

**Update**:
- Error messages to only mention correct path
- Remove any instructions suggesting to create at old location

#### 3. commands/spec.md

**Update**:
- Line 128 example to use `docs/specs/issue-N-slug.spec.md`

## Implementation Tasks

1. Edit `agents/spec-agent.md`:
   - Locate and remove line 28 (old path instruction)
   - Remove examples at lines 55, 78, 81
   - Verify line 365 NEVER prohibition remains intact

2. Edit `scripts/spec.sh`:
   - Review validation logic (keep detection code)
   - Update error messages to reference only `docs/specs/`
   - Remove creation instructions for old path

3. Edit `commands/spec.md`:
   - Update line 128 example to show correct path pattern

## Acceptance Criteria

- [ ] AC1: No file instructs agents to use `.orchestration/spec.md` path
- [ ] AC2: Validation code remains that **rejects** old path usage
- [ ] AC3: All examples show only `docs/specs/issue-N-slug.spec.md` pattern
- [ ] AC4: No contradictions remain between different sections

## Verification

Run this command to verify changes:

```bash
grep -n "\.orchestration/spec\.md" agents/spec-agent.md commands/spec.md scripts/spec.sh
```

**Expected**: Each match should be in:
- NEVER/prohibition context
- Validation/detection code
- Migration helpers

**Not expected**: Instructions, examples, or positive references

## Risk Assessment

**Risk Level**: Low

**Rationale**: This is purely documentation cleanup. The enforcement from #111 is already working (NEVER section is checked), we're just removing contradictory old instructions.

**Rollback**: Simple revert if issues arise.

## Dependencies

- Issue #111: Added original prohibition (prerequisite - already completed)
- Issue #97: Original spec location standardization

## Testing Strategy

1. Grep verification (as shown above)
2. Manual review of each file to ensure clarity
3. Verify no agent instructions reference old path
4. Confirm validation/enforcement code still present

## Success Metrics

- Zero contradictions in documentation
- Clear, unambiguous guidance on spec location
- Enforcement mechanisms remain intact
- All examples consistent with current standard
