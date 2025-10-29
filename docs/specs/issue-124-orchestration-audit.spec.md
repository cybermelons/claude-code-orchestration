# Specification: Formal Audit of Orchestration Specs vs Implementation

**Issue**: #124
**Created**: 2025-10-23
**Status**: Discussion Phase
**Type**: Technical Debt Audit

## Problem Statement

After discovering error-patterns.xml is extracted but never used (issue #123), we need a comprehensive audit of the orchestration system to identify:

1. **Spec slop**: Features specified but not implemented
2. **Implementation slop**: Features implemented but not in specs
3. **Unused features**: Code that exists but provides no value
4. **Spec conflicts**: Multiple specs that contradict each other

The orchestration system evolved through 36+ issues over 3 months. There is likely significant drift between specifications and actual implementation.

## Audit Scope

### Specs to Review

**Active Specs** (`docs/specs/*.spec.md`):
- issue-82-protect-orchestration.spec.md
- issue-85-document-roadmap-orchestrate.spec.md
- issue-91-cleanup-agents-cd.spec.md
- issue-104-archive-completed-specs.spec.md
- issue-109-fix-approval-gates.spec.md
- issue-110-fix-remaining-wildcards.spec.md
- issue-111-fix-spec-location.spec.md
- issue-126-retire-terminal-worker.spec.md
- issue-129-enforce-cd-before-cleanup.spec.md
- issue-132-activate-enforcement-hooks.spec.md
- issue-133-remove-terminal-worker.spec.md
- issue-134-error-patterns-investigation.spec.md
- issue-138-jarden-status-sync.spec.md

**Archived Specs** (`docs/specs/archive/*.spec.md`):
- 36 archived specs from closed issues (see archive directory)

### Implementation to Review

**Agent Definitions** (`agents/*.md`):
- All agent markdown files
- Check for undocumented behaviors

**Scripts** (`scripts/*.sh`):
- Workflow automation scripts
- Validation and enforcement scripts
- Check for evolution beyond spec

**Commands** (`commands/*.md`):
- Slash command definitions
- Check for ad-hoc patterns

**Architecture Documentation**:
- `docs/architecture/issue-orchestration.md`
- `docs/orchestration/*.md`

**Organizational Learning**:
- `.orchestration/ARCHITECTURAL-CHANGELOG.md`
- `.orchestration/organizational-learning-*.md`
- `.orchestration/error-patterns.xml`

## Audit Categories

### 1. Unused Features

**Definition**: Code/data structures that are written but never read or used.

**Known Example**:
- `error-patterns.xml` - Extracted during compaction but never consumed by any agent or script (issue #123)

**What to Look For**:
- Data files that are written but not read
- Functions/scripts that are defined but never called
- Validation gates that are specified but never checked
- Agent capabilities mentioned but never invoked

### 2. Spec-Implementation Mismatches

**Definition**: Specifications that don't match actual implementation.

**Known Example**:
- Spec location migration: Some specs said `.context/spec.md`, implementation uses `docs/specs/issue-N.spec.md` (issue #97)

**What to Look For**:
- Features specified but not implemented
- Implementation that deviates from spec
- Specs that describe old patterns no longer in use

### 3. Conflicting Specifications

**Definition**: Multiple specs that contradict each other.

**What to Look For**:
- Different issues specifying different solutions for same problem
- Deprecated patterns that conflict with current patterns
- Architecture decisions that contradict each other

### 4. Undocumented Implementation

**Definition**: Features implemented but not reflected in any spec.

**What to Look For**:
- Scripts that evolved beyond original spec
- Ad-hoc patterns that became standard practice
- Agent behaviors not documented in agent definitions
- Workflow steps added but not specified

## Audit Methodology

### Phase 1: Inventory Collection

1. **List all specs** (active + archived)
2. **List all implementation artifacts**:
   - Agents in `agents/*.md`
   - Scripts in `scripts/*.sh`
   - Commands in `commands/*.md`
   - Hooks in `hooks/*.sh`
3. **List all data structures**:
   - `.orchestration/*.xml`
   - `.orchestration/*.md`

### Phase 2: Cross-Reference Analysis

For each spec:
1. Identify features/behaviors specified
2. Check if implemented in code
3. Mark as: `[IMPLEMENTED]`, `[MISSING]`, `[PARTIALLY]`, `[SUPERSEDED]`

For each implementation artifact:
1. Identify what it does
2. Find corresponding spec
3. Mark as: `[SPECIFIED]`, `[UNDOCUMENTED]`, `[EVOLVED]`

For each data structure:
1. Identify what writes to it
2. Identify what reads from it
3. Mark as: `[ACTIVE]`, `[WRITE-ONLY]`, `[READ-ONLY]`, `[UNUSED]`

### Phase 3: Conflict Detection

1. Search for contradictory specifications
2. Identify deprecated vs current patterns
3. Document which version is actually implemented

### Phase 4: Recommendations

For each finding:
- **Cut**: Remove unused code/data
- **Implement**: Build missing specified features
- **Document**: Update specs to match reality
- **Resolve**: Pick one solution for conflicts

## Expected Output

### Audit Report Structure

```markdown
# Orchestration System Audit Report
**Date**: 2025-10-23
**Auditor**: issue-orchestrator (issue #124)
**Scope**: 36 archived specs + 13 active specs + all implementation

## Executive Summary
- Total specs reviewed: X
- Total implementation artifacts reviewed: Y
- Unused features found: Z
- Spec-implementation mismatches: A
- Conflicting specs: B
- Undocumented features: C

## Category 1: Unused Features

### 1.1 error-patterns.xml
**Status**: WRITE-ONLY
**Spec**: Issue #14
**Implementation**: `scripts/compact-issue.sh` writes, no reader exists
**Impact**: Storage overhead, misleading documentation
**Recommendation**: CUT - Remove extraction code or IMPLEMENT - Add reader

[... more unused features ...]

## Category 2: Spec-Implementation Mismatches

### 2.1 [Feature Name]
**Spec**: [Spec location and what it says]
**Implementation**: [What actually exists]
**Gap**: [Description of mismatch]
**Recommendation**: FIX or DOCUMENT

[... more mismatches ...]

## Category 3: Conflicting Specifications

### 3.1 [Conflict Name]
**Spec A**: Issue #X says Y
**Spec B**: Issue #Z says W
**Actual Implementation**: [What's really in code]
**Recommendation**: RESOLVE - Update conflicting specs

[... more conflicts ...]

## Category 4: Undocumented Implementation

### 4.1 [Feature Name]
**Implementation**: [What exists]
**Spec Coverage**: NONE or PARTIAL
**Recommendation**: DOCUMENT in appropriate spec

[... more undocumented features ...]

## Recommendations Summary

### Immediate Actions (Critical)
1. Cut feature X (unused, no value)
2. Resolve conflict between spec A and B
3. Document feature Y (actively used, no spec)

### Short-term Actions (Important)
1. Implement missing feature Z from spec
2. Update spec W to match reality

### Long-term Actions (Nice to Have)
1. Consolidate overlapping specs
2. Standardize spec format

## Follow-up Issues

Create these issues based on findings:
- [ ] Issue: Remove unused feature X
- [ ] Issue: Implement missing feature Z
- [ ] Issue: Document feature Y
- [ ] Issue: Resolve spec conflict A/B
```

## Success Criteria

- [ ] All 36 archived specs reviewed
- [ ] All 13 active specs reviewed
- [ ] All agents reviewed against specs
- [ ] All scripts reviewed against specs
- [ ] All commands reviewed against specs
- [ ] All data structures usage mapped
- [ ] Unused features identified and documented
- [ ] Spec-implementation mismatches documented
- [ ] Conflicting specs identified
- [ ] Undocumented features catalogued
- [ ] Recommendations provided for each finding (CUT/IMPLEMENT/DOCUMENT/RESOLVE)
- [ ] Audit report generated at `docs/audit/orchestration-audit-2025-10-23.md`

## Acceptance Criteria

1. **Completeness**: Every spec and implementation artifact reviewed
2. **Actionability**: Each finding has clear recommendation
3. **Evidence**: Each finding references specific files/line numbers
4. **Priority**: Findings categorized by impact (critical/important/nice-to-have)
5. **Follow-up**: List of concrete follow-up issues to address findings

## Out of Scope

- **Performance audits**: Not checking speed/efficiency
- **Code quality**: Not reviewing coding standards
- **Testing**: Not auditing test coverage
- **Security**: Not a security audit

This audit focuses purely on spec-implementation alignment and unused features.

## Constraints

- **Read-only audit**: Don't fix issues, just document them
- **Evidence-based**: Every claim must reference specific files
- **Comprehensive**: Cover entire orchestration system, not cherry-pick
- **Actionable**: Recommendations must be implementable

## Timeline

**Estimated Effort**: 2-3 days
- Phase 1 (Inventory): 4 hours
- Phase 2 (Cross-reference): 1 day
- Phase 3 (Conflict detection): 4 hours
- Phase 4 (Report writing): 4 hours

## Notes

This is a **meta-audit** of the orchestration system itself. The goal is to clean up accumulated technical debt and ensure the system's documentation matches reality.

The audit will likely reveal significant drift - this is expected after 36+ issues of evolution. The value is in systematically documenting and addressing that drift.

---

**Spec Status**: Finalized
**Next Phase**: Execute
