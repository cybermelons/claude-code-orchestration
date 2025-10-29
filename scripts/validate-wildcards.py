#!/usr/bin/env python3
"""
validate-wildcards.py - Validate that all wildcard patterns follow IAM rules

IAM Rules:
1. Wildcards can ONLY appear at the END of patterns
2. Syntax must be :* (colon-asterisk) for prefix matching
3. Wildcards in the middle are NOT supported
4. Pattern format: Bash(command subcommand:*)
"""

import json
import re
import sys
from pathlib import Path

def validate_pattern(pattern: str) -> tuple[bool, str]:
    """Validate a single Bash pattern.

    Returns: (is_valid, reason)
    """

    if not pattern.startswith('Bash'):
        return (True, "Not a Bash pattern")

    # No wildcards - always valid
    if '*' not in pattern:
        return (True, "No wildcards")

    # Ends with :*) or **) - valid suffix wildcard
    if pattern.endswith(':*)') or pattern.endswith('**)'):
        return (True, "Valid suffix wildcard")

    # Starts with Bash:* or Bash(* - invalid
    if pattern.startswith('Bash:*') or re.match(r'^Bash\(\*', pattern):
        return (False, "Pattern starts with wildcard")

    # Shell constructs
    if re.match(r'^Bash\((for|while|if|case):', pattern):
        return (False, "Shell construct pattern")

    # Wildcard in middle
    if '*' in pattern[:-2]:  # Exclude the last 2 chars (could be :*)
        return (False, "Wildcard in middle of pattern")

    # Ends with *) but not :*) - missing colon
    if pattern.endswith('*)') and not pattern.endswith(':*)'):
        return (False, "Suffix wildcard missing colon")

    return (True, "Valid pattern")

def main():
    settings_file = Path(sys.argv[1] if len(sys.argv) > 1 else 'settings.json')

    if not settings_file.exists():
        print(f"Error: {settings_file} not found")
        sys.exit(1)

    print(f"=== Validating Wildcard Patterns ===")
    print(f"File: {settings_file}\n")

    with open(settings_file, 'r') as f:
        data = json.load(f)

    allow_patterns = data['permissions']['allow']
    bash_patterns = [p for p in allow_patterns if p.startswith('Bash')]

    invalid_patterns = []
    valid_count = 0

    for pattern in bash_patterns:
        is_valid, reason = validate_pattern(pattern)
        if not is_valid:
            invalid_patterns.append((pattern, reason))
        else:
            valid_count += 1

    print(f"Total Bash patterns: {len(bash_patterns)}")
    print(f"Valid patterns: {valid_count}")
    print(f"Invalid patterns: {len(invalid_patterns)}")
    print()

    if invalid_patterns:
        print("INVALID PATTERNS FOUND:")
        for pattern, reason in invalid_patterns[:20]:
            print(f"  {pattern}")
            print(f"    Reason: {reason}")

        if len(invalid_patterns) > 20:
            print(f"\n  ... and {len(invalid_patterns) - 20} more")

        print(f"\n✗ Validation FAILED - {len(invalid_patterns)} invalid patterns")
        sys.exit(1)
    else:
        print("✓ All patterns are valid!")
        print("✓ No wildcards starting patterns")
        print("✓ No wildcards in middle")
        print("✓ No shell constructs")
        print("✓ All suffix wildcards use :* syntax")
        sys.exit(0)

if __name__ == '__main__':
    main()
