#!/bin/bash
# Claude Code PreToolUse hook for Bash command validation
# Enforces functional pipeline constraints

# Get the command being executed
COMMAND=$(jq -r '.command' <<< "$CLAUDE_CODE_TOOL_INPUT")

# Source event log functions
SCRIPT_DIR="$(dirname "$0")"
WORKTREE_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"

if [[ -f "$WORKTREE_ROOT/src/event-sourcing/event-log.sh" ]]; then
  source "$WORKTREE_ROOT/src/event-sourcing/event-log.sh"
fi

# Check for prohibited direct operations
function validate_command() {
  local cmd="$1"

  # Block direct PR merge without compaction
  if [[ "$cmd" == *"gh pr merge"* ]]; then
    if [[ -f "$EVENT_LOG" ]] && ! can_perform "merge"; then
      cat <<EOF
❌ BLOCKED: Direct PR merge attempted

Required: Run compaction first
Use: /compact or claude-code task compact-agent

The functional pipeline requires:
  Implementation → Compaction → PR → Merge

Current state missing: compaction-complete event
EOF
      return 1
    fi
  fi

  # Block worktree removal without proper cleanup
  if [[ "$cmd" == *"git worktree remove"* ]]; then
    if [[ -f "$EVENT_LOG" ]] && ! can_perform "cleanup"; then
      cat <<EOF
❌ BLOCKED: Worktree removal attempted

Required: Complete merge first
Use: /merge or proper cleanup flow

The functional pipeline requires:
  Merge → Cleanup

Current state missing: merge-complete event
EOF
      return 1
    fi

    # Also block if in unsafe location (Issue #129)
    if [ -f .git ]; then
      cat <<EOF
❌ BLOCKED: Cannot remove worktree from within a worktree

Current directory: $(pwd)
This would cause bash session failure.

Solution: cd to main repository first, or use cleanup-agent.
EOF
      return 1
    fi
  fi

  # Block issue close without compaction
  if [[ "$cmd" == *"gh issue close"* ]]; then
    if [[ -f "$EVENT_LOG" ]] && ! grep -q "compaction-complete" "$EVENT_LOG" 2>/dev/null; then
      cat <<EOF
❌ BLOCKED: Issue close attempted

Required: Run compaction to extract learnings
Use: /compact before closing

Issues must contribute to organizational knowledge
EOF
      return 1
    fi
  fi

  # Warn about PR creation without compaction
  if [[ "$cmd" == *"gh pr create"* ]]; then
    if [[ -f "$EVENT_LOG" ]] && ! grep -q "compaction-complete" "$EVENT_LOG" 2>/dev/null; then
      cat <<EOF
⚠️  WARNING: Creating PR without compaction

Recommendation: Run /compact first to extract learnings
This ensures organizational knowledge is captured

Proceeding, but PR may be incomplete...
EOF
      # Don't block, just warn
    fi
  fi

  return 0
}

# Main validation
if ! validate_command "$COMMAND"; then
  exit 1
fi

# Log command attempt for audit
if [[ -f "$EVENT_LOG" ]]; then
  append_event "bash-command-validated" "$(echo "$COMMAND" | head -c 100)"
fi

# Allow command to proceed
exit 0