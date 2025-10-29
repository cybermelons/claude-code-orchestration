#!/bin/bash
# Validate Spec Locations
# Ensures all specs follow the docs/specs/issue-XXX-{slug}.spec.md pattern
# Created: Issue #97

set -e

echo "🔍 Validating spec locations..."
echo ""

ERRORS=0
WARNINGS=0

# Check all worktrees
if [ -d "worktrees" ]; then
    for worktree in worktrees/issue-*; do
        if [ -d "$worktree" ]; then
            ISSUE_NUM=$(basename "$worktree" | grep -o 'issue-[0-9]*' | cut -d'-' -f2)

            # Check for correct location
            if ! ls "$worktree/docs/specs/issue-$ISSUE_NUM-"*.spec.md 1> /dev/null 2>&1; then
                echo "⚠️  WARNING: $worktree missing spec in docs/specs/"
                WARNINGS=$((WARNINGS + 1))
            fi
        fi
    done
fi

# Summary
echo ""
echo "═══════════════════════════════════════"
if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo "✅ All specs in correct location"
    echo "   Pattern: docs/specs/issue-XXX-{slug}.spec.md"
    exit 0
elif [ $ERRORS -eq 0 ]; then
    echo "✅ No blocking errors"
    echo "⚠️  $WARNINGS warning(s) found"
    exit 0
else
    echo "❌ $ERRORS error(s) found"
    [ $WARNINGS -gt 0 ] && echo "⚠️  $WARNINGS warning(s) found"
    echo ""
    echo "Specs must follow: docs/specs/issue-XXX-{slug}.spec.md"
    echo "See Issue #97 for details"
    exit 1
fi
