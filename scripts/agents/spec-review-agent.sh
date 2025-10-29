#!/bin/bash
# Spec Review Agent
# Displays existing specification and provides review interface

set -e

# Parse flags
SECTION="full"  # default
FORMAT="text"   # default
while [[ $# -gt 0 ]]; do
    case $1 in
        --section=*)
            SECTION="${1#*=}"
            shift
            ;;
        --section)
            SECTION="$2"
            shift 2
            ;;
        --format=*)
            FORMAT="${1#*=}"
            shift
            ;;
        --format)
            FORMAT="$2"
            shift 2
            ;;
        *)
            # Unknown flag, ignore for now
            shift
            ;;
    esac
done

# Validate and normalize format
if [[ "$FORMAT" != "text" && "$FORMAT" != "xml" ]]; then
    echo "Warning: Invalid format '$FORMAT', defaulting to 'text'" >&2
    FORMAT="text"
fi

# Detect script location (works from worktree or ~/.claude)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source spec-sync utilities
source "$SCRIPT_DIR/../lib/spec-sync.sh"

# Source spec-parser library
source "$SCRIPT_DIR/../lib/spec-parser.sh"

# Source spec-xml-generator library
source "$SCRIPT_DIR/../lib/spec-xml-generator.sh"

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

echo "Reviewing existing specification for issue #$ISSUE_NUMBER"
echo ""

if [ "$FORMAT" = "xml" ]; then
    # Generate XML summary
    # Pass session log path via environment variable for the Python script
    export SESSION_LOG=".context/session-log.xml"
    generate_xml_summary "$SPEC_PATH"
else
    # Original text/markdown output
    echo "=== Current Specification ==="
    extract_section "$SPEC_PATH" "$SECTION"

    # Show detailed status only for full section view in text mode
    if [ "$SECTION" = "full" ]; then
    echo ""
    echo "=== Spec Status ==="

    # Get spec status and sync time using utilities
    SPEC_STATUS=$(get_spec_status)
    LAST_SYNC=$(get_last_sync)

    echo "Status: $SPEC_STATUS"
    echo "Last sync: $LAST_SYNC"

    # Check file details
    if [ -f "$SPEC_PATH" ]; then
        SPEC_SIZE=$(wc -c < "$SPEC_PATH")
        echo "File size: $SPEC_SIZE bytes"
        echo "Location: $SPEC_PATH"

        # Count unresolved DEBATE markers
        DEBATE_COUNT=$(grep -c "🤔 DEBATE:" "$SPEC_PATH" || echo "0")
        if [ "$DEBATE_COUNT" -gt 0 ]; then
            echo "⚠️  Found $DEBATE_COUNT unresolved DEBATE markers"
            echo "   Run: grep -n '🤔 DEBATE:' '$SPEC_PATH'"
        fi

        # Count acceptance criteria
        AC_COUNT=$(grep -c "^- \[ \]" "$SPEC_PATH" || echo "0")
        echo "Acceptance criteria: $AC_COUNT items"
    fi

    echo ""
    echo "=== Available Actions ==="
    echo ""
    echo "📝 Edit manually:"
    echo "   vim '$SPEC_PATH'"
    echo "   # or use your preferred editor"
    echo ""
    echo "🔄 Re-sync with GitHub (overwrites local changes):"
    echo "   rm '$SPEC_PATH' && ~/.claude/scripts/spec.sh"
    echo ""
    echo "✅ Mark spec as finalized:"
    echo "   ~/.claude/scripts/finalize-spec.sh"
    echo ""
    echo "🔍 Validate against implementation:"
    echo "   # (requires spec-sync-validator agent - run from orchestrator)"
    echo "   # spec-sync-validator will compare spec vs actual code"
    echo ""
    echo "📋 Show DEBATE markers only:"
    echo "   grep -A 5 '🤔 DEBATE:' '$SPEC_PATH'"
    fi
fi
