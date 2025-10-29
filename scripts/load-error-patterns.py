#!/usr/bin/env python3
"""
Error Pattern Loader Utility

Loads and filters error patterns from .orchestration/error-patterns.xml
for injection into agent prompts.

Usage:
    python3 scripts/load-error-patterns.py "keyword1 keyword2" [--max-patterns 5]

Returns:
    Formatted error patterns suitable for prompt injection
"""

import xml.etree.ElementTree as ET
import sys
from pathlib import Path
from typing import List, Dict, Optional
from datetime import datetime
import argparse


def load_error_patterns_file(patterns_path: Path) -> Optional[ET.Element]:
    """Load error patterns XML file."""
    if not patterns_path.exists():
        return None

    try:
        tree = ET.parse(patterns_path)
        return tree.getroot()
    except ET.ParseError as e:
        print(f"Warning: Failed to parse error-patterns.xml: {e}", file=sys.stderr)
        return None


def calculate_relevance_score(pattern: ET.Element, task_keywords: List[str]) -> float:
    """
    Calculate relevance score for a pattern based on task keywords.

    Scoring factors:
    - Keyword overlap: 10 points per matching keyword
    - Confidence: high=5, medium=3, low=1
    - Recency: patterns from recent issues score higher
    - Occurrences: patterns seen multiple times score higher
    """
    score = 0.0

    # Keyword overlap scoring
    pattern_keywords = pattern.find('keywords')
    if pattern_keywords is not None and pattern_keywords.text:
        pattern_kw_set = set(kw.strip().lower() for kw in pattern_keywords.text.split(','))
        task_kw_set = set(kw.strip().lower() for kw in task_keywords)
        overlap = pattern_kw_set & task_kw_set
        score += len(overlap) * 10

    # Confidence scoring
    confidence = pattern.get('confidence', 'medium')
    confidence_scores = {'high': 5, 'medium': 3, 'low': 1}
    score += confidence_scores.get(confidence, 1)

    # Occurrence frequency (patterns seen multiple times are likely important)
    occurrences = int(pattern.get('occurrences', '1'))
    score += min(occurrences, 5)  # Cap at 5 to avoid dominating score

    # Recency scoring (favor patterns from recent issues)
    # Extract issue number from last-seen or pattern ID
    last_seen = pattern.get('last-seen', '')
    if last_seen:
        try:
            # Higher issue numbers = more recent (simple heuristic)
            issue_num = int(last_seen.split('-')[1]) if 'issue-' in last_seen else 0
            # Normalize to 0-10 range (assuming issues < 1000)
            score += min(issue_num / 100, 10)
        except (ValueError, IndexError):
            pass

    return score


def filter_patterns(
    root: ET.Element,
    task_keywords: List[str],
    max_patterns: int = 5,
    min_confidence: str = 'low'
) -> List[ET.Element]:
    """
    Filter and rank error patterns by relevance to task.

    Args:
        root: Root element of error-patterns.xml
        task_keywords: Keywords describing the task
        max_patterns: Maximum number of patterns to return
        min_confidence: Minimum confidence level (low, medium, high)

    Returns:
        List of top N most relevant pattern elements
    """
    confidence_levels = {'low': 1, 'medium': 2, 'high': 3}
    min_level = confidence_levels.get(min_confidence, 1)

    # Filter by minimum confidence
    patterns = [
        p for p in root.findall('pattern')
        if confidence_levels.get(p.get('confidence', 'medium'), 2) >= min_level
    ]

    # Score and sort patterns
    scored_patterns = [
        (calculate_relevance_score(p, task_keywords), p)
        for p in patterns
    ]
    scored_patterns.sort(reverse=True, key=lambda x: x[0])

    # Return top N patterns
    return [p for score, p in scored_patterns[:max_patterns]]


def format_pattern_for_injection(pattern: ET.Element) -> str:
    """
    Format a single pattern for injection into agent prompt.

    Format: [ID] Context → Failure → Solution
    """
    pattern_id = pattern.get('id', 'unknown')
    context = pattern.find('context')
    failure = pattern.find('failure')
    solution = pattern.find('solution')
    confidence = pattern.get('confidence', 'medium')

    context_text = context.text.strip() if context is not None and context.text else 'N/A'
    failure_text = failure.text.strip() if failure is not None and failure.text else 'N/A'
    solution_text = solution.text.strip() if solution is not None and solution.text else 'N/A'

    # Truncate long texts to avoid context bloat
    max_length = 200
    if len(context_text) > max_length:
        context_text = context_text[:max_length] + '...'
    if len(failure_text) > max_length:
        failure_text = failure_text[:max_length] + '...'
    if len(solution_text) > max_length:
        solution_text = solution_text[:max_length] + '...'

    return f"[{pattern_id}] ({confidence}) {context_text} → {failure_text} → {solution_text}"


def format_patterns_for_prompt(patterns: List[ET.Element]) -> str:
    """
    Format all patterns for injection into agent prompt.

    Returns formatted string ready for prompt injection.
    """
    if not patterns:
        return "No relevant error patterns found."

    lines = ["Known Error Patterns (avoid these mistakes):"]
    for i, pattern in enumerate(patterns, 1):
        lines.append(f"{i}. {format_pattern_for_injection(pattern)}")

    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(
        description='Load and filter error patterns for agent prompt injection'
    )
    parser.add_argument(
        'keywords',
        nargs='*',
        help='Task keywords for pattern filtering (space-separated)'
    )
    parser.add_argument(
        '--max-patterns',
        type=int,
        default=5,
        help='Maximum number of patterns to return (default: 5)'
    )
    parser.add_argument(
        '--min-confidence',
        choices=['low', 'medium', 'high'],
        default='medium',
        help='Minimum pattern confidence level (default: medium)'
    )
    parser.add_argument(
        '--patterns-file',
        type=Path,
        default=Path('.orchestration/error-patterns.xml'),
        help='Path to error-patterns.xml (default: .orchestration/error-patterns.xml)'
    )

    args = parser.parse_args()

    # Load patterns file
    root = load_error_patterns_file(args.patterns_file)
    if root is None:
        print("No error patterns available (file missing or invalid).", file=sys.stderr)
        sys.exit(0)  # Not a failure - just no patterns yet

    # Parse keywords from arguments
    task_keywords = args.keywords if args.keywords else []

    # Filter patterns
    relevant_patterns = filter_patterns(
        root,
        task_keywords,
        max_patterns=args.max_patterns,
        min_confidence=args.min_confidence
    )

    # Format for output
    output = format_patterns_for_prompt(relevant_patterns)
    print(output)


if __name__ == '__main__':
    main()
