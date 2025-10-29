#!/bin/bash
# Fix permission wildcard syntax in settings.json
# Converts Bash permission patterns from space-asterisk to colon-asterisk format
# Issue #106

set -e

SETTINGS_FILE="${1:-settings.json}"

if [ ! -f "$SETTINGS_FILE" ]; then
    echo "Error: File not found: $SETTINGS_FILE"
    exit 1
fi

echo "Fixing permission wildcard syntax in $SETTINGS_FILE..."
echo ""

# Backup if not already done
if [ ! -f "$SETTINGS_FILE.backup" ]; then
    cp "$SETTINGS_FILE" "$SETTINGS_FILE.backup"
    echo "✓ Created backup: $SETTINGS_FILE.backup"
fi

# Count patterns before conversion
BEFORE_COUNT=$(grep -c 'Bash([^)]*\s\*)"' "$SETTINGS_FILE" || true)
echo "Found $BEFORE_COUNT Bash patterns with space-asterisk syntax"
echo ""

# Convert: " *)" to ":*)" in Bash permission entries
# This preserves all other formatting and only affects Bash(...) patterns
sed -i.tmp 's/\(Bash([^)]*\) \*)/\1:*)/g' "$SETTINGS_FILE"
rm -f "$SETTINGS_FILE.tmp"

# Count patterns after conversion
AFTER_COUNT=$(grep -c 'Bash([^)]*:' "$SETTINGS_FILE" || true)

echo "✓ Conversion complete"
echo "  Patterns with colon-asterisk: $AFTER_COUNT"
echo ""

# Validate JSON
if command -v python3 >/dev/null 2>&1; then
    if python3 -c "import json; json.load(open('$SETTINGS_FILE'))" 2>/dev/null; then
        echo "✓ JSON validation passed"
    else
        echo "✗ JSON validation failed - restoring backup"
        cp "$SETTINGS_FILE.backup" "$SETTINGS_FILE"
        exit 1
    fi
else
    echo "⚠ Python3 not available - skipping JSON validation"
fi

echo ""
echo "Summary:"
echo "  Before: $BEFORE_COUNT patterns with ' *)'"
echo "  After: $AFTER_COUNT patterns with ':*)'"
echo ""
echo "To review changes:"
echo "  diff $SETTINGS_FILE.backup $SETTINGS_FILE"
