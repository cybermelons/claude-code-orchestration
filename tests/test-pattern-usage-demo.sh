#!/usr/bin/env bash
# Demonstration that error patterns are now accessible and usable by agents

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "=== Error Pattern Usage Demonstration ==="
echo
echo "This demonstrates that error patterns are now:"
echo "1. Extracted by compaction (already working)"
echo "2. Loaded by pattern utility (newly implemented)"
echo "3. Injected into agent prompts (newly implemented)"
echo "4. Accessible to agents (newly implemented)"
echo

# Demonstrate pattern loading with different task contexts
echo "Example 1: Loading patterns for spec creation task"
echo "Command: bash scripts/inject-error-patterns.sh 'spec specification validation' 3"
echo
cd "${PROJECT_ROOT}"
bash scripts/inject-error-patterns.sh "spec specification validation" 3
echo

echo "---"
echo
echo "Example 2: Loading patterns for implementation task"
echo "Command: bash scripts/inject-error-patterns.sh 'implementation testing automation' 3"
echo
bash scripts/inject-error-patterns.sh "implementation testing automation" 3
echo

echo "---"
echo
echo "Example 3: Loading patterns for compaction task"
echo "Command: bash scripts/inject-error-patterns.sh 'compaction git cleanup' 3"
echo
bash scripts/inject-error-patterns.sh "compaction git cleanup" 3
echo

echo "---"
echo
echo "Example 4: Agent definition snippet showing pattern injection"
echo
echo "From agents/issue-orchestrator.md:"
echo
grep -A 15 "Template with Error Pattern Injection" agents/issue-orchestrator.md | head -16
echo

echo "=== Demonstration Complete ==="
echo
echo "Before this issue:"
echo "  ❌ Patterns extracted but never used"
echo "  ❌ Agents had no access to organizational learning"
echo "  ❌ Repeated mistakes not prevented"
echo
echo "After this issue:"
echo "  ✅ Patterns loaded and filtered by relevance"
echo "  ✅ Agents receive patterns in prompts"
echo "  ✅ Organizational learning is actionable"
echo
