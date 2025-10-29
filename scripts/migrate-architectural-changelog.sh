#!/bin/bash
# Migration Script: Extract Architectural Patterns from Historical Learning Files
# Created: Issue #94
# Purpose: Mine existing .orchestration/organizational-learning-*.md files for patterns

set -e

echo "🔍 Mining historical organizational learning for architectural patterns..."
echo ""

CHANGELOG_PATH=".orchestration/ARCHITECTURAL-CHANGELOG.md"
TEMP_ENTRIES=$(mktemp)

# Check if ARCHITECTURAL-CHANGELOG.md exists
if [ ! -f "$CHANGELOG_PATH" ]; then
    echo "❌ ERROR: $CHANGELOG_PATH not found"
    echo "   Run this script from repository root with ARCHITECTURAL-CHANGELOG.md present"
    exit 1
fi

# Find all organizational learning files
LEARNING_FILES=$(find .orchestration -name "organizational-learning-*.md" 2>/dev/null | sort -V)

if [ -z "$LEARNING_FILES" ]; then
    echo "⚠️  No organizational-learning-*.md files found"
    exit 0
fi

echo "Found $(echo "$LEARNING_FILES" | wc -l | tr -d ' ') organizational learning files"
echo ""

# Extract patterns from each file
for file in $LEARNING_FILES; do
    ISSUE_NUM=$(echo "$file" | grep -o '[0-9]\+' | head -1)

    echo "Analyzing: $file (Issue #$ISSUE_NUM)"

    # Check if already in changelog
    if grep -q "Issue #$ISSUE_NUM" "$CHANGELOG_PATH"; then
        echo "  ✓ Already in ARCHITECTURAL-CHANGELOG.md"
        continue
    fi

    # Look for patterns that indicate architectural significance
    # Keywords: "breaking", "deprecated", "critical", "architectural", "pattern"
    SIGNIFICANT=$(grep -iE "breaking|deprecated|critical pattern|architectural decision" "$file" 2>/dev/null || echo "")

    if [ -n "$SIGNIFICANT" ]; then
        echo "  📋 Found significant patterns - needs manual review"
        echo ""
        echo "Issue #$ISSUE_NUM - Potential Architectural Patterns:" >> "$TEMP_ENTRIES"
        echo "File: $file" >> "$TEMP_ENTRIES"
        echo "Excerpt:" >> "$TEMP_ENTRIES"
        echo "$SIGNIFICANT" | head -5 >> "$TEMP_ENTRIES"
        echo "" >> "$TEMP_ENTRIES"
        echo "---" >> "$TEMP_ENTRIES"
        echo "" >> "$TEMP_ENTRIES"
    else
        echo "  ○ No obvious architectural patterns detected"
    fi
done

echo ""
echo "═══════════════════════════════════════"

# Show results
if [ -s "$TEMP_ENTRIES" ]; then
    echo "📝 Potential entries for manual review:"
    echo ""
    cat "$TEMP_ENTRIES"
    echo ""
    echo "Next steps:"
    echo "1. Review potential entries above"
    echo "2. Extract key patterns manually"
    echo "3. Add to ARCHITECTURAL-CHANGELOG.md following the format template"
    echo "4. Focus on:"
    echo "   - Breaking changes (deprecated → new patterns)"
    echo "   - Critical patterns that must be followed"
    echo "   - Architectural decisions with project-wide impact"
    echo ""
    echo "Potential entries saved to: $TEMP_ENTRIES"
else
    echo "✅ No new architectural patterns detected in historical files"
    echo "   All significant patterns appear to be documented"
    rm "$TEMP_ENTRIES"
fi

echo ""
echo "Migration analysis complete"
