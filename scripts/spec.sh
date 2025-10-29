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

# Define spec path - check active directory first, then archive
SPEC_PATH="docs/specs/issue-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md"
ARCHIVE_PATH="docs/specs/archive/issue-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md"

# Detect script location (works from worktree or ~/.claude)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check for spec in active directory first, then archive
if [ -f "$SPEC_PATH" ]; then
    # Spec exists in active directory → review operation
    exec "$SCRIPT_DIR/agents/spec-review-agent.sh" "$@"
elif [ -f "$ARCHIVE_PATH" ]; then
    # Spec exists in archive → review with archive notice
    echo "[ARCHIVE] This spec is archived (issue is closed)"
    SPEC_PATH="$ARCHIVE_PATH" exec "$SCRIPT_DIR/agents/spec-review-agent.sh" "$@"
else
    # No spec → creation operation
    exec "$SCRIPT_DIR/agents/spec-create-agent.sh" "$@"
fi
