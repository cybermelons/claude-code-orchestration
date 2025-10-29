# Specification: /finish Auto-Detection

**Issue**: #107
**Title**: /finish should auto-detect current issue when called without params
**Status**: Discussion
**Created**: 2025-10-20

## Overview

Enhance the `/finish` command to auto-detect the current active issue when called without explicit issue number parameter, reducing friction and aligning with user mental model of context-aware commands.

## Problem Statement

Currently, `/finish` requires users to manually specify the issue number even when working within an issue worktree, forcing unnecessary parameter entry and creating opportunities for typos.

**Current Behavior**:
```bash
# User is in worktrees/issue-329/
user: /finish
# Error: Issue number required
# Must use: /finish 329
```

**Expected Behavior**:
```bash
# User is in worktrees/issue-329/
user: /finish
# Auto-detects #329, proceeds with orchestration
```

## Requirements

### Functional Requirements

1. **Auto-Detection Logic** (Priority Order):
   - Check current directory path for `worktrees/issue-(\d+)` pattern
   - Check git branch name for `issue-(\d+)-*` pattern
   - Check `.orchestration/session-log.xml` for active issue number
   - If none found, return helpful error with detection context

2. **Backward Compatibility**:
   - Explicit parameter still supported: `/finish 329`
   - Explicit parameter takes precedence over auto-detection
   - No breaking changes to existing command behavior

3. **Error Handling**:
   - If auto-detection fails, provide clear message with detection attempts
   - Suggest explicit parameter usage
   - Show current context (cwd, branch) for debugging

4. **Documentation Updates**:
   - Update `/finish` command documentation with auto-detection behavior
   - Add examples for both parameterless and explicit usage
   - Document detection strategy and priority order

### Non-Functional Requirements

1. **Performance**: Detection logic should execute in <50ms
2. **Reliability**: Must not incorrectly detect issue numbers (false positives)
3. **Consistency**: Detection logic should be reusable for other commands (`/issue-load`, `/compact-issue`)

## Implementation Approach

### Detection Function

Create a reusable detection function (can be shell function or script):

```bash
# detect-current-issue.sh
# Returns: issue number or empty string

detect_issue() {
  # Method 1: Check current directory path
  if [[ $(pwd) =~ worktrees/issue-([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi

  # Method 2: Check git branch name
  local branch=$(git branch --show-current 2>/dev/null)
  if [[ "$branch" =~ ^issue-([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi

  # Method 3: Check session-log.xml
  if [[ -f .orchestration/session-log.xml ]]; then
    local issue=$(grep -oP '<issue_number>\K[0-9]+' .orchestration/session-log.xml | head -n1)
    if [[ -n "$issue" ]]; then
      echo "$issue"
      return 0
    fi
  fi

  # No detection possible
  return 1
}
```

### Command Update Pattern

Update `commands/finish.md` to:

1. Accept optional `<issue-number>` parameter (not required)
2. Call detection function if parameter not provided
3. Use detected or explicit issue number for orchestration
4. Provide helpful error if detection fails

### Agent Prompt Update

Update the issue-orchestrator agent prompt template to:

1. Accept issue number as variable (from detection or explicit param)
2. No changes to orchestration logic itself
3. Detection happens before agent spawn

## Acceptance Criteria

### Testing Scenarios

1. **Auto-detection from worktree path**:
   ```bash
   cd /Users/cybermelon/.claude/worktrees/issue-329-some-feature
   /finish
   # Expected: Detects #329, starts orchestration
   ```

2. **Auto-detection from branch name**:
   ```bash
   # On branch: issue-329-some-feature
   /finish
   # Expected: Detects #329, starts orchestration
   ```

3. **Explicit parameter takes precedence**:
   ```bash
   cd /Users/cybermelon/.claude/worktrees/issue-329-some-feature
   /finish 330
   # Expected: Uses #330, not auto-detected #329
   ```

4. **Detection failure with helpful error**:
   ```bash
   cd /Users/cybermelon/.claude
   /finish
   # Expected: Error message with detection context
   # "Could not auto-detect issue number from:
   #  - Path: /Users/cybermelon/.claude
   #  - Branch: main
   #  - Session: (none)
   # Usage: /finish <issue-number>"
   ```

5. **Session log detection**:
   ```bash
   cd /Users/cybermelon/.claude/worktrees/issue-329-some-feature
   # .orchestration/session-log.xml exists with <issue_number>329</issue_number>
   /finish
   # Expected: Detects #329 from session log
   ```

## Files to Modify

1. **commands/finish.md**:
   - Update usage section to show optional parameter
   - Add auto-detection documentation
   - Add examples for both modes
   - Document detection strategy

2. **Create: scripts/detect-current-issue.sh** (or integrate into finish.md):
   - Implement detection logic
   - Return issue number or exit with error
   - Provide diagnostic output on failure

## Out of Scope

- Auto-detection for other commands (can be addressed in follow-up)
- Handling multiple active issues (priority order sufficient)
- Configuration options for detection strategy
- Detection from remote branch tracking

## Related Issues

- Issue #36: Phase enforcement patterns
- Issue #91: Issue orchestration improvements
- Future: Apply auto-detection to `/issue-load`, `/compact-issue`

## Success Metrics

- Users can invoke `/finish` without parameters from issue worktrees
- 90%+ of /finish invocations use auto-detection (no explicit param)
- Zero false positive detections
- Detection completes in <50ms

## Notes

- This enhancement aligns with user mental model of context-aware commands
- Detection logic should be reusable for other commands
- Priority order ensures predictable behavior with multiple context sources
- Explicit parameter always wins to maintain full control when needed

---

**Status**: Ready for Implementation
**Finalized**: 2025-10-20
