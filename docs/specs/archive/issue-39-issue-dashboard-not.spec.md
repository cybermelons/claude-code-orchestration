# Implementation Specification: Issue dashboard not displaying issue numbers for active sessions

**Issue**: #39
**Created**: 2025-10-01
**Status**: Draft
**Last Sync**: 2025-10-01T23:29:47Z

## Overview

**Problem:** The `/issue` dashboard command shows active worktree sessions but doesn't display issue numbers - only showing `#` instead of `#36`, `#11`, etc.

**Current Output:**
```
# [implementation]
  📊 no actions yet
  💻 Use /issue-load  to resume
```

**Expected Output:**
```
#36 [implementation]
  📊 no actions yet
  💻 Use /issue-load 36 to resume
```

**Root Cause:**
In `~/.claude/commands/issue.sh:18`, the script extracts `issue_num` from the branch name:
```bash
issue_num=$(echo "$branch" | grep -o 'issue-[0-9]*' | cut -d'-' -f2)
```

However, the extracted `issue_num` variable is not being properly populated or displayed in the output at line 72.

**Files Affected:**
- `~/.claude/commands/issue.sh:18` - Issue number extraction
- `~/.claude/commands/issue.sh:72` - Issue number display

**Suggested Approach:**
1. Add debug output to verify `issue_num` extraction is working
2. Check if branch naming convention matches expected pattern
3. Ensure variable is properly passed to echo statement
4. Add fallback handling for unparseable branch names

**Risk Assessment:** Low - cosmetic bug in dashboard display, no functional impact

**Environment:** Active worktree sessions exist but issue numbers not displaying in dashboard output

## Acceptance Criteria

- [ ] Issue number displays correctly in dashboard output (e.g., `#36` instead of just `#`)
- [ ] Issue number appears in resume command suggestion (e.g., `/issue-load 36`)
- [ ] Fix works for all active worktree sessions
- [ ] Graceful fallback for branch names that don't match expected pattern

## Implementation Scope

### In Scope
- Fix issue number extraction in `~/.claude/commands/issue.sh`
- Ensure variable is properly displayed in output at line 74
- Test with multiple active worktree sessions
- Add debug output to verify extraction logic

### Out of Scope
- Changing branch naming conventions
- Modifying worktree creation logic
- Dashboard formatting improvements beyond issue numbers

## Technical Requirements

### Root Cause Analysis
The issue is in `~/.claude/commands/issue.sh` around line 18-74:

**Line 18 - Extraction Logic:**
```bash
issue_num=$(echo "$branch" | grep -o 'issue-[0-9]*' | cut -d'-' -f2)
```

**Line 74 - Display Logic:**
```bash
echo "  #$issue_num [$current_phase]"
```

**Hypothesis**: The variable extraction might be:
1. Failing silently (grep returns nothing)
2. Not being scoped correctly in the while loop
3. Branch name format doesn't match expected pattern

### Fix Strategy
1. Add debug output after extraction to verify `issue_num` value
2. Test regex pattern against actual branch names
3. Ensure variable scope is maintained in while loop
4. Add fallback for unparseable branch names

### Testing Approach
```bash
# Test extraction with sample branch names
test_branches=("issue-39-issue-dashboard-not" "issue-12-fix-implement" "issue-999-hook-test")

for branch in "${test_branches[@]}"; do
    issue_num=$(echo "$branch" | grep -o 'issue-[0-9]*' | cut -d'-' -f2)
    echo "Branch: $branch -> Issue: $issue_num"
done
```

## Dependencies

### Internal Dependencies
- Git worktree naming convention: `issue-{number}-{slug}`
- Session log files at `.context/session-log.xml`
- Python script `compute-state.py` for state extraction

### External Dependencies
- None (pure bash script fix)

## Validation Criteria

### Manual Testing
- [ ] Run `/issue` command and verify issue numbers display correctly
- [ ] Test with multiple active worktree sessions
- [ ] Verify resume command shows correct issue number
- [ ] Test with different branch name formats

### Expected Output After Fix
```
📋 Issue Orchestration Dashboard:

🔧 Active Sessions:
  #39 [discussion]
    📊 no actions yet
    💻 Use /issue-load 39 to resume
  #36 [implementation]
    📊 15 actions (✅ all authorized)
    💻 Use /issue-load 36 to resume
```

## Risk Assessment

### Low Risk
- **Bash Script Modification**: Simple variable extraction fix in existing script
  - *Mitigation*: Test extraction logic before applying to production script
- **Variable Scope**: Ensure variable properly scoped within while loop
  - *Mitigation*: Add debug output to verify value at each step

## Documentation Requirements

- [ ] No documentation updates required (internal script fix)
- [ ] Update CHANGELOG.md with bug fix entry if applicable

## Definition of Done

- [ ] Issue number extraction verified working correctly
- [ ] Dashboard displays issue numbers for all active sessions
- [ ] Resume commands include correct issue number
- [ ] Manual testing confirms fix across multiple worktrees
- [ ] No regressions in dashboard display functionality

---

## DEBATE MARKERS

<!-- No debate markers needed - straightforward bug fix -->

---

## Implementation Notes

### Testing Results (2025-10-01)

**Manual Testing Completed:**
- ✅ Ran `/issue` command with multiple active worktrees
- ✅ Verified issue numbers display correctly: #12, #14, #15, #3, #35, #36, #39, #6, #9
- ✅ Confirmed resume commands show correct numbers: `/issue-load 39`
- ✅ Tested fallback: worktree without matching pattern shows `#unknown`

**Test Output:**
```
🔧 Active Sessions:
  #12 [no session] - Use /issue-load 12 to resume
  #39 [implementation]
    📊 no actions yet
    💻 Use /issue-load 39 to resume
```

**All acceptance criteria verified as working correctly.**

## Divergences from Spec

### Minor Divergences

1. **Debug Output Omitted**
   - Spec suggested adding debug output to verify extraction (Section: Fix Strategy #1)
   - Decision: Implemented direct fix without debug output to keep production script clean
   - Impact: None - fix works correctly without debug mode

2. **Script Structure Enhanced**
   - Current script includes orchestrator action metrics and phase compliance info
   - Dashboard output more comprehensive than minimal spec requirement
   - Impact: Positive - provides more valuable information to users

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->