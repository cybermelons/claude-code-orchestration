#!/bin/bash
# hooks/post-compact-orchestration.sh
# Hook to update hierarchical orchestration state after issue compaction

set -euo pipefail

# Extract issue number from current worktree path
ISSUE_NUM=$(basename "$PWD" | sed 's/issue-\([0-9]*\)-.*/\1/')

if [ -z "$ISSUE_NUM" ]; then
    echo "⚠️  Warning: Could not extract issue number from path: $PWD"
    echo "Skipping orchestration state update"
    exit 0
fi

# Get project root
PROJECT_ROOT=$(git rev-parse --show-toplevel)
STATE_FILE="$PROJECT_ROOT/.orchestration/active-orchestrations.xml"
MANAGER_SCRIPT="$PROJECT_ROOT/scripts/orchestrator-manager.sh"

# Check if hierarchical orchestration is active
if [ ! -f "$STATE_FILE" ]; then
    echo "ℹ️  Hierarchical orchestration not active (no active-orchestrations.xml)"
    exit 0
fi

# Check if this issue is being orchestrated
if ! grep -q "issue=\"$ISSUE_NUM\"" "$STATE_FILE" 2>/dev/null; then
    echo "ℹ️  Issue #$ISSUE_NUM not in orchestration system"
    exit 0
fi

echo ""
echo "🔄 Updating Hierarchical Orchestration State"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get PR number if it exists
PR_NUM=""
if gh pr list --head "issue-$ISSUE_NUM-*" --json number --jq '.[0].number' &>/dev/null; then
    PR_NUM=$(gh pr list --head "issue-$ISSUE_NUM-*" --json number --jq '.[0].number' 2>/dev/null || echo "")
fi

# Calculate cycle time from orchestration start
STARTED=$(python3 <<PYEOF
import xml.etree.ElementTree as ET
tree = ET.parse('$STATE_FILE')
root = tree.getroot()
orchestrations = root.find('orchestrations')
if orchestrations is not None:
    for orch in orchestrations.findall('orchestration'):
        if orch.get('issue') == '$ISSUE_NUM':
            print(orch.get('started', ''))
            break
PYEOF
)

if [ -n "$STARTED" ]; then
    # Calculate cycle time in minutes
    CYCLE_TIME=$(python3 <<PYEOF
from datetime import datetime
started = datetime.fromisoformat('$STARTED'.replace('Z', '+00:00'))
completed = datetime.now(started.tzinfo)
cycle_minutes = int((completed - started).total_seconds() / 60)
print(cycle_minutes)
PYEOF
    )
else
    CYCLE_TIME=0
fi

# Mark orchestration as complete
echo "📊 Marking issue #$ISSUE_NUM as complete in orchestration system..."
if [ -x "$MANAGER_SCRIPT" ]; then
    cd "$PROJECT_ROOT"

    if [ -n "$PR_NUM" ]; then
        bash "$MANAGER_SCRIPT" complete "$ISSUE_NUM" \
            --pr-number "$PR_NUM" \
            --outcome success \
            --cycle-time-minutes "$CYCLE_TIME"
    else
        # No PR yet, still mark as complete
        bash "$MANAGER_SCRIPT" complete "$ISSUE_NUM" \
            --outcome success \
            --cycle-time-minutes "$CYCLE_TIME"
    fi

    echo "✅ Orchestration state updated"
else
    echo "⚠️  Warning: orchestrator-manager.sh not found or not executable"
    echo "   Skipping state update"
fi

echo ""
echo "📈 Orchestration Metrics Updated"
echo "   Issue: #$ISSUE_NUM"
echo "   Cycle Time: $CYCLE_TIME minutes"
if [ -n "$PR_NUM" ]; then
    echo "   PR: #$PR_NUM"
fi
echo ""

# Update roadmap.md to reflect completion (AC6)
ROADMAP_FILE="$PROJECT_ROOT/.orchestration/roadmap.md"
if [ -f "$ROADMAP_FILE" ]; then
    echo "📝 Updating roadmap.md..."

    # Run roadmap sync to update from state
    if [ -x "$PROJECT_ROOT/commands/roadmap.sh" ]; then
        cd "$PROJECT_ROOT"
        bash commands/roadmap.sh sync
        echo "✅ Roadmap updated with issue #$ISSUE_NUM completion"
    fi
fi

exit 0
