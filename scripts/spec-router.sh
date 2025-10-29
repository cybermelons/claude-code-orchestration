#!/bin/bash
# Spec Router
# Minimal delegation logic - routes to appropriate micro-agent based on operation type

set -e

# Verify we're in a worktree with active session
if [ ! -f .context/session-log.xml ]; then
    echo "Error: Not in an active issue worktree. Run /issue {number} first."
    exit 1
fi

# Extract issue number and slug from session log
ISSUE_NUMBER=$(grep -o 'issue="[0-9]*"' .context/session-log.xml | cut -d'"' -f2)
WORKTREE_PATH=$(grep -o 'worktree="[^"]*"' .context/session-log.xml | cut -d'"' -f2)
ISSUE_SLUG=$(basename "$WORKTREE_PATH" | sed "s/issue-$ISSUE_NUMBER-//")

# Define spec path
SPEC_PATH="docs/specs/issue-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md"

# Route based on spec existence
if [ -f "$SPEC_PATH" ]; then
    # Spec exists → review operation (95% of invocations)
    exec ~/.claude/scripts/agents/spec-review-agent.sh "$@"
else
    # No spec → creation operation (5% of invocations)
    exec ~/.claude/scripts/agents/spec-create-agent.sh "$@"
fi
