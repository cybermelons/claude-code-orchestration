# Implementation Specification: Investigate: Naming discrepancy between worktrees (issue-XX) and specs (iss-XX)

**Issue**: #29
**Created**: 2025-10-01
**Status**: Draft
**Last Sync**: 2025-10-01T18:55:33Z

## Overview

## Problem

There's a naming convention discrepancy in the orchestration system:

- **Worktrees**: Use `issue-XX-slug` format
  - Example: `worktrees/issue-28-enhancement-issue-load-should/`
  - Defined in: `~/.claude/commands/issue-load.sh:144, 186, 231`

- **Specs**: Use `iss-XX-slug.spec.md` format  
  - Example: `docs/specs/iss-28-enhancement-issue-load-should.spec.md`
  - Defined in: `~/.claude/scripts/spec.sh:23`

## Investigation Findings

**Scripts Handle Conversion:**
- `issue-load.sh:153`: Searches for `iss-$ISSUE_NUMBER-*.spec.md` in worktree
- `spec.sh:17`: Extracts slug from worktree path: `sed "s/issue-$ISSUE_NUMBER-//"`
- `session-helpers.sh:231`: Maps worktree to spec: `f'docs/specs/iss-{issue_number}-{slug}.spec.md'`

**Files Affected:**
- `~/.claude/commands/issue-load.sh` (worktree naming)
- `~/.claude/scripts/spec.sh` (spec naming)
- `~/.claude/scripts/session-helpers.sh` (path mapping)

## Questions

1. **Intentional Design?** Is the `issue-` vs `iss-` distinction intentional?
   - Possibly to differentiate file types (directories vs specs)?
   - Or to keep spec filenames shorter?

2. **Consistency Value?** Would standardizing on one prefix improve:
   - Developer experience (less mental overhead)?
   - Tooling simplicity (no conversion logic needed)?
   - Documentation clarity?

3. **Breaking Changes?** What would break if we standardized:
   - Option A: Both use `issue-XX-slug`
   - Option B: Both use `iss-XX-slug`

## Suggested Investigation

- [ ] Check if `iss-` is used elsewhere (archives, logs, etc.)
- [ ] Review git history for original naming decision
- [ ] Assess impact of standardization on existing worktrees
- [ ] Check if any external tools depend on these patterns

## Risk Assessment

**Low Priority** - Scripts handle conversion correctly, no functional issues observed. This is primarily a consistency/maintainability question.

**Labels:** `question`, `investigation`, `orchestration`

## Acceptance Criteria

- [ ] Complete audit of all `iss-` vs `issue-` usage patterns in codebase
- [ ] Document original design rationale (if discoverable via git history)
- [ ] Assess impact of potential standardization
- [ ] Provide clear recommendation with pros/cons analysis
- [ ] Document decision in specification

## Investigation Scope

### In Scope
- [ ] Grep analysis for all `iss-` and `issue-` pattern usage
- [ ] Git history review for naming decision context
- [ ] Impact analysis on existing worktrees and scripts
- [ ] Recommendation with trade-off analysis

### Out of Scope
- Actual implementation of naming changes (future issue if recommended)
- Migration of existing specs/worktrees (future issue if recommended)
- Changes to external tools or documentation

## Investigation Tasks

### Task 1: Pattern Usage Audit
1. Search for all occurrences of `iss-` pattern in scripts, docs, logs
2. Search for all occurrences of `issue-` pattern (excluding GitHub URLs)
3. Catalog all locations where naming convention matters
4. Document conversion logic between formats

### Task 2: Historical Context
1. Review git history for initial introduction of both patterns
2. Check commit messages for rationale
3. Review any PRs or issues discussing naming conventions
4. Document original design intent (if discoverable)

### Task 3: Impact Analysis
1. Count existing specs using `iss-` pattern
2. Count existing worktrees using `issue-` pattern
3. Identify all scripts with hard-coded pattern assumptions
4. Assess breaking changes for each standardization option

### Task 4: Recommendation
1. Compare pros/cons of current dual-pattern approach
2. Compare pros/cons of standardizing to `issue-` everywhere
3. Compare pros/cons of standardizing to `iss-` everywhere
4. Provide clear recommendation with rationale

## Validation Criteria

### Investigation Complete When:
- [ ] All pattern occurrences catalogued
- [ ] Git history reviewed for context
- [ ] Impact analysis documented with specific file counts
- [ ] Recommendation provided with clear reasoning

## Risk Assessment

### Low Risk
- **Investigation only**: No code changes, no functional impact
  - *Mitigation*: N/A - read-only analysis

### Documentation Impact
- **Findings affect future conventions**: Decision affects ongoing development
  - *Mitigation*: Document decision clearly for team reference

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

### 🤔 DEBATE: Final Recommendation Criteria
**Question**: What criteria should drive the final recommendation?
**Options**:
- A) **Developer Experience**: Prioritize consistency and mental overhead reduction
- B) **File System**: Prioritize shorter spec filenames and directory organization
- C) **Status Quo**: Keep current approach if conversion logic works correctly

**Decision**: ✅ **RESOLVED** - Standardize to `issue-` everywhere (Option A - Developer Experience)

---

## Implementation Notes

### Investigation Findings

#### Task 1: Pattern Usage Audit

**Pattern Occurrences in Codebase:**
- `iss-\d+` pattern: Found in 35 files
  - Primarily in spec filenames: `docs/specs/iss-*.spec.md`
  - Documentation and test files
  - Some file history artifacts

- `issue-\d+` pattern: Found in 68 files (nearly 2x more common!)
  - Archived sessions: `.orchestration/archived-sessions/issue-*-session.xml`
  - Worktree directories: `worktrees/issue-*-slug/`
  - More widespread throughout codebase

**Current Inventory:**
- 13 spec files using `iss-*.spec.md` pattern
- 10 archived session files using `issue-*-session.xml` pattern
- 9 active worktrees using `issue-*-slug` directory pattern

**Scripts with Hard-Coded Patterns:**

*Using `iss-` pattern:*
- `scripts/spec.sh:23` - Defines spec path as `docs/specs/iss-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md`
- `commands/issue-load.sh:153` - Searches for `iss-$ISSUE_NUMBER-*.spec.md`
- `scripts/session-helpers.sh:231` - Maps to `iss-{issue_number}-{slug}.spec.md`

*Using `issue-` pattern:*
- `commands/issue-load.sh:144,186,233` - Defines worktree path as `worktrees/issue-$ISSUE_NUMBER-$SLUG`
- `scripts/spec.sh:17` - Extracts slug by removing `issue-$ISSUE_NUMBER-` prefix
- `scripts/compact-issue.sh` - References `issue-` in archive logic
- `hooks/pre-pr-creation.sh` - Uses `issue-` pattern

**Conversion Logic:**
All scripts successfully convert between the two patterns:
- `spec.sh` extracts slug from worktree path by stripping `issue-$ISSUE_NUMBER-` prefix
- `issue-load.sh` searches for specs by converting `issue-` to `iss-` pattern
- `session-helpers.sh` maps worktree paths to spec paths using both patterns

#### Task 2: Historical Context

**Original Design:**
- **Commit 55638e5 (Sep 26, 2025)**: Specs introduced as simple `.context/spec.md`
  - Single file, no numbering
  - Ephemeral, lived in `.context/` directory

- **Commit a445322 (Sep 27, 2025)**: Specs moved to version control
  - Changed from `.context/spec.md` to `docs/specs/iss-{number}-{slug}.spec.md`
  - **`iss-` prefix introduced here** for the first time
  - Commit message cites: "Clear separation: .context/ (ephemeral) vs docs/specs/ (persistent)"
  - **No rationale given for choosing `iss-` over `issue-`**

**Key Insight:** The `iss-` pattern was introduced in a single commit when moving specs to permanent storage. The commit message does not explain why `iss-` was chosen instead of matching the existing `issue-` pattern used for worktrees (already established by that time).

**Worktree Naming:**
- Worktrees have always used `issue-{number}-{slug}` format
- Established before spec naming was finalized
- Pattern matches GitHub's issue terminology

#### Task 3: Impact Analysis

**Current State Assessment:**
- ✅ **No Functional Issues**: All scripts handle conversion correctly
- ✅ **Low Coupling**: Only 3-4 scripts need to know about naming patterns
- ⚠️ **Dual Patterns Exist**: Developers must remember both conventions
- ⚠️ **Conversion Overhead**: Scripts need logic to map between formats

**Breaking Change Analysis:**

*Option A: Standardize on `issue-` everywhere*
- **Change Required**: Rename 13 existing spec files
- **Scripts to Update**:
  - `scripts/spec.sh` (1 line change)
  - `scripts/session-helpers.sh` (1 line change)
  - `commands/issue-load.sh` (1 line change)
- **Breaking Impact**: Low - git history preserved, old refs still work
- **Migration Path**: Simple `git mv` for each spec file

*Option B: Standardize on `iss-` everywhere*
- **Change Required**: Rename all worktree directories and archived sessions
- **Scripts to Update**:
  - `commands/issue-load.sh` (multiple lines, complex)
  - `scripts/compact-issue.sh` (archive naming)
  - All hooks and utilities referencing worktrees
- **Breaking Impact**: High - active worktrees would need recreation
- **Migration Path**: Complex - requires worktree recreation, branch renames

*Option C: Keep current dual-pattern approach*
- **Change Required**: None
- **Scripts to Update**: None
- **Breaking Impact**: None
- **Migration Path**: N/A

**Comparative Complexity:**

| Aspect | Keep Dual | Standardize → `issue-` | Standardize → `iss-` |
|--------|-----------|------------------------|---------------------|
| Files to rename | 0 | 13 specs | 9 worktrees + 10 archives |
| Script changes | 0 | 3 (simple) | 4+ (complex) |
| Active work disruption | None | None | High - worktrees |
| Conversion logic needed | Current | None | None |
| Developer mental overhead | Higher | Lower | Lower |
| Breaking for existing setup | No | No | Yes |

#### Task 4: Recommendation

**Recommended Action: Standardize on `issue-` everywhere**

**Primary Rationale:**
1. **Consistency with Established Patterns**: `issue-` matches GitHub terminology and existing worktree/archive naming
2. **Lowest Migration Cost**: Only 13 spec files to rename vs 19+ worktree/archive files
3. **Minimal Disruption**: No impact on active development work
4. **Simplified Mental Model**: One pattern to remember instead of two
5. **No Rationale for `iss-`**: Historical investigation found no intentional design reason for the abbreviation

**Detailed Analysis:**

**Pros of Standardizing to `issue-`:**
- ✅ Matches GitHub's "issue" terminology (more intuitive)
- ✅ Aligns with existing worktree naming (established first)
- ✅ Removes conversion logic from 3 scripts
- ✅ Lower cognitive load for developers
- ✅ Simpler codebase (fewer special cases)
- ✅ Easy migration path (rename 13 files)
- ✅ No disruption to active worktrees

**Cons of Standardizing to `issue-`:**
- ⚠️ Slightly longer filenames (`issue-` is 5 chars vs `iss-` 4 chars)
- ⚠️ Requires one-time migration of existing specs
- ⚠️ Git history references to old `iss-*` paths (still work, just informational)

**Why Not `iss-` Everywhere:**
- ❌ Would require renaming active worktrees (high disruption)
- ❌ More complex migration (9 worktrees + 10 archives)
- ❌ Breaks `issue-` convention already established
- ❌ No clear benefit for the extra migration cost
- ❌ Non-intuitive abbreviation (less discoverable)

**Why Not Keep Dual Pattern:**
- ❌ Unnecessary complexity when conversion logic isn't needed
- ❌ Higher cognitive load for developers
- ❌ Maintenance burden in scripts
- ❌ No functional benefit identified

**Implementation Recommendation:**

If approved, create follow-up issue for implementation with these steps:
1. Update 3 scripts to use `issue-` pattern for specs
2. Rename 13 existing spec files using `git mv` (preserves history)
3. Update any documentation referencing `iss-` pattern
4. Commit changes with clear migration message
5. No worktree recreation needed (they already use `issue-`)

**Estimated Effort**: 30-60 minutes for complete migration

**Risk Level**: Low - Non-breaking change, git history preserved

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->