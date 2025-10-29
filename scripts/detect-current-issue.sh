#!/usr/bin/env bash
# detect-current-issue.sh
# Auto-detect current issue number from context
# Returns: Issue number on stdout, exits 0 on success, 1 on failure

set -euo pipefail

# Enable debug mode if DEBUG env var is set
if [[ "${DEBUG:-}" == "1" ]]; then
  set -x
fi

detect_issue() {
  # Method 1: Check current directory path for worktrees/issue-XXX pattern
  local current_dir=$(pwd)
  if [[ "$current_dir" =~ worktrees/issue-([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi

  # Method 2: Check git branch name for issue-XXX-* pattern
  local branch=$(git branch --show-current 2>/dev/null || true)
  if [[ "$branch" =~ ^issue-([0-9]+) ]]; then
    echo "${BASH_REMATCH[1]}"
    return 0
  fi

  # Method 3: Check .orchestration/session-log.xml in current directory
  if [[ -f .orchestration/session-log.xml ]]; then
    local issue=$(grep -oP '<issue_number>\K[0-9]+' .orchestration/session-log.xml 2>/dev/null | head -n1 || true)
    if [[ -n "$issue" ]]; then
      echo "$issue"
      return 0
    fi
  fi

  # Method 4: Check parent directories for session-log.xml (up to 2 levels)
  if [[ -f ../.orchestration/session-log.xml ]]; then
    local issue=$(grep -oP '<issue_number>\K[0-9]+' ../.orchestration/session-log.xml 2>/dev/null | head -n1 || true)
    if [[ -n "$issue" ]]; then
      echo "$issue"
      return 0
    fi
  fi

  # No detection possible - provide diagnostic output to stderr
  cat >&2 <<EOF
Could not auto-detect issue number from:
 - Path: $current_dir
 - Branch: ${branch:-none}
 - Session: $(test -f .orchestration/session-log.xml && echo "found but no issue_number" || echo "not found")

Usage: /finish <issue-number>

Tip: Auto-detection works when you are:
 - In a worktree directory (worktrees/issue-XXX/...)
 - On an issue branch (issue-XXX-*)
 - In a directory with .orchestration/session-log.xml
EOF

  return 1
}

# Execute detection
detect_issue
