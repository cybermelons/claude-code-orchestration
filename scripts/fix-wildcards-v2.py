#!/usr/bin/env python3
"""
fix-wildcards-v2.py - Improved wildcard pattern fixer

This version properly handles all edge cases found in the actual settings.json
"""

import json
import re
import sys
from pathlib import Path
from typing import List, Dict, Tuple, Set

def analyze_bash_pattern(pattern: str) -> Tuple[str, str]:
    """Analyze a Bash pattern and determine its category and action.

    Returns: (category, action) where:
        category: "cat1" | "cat2" | "cat3" | "cat4" | "valid"
        action: "remove" | "convert" | "keep"
    """

    # Category 1: Starts with Bash(*
    if re.match(r'^Bash\(\*[\s|>&<;]', pattern):
        return ("cat1", "remove")

    # Category 4: Shell constructs (check before valid patterns)
    if re.match(r'^Bash\((for|while|if|case):', pattern):
        return ("cat4", "remove")

    # Special case: Bash:* patterns (start with Bash:*)
    if pattern.startswith('Bash:*'):
        return ("cat1", "remove")

    # Valid patterns: end with :*) or **) or just )
    if pattern.endswith(':*)') or pattern.endswith('**)') or not '*' in pattern:
        return ("valid", "keep")

    # Category 3: Ends with *) but not :*)
    if pattern.endswith('*)') and not pattern.endswith(':*)'):
        return ("cat3", "convert")

    # Category 2: Has wildcard in middle or invalid position
    if '*' in pattern:
        return ("cat2", "analyze")

    return ("valid", "keep")

def convert_pattern(pattern: str, category: str) -> Tuple[str, str]:
    """Convert invalid pattern to valid one.

    Returns: (new_pattern, action) where action is "converted" or "removed"
    """

    if category == "cat1" or category == "cat4":
        return (pattern, "removed")

    if category == "cat3":
        # Simple: replace *) with :*)
        new = pattern[:-2] + ':*)'
        return (new, "converted")

    if category == "cat2":
        # Complex cases - need special handling

        # Bash:* patterns starting at the beginning (already broken)
        if pattern.startswith('Bash:*'):
            return (pattern, "removed")

        # SSH patterns with quotes and wildcards - these are complex command patterns
        # Examples: Bash(ssh gmktec-k9 ":*"), Bash(ssh:* 'cd:* &&:*')
        if 'ssh' in pattern and (':*' in pattern[5:] or '"' in pattern or "'" in pattern):
            # These are trying to match ssh commands with complex arguments
            # Best to make them simple prefix patterns
            if 'ssh gmktec-k9' in pattern or 'ssh root@gmktec-k9' in pattern:
                # Keep the specific host
                host = 'gmktec-k9' if 'gmktec-k9' in pattern else 'root@gmktec-k9'
                return (f"Bash(ssh {host}:*)", "converted")
            else:
                return ("Bash(ssh:*)", "converted")

        # echo patterns with wildcards in quotes
        if pattern.startswith('Bash(echo') and (':*' in pattern[10:]):
            return ("Bash(echo:*)", "converted")

        # ls patterns with trailing /
        if 'ls -la:*/' in pattern:
            return ("Bash(ls -la:*)", "converted")

        # nohup:* &) - background pattern
        if 'nohup:* &)' in pattern:
            return ("Bash(nohup:*)", "converted")

        # Bash:* | jq patterns (piping)
        if pattern.startswith('Bash:*'):
            return (pattern, "removed")

        # Default: try to extract prefix
        match = re.match(r'Bash\(([^*:]+)', pattern)
        if match:
            prefix = match.group(1).strip()
            return (f"Bash({prefix}:*)", "converted")

        return (pattern, "removed")

    return (pattern, "removed")

def process_settings(settings_file: Path, dry_run: bool = False) -> Dict:
    """Process settings file and fix invalid patterns"""

    # Backup
    backup_file = settings_file.with_suffix(settings_file.suffix + '.backup.v2')
    import shutil
    shutil.copy(settings_file, backup_file)

    with open(settings_file, 'r') as f:
        data = json.load(f)

    allow_patterns = data['permissions']['allow']

    stats = {
        'total_analyzed': 0,
        'valid': 0,
        'cat1': 0,
        'cat2': 0,
        'cat3': 0,
        'cat4': 0,
        'removed': [],
        'converted': [],
    }

    # Track which patterns to remove and which to convert
    to_remove = []
    to_convert = {}  # old -> new

    for pattern in allow_patterns:
        if not pattern.startswith('Bash'):
            continue

        stats['total_analyzed'] += 1
        category, action = analyze_bash_pattern(pattern)

        if category == "valid":
            stats['valid'] += 1
            continue

        if category == "cat1":
            stats['cat1'] += 1
        elif category == "cat2":
            stats['cat2'] += 1
        elif category == "cat3":
            stats['cat3'] += 1
        elif category == "cat4":
            stats['cat4'] += 1

        new_pattern, result = convert_pattern(pattern, category)

        if result == "removed":
            to_remove.append(pattern)
            stats['removed'].append(pattern)
        elif result == "converted":
            to_convert[pattern] = new_pattern
            stats['converted'].append((pattern, new_pattern))

    if dry_run:
        return stats

    # Apply changes
    new_allow = []
    seen = set()

    for pattern in allow_patterns:
        if pattern in to_remove:
            continue

        if pattern in to_convert:
            new_pattern = to_convert[pattern]
            # Avoid duplicates
            if new_pattern not in seen:
                new_allow.append(new_pattern)
                seen.add(new_pattern)
        else:
            if pattern not in seen:
                new_allow.append(pattern)
                seen.add(pattern)

    data['permissions']['allow'] = new_allow

    # Write back
    with open(settings_file, 'w') as f:
        json.dump(data, f, indent=2)

    # Validate
    with open(settings_file, 'r') as f:
        json.load(f)

    return stats

def main():
    settings_file = Path(sys.argv[1] if len(sys.argv) > 1 else 'settings.json')

    if not settings_file.exists():
        print(f"Error: {settings_file} not found")
        sys.exit(1)

    print("=== Wildcard Pattern Fixer v2 ===")
    print(f"File: {settings_file}\n")

    stats = process_settings(settings_file, dry_run=False)

    print(f"Total Bash patterns analyzed: {stats['total_analyzed']}")
    print(f"  Valid patterns: {stats['valid']}")
    print(f"  Category 1 (starts with *): {stats['cat1']}")
    print(f"  Category 2 (wildcard in middle): {stats['cat2']}")
    print(f"  Category 3 (suffix missing colon): {stats['cat3']}")
    print(f"  Category 4 (shell constructs): {stats['cat4']}")
    print()
    print(f"Actions taken:")
    print(f"  Removed: {len(stats['removed'])} patterns")
    print(f"  Converted: {len(stats['converted'])} patterns")
    print()

    # Show removed patterns
    if stats['removed']:
        print("REMOVED PATTERNS:")
        for p in stats['removed'][:15]:
            print(f"  - {p}")
        if len(stats['removed']) > 15:
            print(f"  ... and {len(stats['removed']) - 15} more\n")

    # Show conversions
    if stats['converted']:
        print("\nCONVERTED PATTERNS:")
        for old, new in stats['converted'][:15]:
            print(f"  {old}")
            print(f"    → {new}")
        if len(stats['converted']) > 15:
            print(f"  ... and {len(stats['converted']) - 15} more\n")

    # Generate report
    report_file = Path('wildcard-fix-report-v2.txt')
    with open(report_file, 'w') as f:
        f.write("=== Wildcard Fix Report (v2) ===\n\n")
        f.write(f"Total fixed: {len(stats['removed']) + len(stats['converted'])}\n\n")

        f.write("REMOVED PATTERNS:\n")
        for p in stats['removed']:
            f.write(f"  - {p}\n")

        f.write("\n\nCONVERTED PATTERNS:\n")
        for old, new in stats['converted']:
            f.write(f"  {old}\n    → {new}\n")

    print(f"\n✓ Report saved to: {report_file}")
    print(f"✓ Backup saved to: {settings_file}.backup.v2")
    print(f"✓ JSON validation passed")

if __name__ == '__main__':
    main()
