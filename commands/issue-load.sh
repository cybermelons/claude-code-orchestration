#!/bin/bash

# Issue Load: Initialize or resume issue orchestration for a specific issue
# Usage: issue-load.sh {number}

set -e

# Safety check for orphaned branches (worktree missing but branch exists with commits)
check_orphaned_branch_safety() {
    local branch_name=$1
    local worktree_path=$2

    # Check if branch exists
    if ! git show-ref --verify --quiet "refs/heads/$branch_name"; then
        return 0  # Branch doesn't exist, safe to proceed
    fi

    # Check if worktree directory exists
    if [ -d "$worktree_path" ]; then
        return 0  # Worktree exists, not orphaned
    fi

    # Orphaned branch detected - check for unique commits
    local unique_commits=$(git log main..$branch_name --oneline 2>/dev/null)

    if [ -z "$unique_commits" ]; then
        echo "ℹ️  Branch '$branch_name' has no commits beyond main, safe to clean up"
        return 0  # No unique commits, safe to delete
    fi

    # Branch has unique commits - require user decision
    echo "⚠️  WARNING: Orphaned branch detected!"
    echo ""
    echo "Branch: $branch_name"
    echo "Worktree directory: $worktree_path (MISSING)"
    echo ""
    echo "This branch has commits not in main:"
    echo "$unique_commits"
    echo ""
    echo "Options:"
    echo "  1) Archive branch as '$branch_name-backup' and continue (RECOMMENDED)"
    echo "  2) Keep branch and abort (manual investigation needed)"
    echo "  3) Clean up without archive (⚠️  DATA LOSS RISK)"
    echo ""
    read -p "Choice (1/2/3): " choice

    case $choice in
        1)
            echo ""
            echo "Creating backup branch..."
            git branch "$branch_name-backup" "$branch_name"
            echo "✅ Archived as '$branch_name-backup'"
            echo "   Review later: git log $branch_name-backup"
            echo ""
            return 0
            ;;
        2)
            echo ""
            echo "❌ Keeping branch '$branch_name' - aborting workflow"
            echo "   Investigate manually: git log $branch_name"
            echo "   Worktree path: $worktree_path"
            exit 1
            ;;
        3)
            echo ""
            read -p "⚠️  Type 'DELETE' to confirm data loss: " confirm
            if [ "$confirm" = "DELETE" ]; then
                echo "⚠️  Proceeding with cleanup (commits will be lost)..."
                echo ""
                return 0
            else
                echo "❌ Cleanup cancelled"
                exit 1
            fi
            ;;
        *)
            echo ""
            echo "❌ Invalid choice - aborting for safety"
            exit 1
            ;;
    esac
}

# Handle orphaned worktree (registered in git but directory missing)
handle_orphaned_worktree() {
    local branch_name=$1
    local worktree_path=$2
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local archive_name=$(basename "$worktree_path")-$timestamp

    echo ""
    echo "🔍 Detected orphaned worktree registration"
    echo "   Branch: $branch_name"
    echo "   Expected path: $worktree_path"
    echo "   Status: Directory does not exist"
    echo ""

    # First check if branch has valuable commits
    check_orphaned_branch_safety "$branch_name" "$worktree_path"

    # Clean up git's worktree registration
    echo "Cleaning up git worktree registration..."
    git worktree remove "$worktree_path" --force 2>/dev/null || git worktree prune

    # Delete the branch (user already approved via safety check)
    echo "Removing branch '$branch_name'..."
    git branch -D "$branch_name"

    echo "✅ Orphaned worktree cleaned up successfully"
    echo ""
}

# Require issue number parameter
if [ -z "$1" ]; then
    echo "Error: Issue number required"
    echo "Usage: ~/.claude/commands/issue-load.sh {number}"
    echo "Example: ~/.claude/commands/issue-load.sh 42"
    exit 1
fi

ISSUE_NUMBER="$1"

# Fetch issue data from GitHub
echo "Fetching issue #$ISSUE_NUMBER from GitHub..."
if ! gh issue view "$ISSUE_NUMBER" --json title,body,state > /tmp/issue-$ISSUE_NUMBER.json; then
    echo "Error: Could not fetch issue #$ISSUE_NUMBER. Check if issue exists."
    exit 1
fi

# Extract issue state and validate
ISSUE_STATE=$(jq -r '.state' /tmp/issue-$ISSUE_NUMBER.json)

# Check if issue is closed or merged
if [ "$ISSUE_STATE" = "CLOSED" ] || [ "$ISSUE_STATE" = "MERGED" ]; then
    echo "⚠️  Issue #$ISSUE_NUMBER is $ISSUE_STATE"
    echo ""

    # Extract title for display and slug creation
    ISSUE_TITLE=$(jq -r '.title' /tmp/issue-$ISSUE_NUMBER.json)
    SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-30 | sed 's/-[^-]*$//')
    if [ ${#SLUG} -lt 5 ]; then
        SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-20)
    fi
    WORKTREE_PATH="worktrees/issue-$ISSUE_NUMBER-$SLUG"

    # Check if worktree exists for read-only review
    if git worktree list | grep -q "issue-$ISSUE_NUMBER"; then
        echo "📂 Existing worktree available for read-only review:"
        echo "   cd $WORKTREE_PATH"
        echo ""

        # Show available artifacts
        SPEC_FILE=$(find "$WORKTREE_PATH/docs/specs/" -name "issue-$ISSUE_NUMBER-*.spec.md" 2>/dev/null | head -1)
        if [ -n "$SPEC_FILE" ]; then
            echo "📋 Available artifacts:"
            echo "   - Specification: docs/specs/$(basename "$SPEC_FILE")"
        fi
        if [ -f "$WORKTREE_PATH/.context/session-log.xml" ]; then
            echo "   - Session log: .context/session-log.xml"
        fi
        echo ""
    else
        echo "🔍 No existing worktree found for this closed issue."
        echo ""
    fi

    echo "💡 This issue is closed and cannot be orchestrated."
    echo "   You can review artifacts or create a new issue if needed."
    echo ""
    echo "🧹 To cleanup artifacts (if worktree exists):"
    echo "   ~/.claude/commands/cleanup.sh $ISSUE_NUMBER"

    # Cleanup temp file
    rm -f /tmp/issue-$ISSUE_NUMBER.json
    exit 0
fi

# Extract title and create slug
ISSUE_TITLE=$(jq -r '.title' /tmp/issue-$ISSUE_NUMBER.json)
# Create slug: lowercase, alphanumeric only, compress dashes, truncate to 30 chars at word boundary
SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-30 | sed 's/-[^-]*$//')
# Fallback if slug is too short after word boundary truncation
if [ ${#SLUG} -lt 5 ]; then
    SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/--*/-/g' | sed 's/^-\|-$//g' | cut -c1-20)
fi
WORKTREE_PATH="worktrees/issue-$ISSUE_NUMBER-$SLUG"

# Check if worktree already exists
if git worktree list | grep -q "issue-$ISSUE_NUMBER"; then
    # Worktree is registered - check if directory actually exists
    if [ ! -d "$WORKTREE_PATH" ]; then
        # Orphaned worktree detected
        BRANCH_NAME="issue-$ISSUE_NUMBER-$SLUG"
        handle_orphaned_worktree "$BRANCH_NAME" "$WORKTREE_PATH"
        # After cleanup, fall through to create new worktree
    else
        echo "Resuming existing worktree for issue #$ISSUE_NUMBER"
        cd "$WORKTREE_PATH"

        # Check if .context/session-log.xml exists
        if [ ! -f .context/session-log.xml ]; then
            echo "⚠️  Missing session context - initializing from template..."

            # Create .context directory if it doesn't exist
            mkdir -p .context

            # Initialize session-log.xml from template
            cp ~/.claude/templates/session-log.xml .context/session-log.xml

            # Replace template variables
            sed -i "s/{{ISSUE_NUMBER}}/$ISSUE_NUMBER/g" .context/session-log.xml
            sed -i "s/{{ISSUE_SLUG}}/$SLUG/g" .context/session-log.xml
            sed -i "s/{{INIT_TIMESTAMP}}/$(date -u +"%Y-%m-%dT%H:%M:%SZ")/g" .context/session-log.xml
            sed -i "s|{{WORKTREE_PATH}}|$WORKTREE_PATH|g" .context/session-log.xml

            echo "✅ Initialized session-log.xml for existing worktree"
            echo ""
        fi

        echo "Switched to: $PWD"
        echo "📍 Working directory: $(pwd)"
        echo "Session log: .context/session-log.xml"
        echo ""
        echo "Run: /spec to create or review implementation specification"
        echo ""
        echo "WORKTREE_PATH: $WORKTREE_PATH"

        # Load orchestration behavioral context
        echo ""
        echo "---"
        echo ""
        cat ~/.claude/commands/prime_issue_orchestration.md
        exit 0
    fi
fi

# Create new worktree
echo "Creating new worktree for issue #$ISSUE_NUMBER..."
git worktree add -b "issue-$ISSUE_NUMBER-$SLUG" "$WORKTREE_PATH"
cd "$WORKTREE_PATH"

# Create .context directory (never committed)
mkdir -p .context

# Initialize session-log.xml from template
if [ ! -f .context/session-log.xml ]; then
    cp ~/.claude/templates/session-log.xml .context/session-log.xml

    # Replace template variables
    sed -i "s/{{ISSUE_NUMBER}}/$ISSUE_NUMBER/g" .context/session-log.xml
    sed -i "s/{{ISSUE_SLUG}}/$SLUG/g" .context/session-log.xml
    sed -i "s/{{INIT_TIMESTAMP}}/$(date -u +"%Y-%m-%dT%H:%M:%SZ")/g" .context/session-log.xml
    sed -i "s|{{WORKTREE_PATH}}|$WORKTREE_PATH|g" .context/session-log.xml

    echo "Initialized session-log.xml for issue #$ISSUE_NUMBER"
fi

# Ensure .context is in .gitignore
echo ".context/" >> .gitignore
echo "worktrees/" >> .gitignore

# Load orchestration context and activate Claude as orchestrator
echo ""
echo "✅ Issue #$ISSUE_NUMBER orchestration ready"
echo "📂 Worktree: $WORKTREE_PATH"
echo "📍 Working directory: $(pwd)"
echo "📋 Session log: .context/session-log.xml"
echo ""
echo "🔄 Activating Claude as issue orchestrator..."
echo ""
echo "Claude: You are now the active orchestrator for Issue #$ISSUE_NUMBER"
echo ""
echo "Current session state:"
cd "$WORKTREE_PATH" && ~/.claude/scripts/compute-state.py 2>/dev/null | python3 -c "
import json, sys
try:
    state = json.load(sys.stdin)
    print(f\"  Phase: {state.get('current_phase', 'discussion')}\")
    print(f\"  Spec: {state.get('spec_status', 'none')}\")
    print(f\"  Tasks: {state.get('completion_metrics', {}).get('tasks_completed', 0)} completed, {state.get('completion_metrics', {}).get('tasks_pending', 0)} pending\")
except:
    print('  Phase: discussion (new session)')
    print('  Spec: none')
    print('  Tasks: 0 completed, 0 pending')
"
echo ""
echo "🎯 Next: Claude should assess current state and present phase guidance"
echo ""
echo "WORKTREE_PATH: $WORKTREE_PATH"

# Cleanup temp file
rm -f /tmp/issue-$ISSUE_NUMBER.json

# Load orchestration behavioral context
# This provides Claude with instructions on how to operate as an active orchestrator
# The context is loaded AFTER worktree setup to prevent tool execution during setup
echo ""
echo "---"
echo ""
cat ~/.claude/commands/prime_issue_orchestration.md