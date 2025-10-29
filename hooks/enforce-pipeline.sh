#!/bin/bash
# Pipeline enforcement hook for Claude Code issue orchestration
# Ensures proper order: Implementation → Compaction → PR → Merge → Cleanup

set -euo pipefail

# Exit early if not in an issue worktree context
if [[ ! -f ".context/session-log.xml" ]]; then
    exit 0
fi

# Function to check for required completion events in session log
require_event() {
    local event="$1"
    local context="$2"
    
    if ! grep -q "$event" .context/session-log.xml 2>/dev/null; then
        echo "❌ BLOCKED: $context"
        echo "   Required: $event event in session log"
        echo "   Solution: Run the appropriate command to complete the prerequisite step"
        exit 1
    fi
}

# Parse command from Claude Code tool input
if [[ -z "${CLAUDE_CODE_TOOL_INPUT:-}" ]]; then
    exit 0
fi

COMMAND=$(echo "$CLAUDE_CODE_TOOL_INPUT" | jq -r '.command // empty' 2>/dev/null || echo "")

if [[ -z "$COMMAND" ]]; then
    exit 0
fi

# Enforcement rules

# Block 'gh pr merge' unless compaction is complete
if [[ "$COMMAND" == *"gh pr merge"* ]]; then
    require_event "COMPACT_COMPLETE" "Cannot merge PR without compaction"
fi

# Block 'git worktree remove' unless merge is complete
if [[ "$COMMAND" == *"git worktree remove"* ]]; then
    require_event "MERGE_COMPLETE" "Cannot remove worktree without merge"

    # Also block if in unsafe location (Issue #129)
    if [ -f .git ]; then
        echo "❌ BLOCKED: Cannot remove worktree from within a worktree"
        echo "   Current directory: $(pwd)"
        echo "   Solution: cd to main repository first"
        exit 1
    fi
fi

# Block direct 'gh issue close' - should use /close command instead
if [[ "$COMMAND" == *"gh issue close"* ]]; then
    echo "❌ BLOCKED: Use /close command instead of direct 'gh issue close'"
    echo "   Solution: Run /close to properly close the issue with verification"
    exit 1
fi

# All checks passed
exit 0