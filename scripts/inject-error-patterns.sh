#!/usr/bin/env bash
# inject-error-patterns.sh - Shell wrapper for error pattern injection
#
# Usage: inject-error-patterns.sh "keyword1 keyword2 keyword3" [max_patterns]
#
# Returns formatted error patterns for injection into agent prompts

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KEYWORDS="${1:-}"
MAX_PATTERNS="${2:-5}"

# Call Python utility
python3 "${SCRIPT_DIR}/load-error-patterns.py" ${KEYWORDS} --max-patterns "${MAX_PATTERNS}" 2>/dev/null || echo "No error patterns available."
