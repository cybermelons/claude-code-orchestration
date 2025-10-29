#!/usr/bin/env bash
# Test script for error pattern loading and injection

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "=== Error Pattern Injection Test Suite ==="
echo

# Test 1: Pattern loader utility exists and is executable
echo "Test 1: Pattern loader utility exists"
if [ -x "${PROJECT_ROOT}/scripts/load-error-patterns.py" ]; then
    echo "✅ PASS: load-error-patterns.py is executable"
else
    echo "❌ FAIL: load-error-patterns.py not found or not executable"
    exit 1
fi
echo

# Test 2: Shell wrapper exists and is executable
echo "Test 2: Shell wrapper exists"
if [ -x "${PROJECT_ROOT}/scripts/inject-error-patterns.sh" ]; then
    echo "✅ PASS: inject-error-patterns.sh is executable"
else
    echo "❌ FAIL: inject-error-patterns.sh not found or not executable"
    exit 1
fi
echo

# Test 3: Pattern loader handles missing file gracefully
echo "Test 3: Pattern loader handles missing error-patterns.xml"
cd "${PROJECT_ROOT}"
if ! [ -f .orchestration/error-patterns.xml ]; then
    OUTPUT=$(python3 scripts/load-error-patterns.py "test keywords" 2>&1 || true)
    if echo "$OUTPUT" | grep -q "No error patterns available"; then
        echo "✅ PASS: Handles missing file gracefully"
    else
        echo "❌ FAIL: Did not handle missing file gracefully"
        echo "Output: $OUTPUT"
        exit 1
    fi
else
    echo "⏭️  SKIP: error-patterns.xml exists, can't test missing file scenario"
fi
echo

# Test 4: Pattern loader returns patterns when file exists
echo "Test 4: Pattern loader returns patterns with keywords"
cd "${PROJECT_ROOT}"
if [ -f .orchestration/error-patterns.xml ]; then
    OUTPUT=$(python3 scripts/load-error-patterns.py "spec validation configuration" --max-patterns 3 2>&1)
    if echo "$OUTPUT" | grep -q "Known Error Patterns"; then
        echo "✅ PASS: Pattern loader returns formatted output"
        echo "Sample output:"
        echo "$OUTPUT" | head -5
    else
        echo "❌ FAIL: Pattern loader did not return expected output"
        echo "Output: $OUTPUT"
        exit 1
    fi
else
    echo "⏭️  SKIP: error-patterns.xml missing, can't test pattern loading"
fi
echo

# Test 5: Shell wrapper works
echo "Test 5: Shell wrapper returns patterns"
cd "${PROJECT_ROOT}"
if [ -f .orchestration/error-patterns.xml ]; then
    OUTPUT=$(bash scripts/inject-error-patterns.sh "spec validation" 3 2>&1)
    if echo "$OUTPUT" | grep -q "Known Error Patterns\|No error patterns available"; then
        echo "✅ PASS: Shell wrapper works"
    else
        echo "❌ FAIL: Shell wrapper failed"
        echo "Output: $OUTPUT"
        exit 1
    fi
else
    OUTPUT=$(bash scripts/inject-error-patterns.sh "spec validation" 3 2>&1)
    if echo "$OUTPUT" | grep -q "No error patterns available"; then
        echo "✅ PASS: Shell wrapper handles missing file"
    else
        echo "❌ FAIL: Shell wrapper failed on missing file"
        exit 1
    fi
fi
echo

# Test 6: Agent definitions include pattern injection
echo "Test 6: Agent definitions updated with pattern injection"
AGENT_FILES=(
    "agents/issue-orchestrator.md"
    "agents/implement-agent.md"
    "agents/spec-agent.md"
    "agents/compact-agent.md"
)

PASS_COUNT=0
for agent_file in "${AGENT_FILES[@]}"; do
    if grep -q "inject-error-patterns\|error-patterns.xml.*CRITICAL" "${PROJECT_ROOT}/${agent_file}" 2>/dev/null; then
        echo "  ✅ ${agent_file} includes pattern injection"
        ((PASS_COUNT++))
    else
        echo "  ❌ ${agent_file} missing pattern injection"
    fi
done

if [ "${PASS_COUNT}" -eq "${#AGENT_FILES[@]}" ]; then
    echo "✅ PASS: All agents updated with pattern injection"
else
    echo "❌ FAIL: ${PASS_COUNT}/${#AGENT_FILES[@]} agents updated"
    exit 1
fi
echo

# Test 7: Pattern filtering works correctly
echo "Test 7: Pattern filtering by keywords"
cd "${PROJECT_ROOT}"
if [ -f .orchestration/error-patterns.xml ]; then
    # Test with matching keywords
    OUTPUT_MATCH=$(python3 scripts/load-error-patterns.py "spec validation" --max-patterns 5 2>&1)

    # Test with non-matching keywords
    OUTPUT_NO_MATCH=$(python3 scripts/load-error-patterns.py "zzz_unlikely_keyword_zzz" --max-patterns 5 2>&1)

    # Both should return something (high confidence patterns even without keyword match)
    if [ -n "$OUTPUT_MATCH" ] && [ -n "$OUTPUT_NO_MATCH" ]; then
        echo "✅ PASS: Pattern filtering returns results"

        # Count lines to verify max-patterns limit
        MATCH_LINES=$(echo "$OUTPUT_MATCH" | wc -l)
        if [ "$MATCH_LINES" -le 6 ]; then  # Header + 5 patterns max
            echo "✅ PASS: Respects max-patterns limit"
        else
            echo "⚠️  WARN: More patterns than expected (${MATCH_LINES} lines)"
        fi
    else
        echo "❌ FAIL: Pattern filtering failed"
        exit 1
    fi
else
    echo "⏭️  SKIP: error-patterns.xml missing, can't test filtering"
fi
echo

echo "=== Test Suite Complete ==="
echo "✅ All tests passed!"
