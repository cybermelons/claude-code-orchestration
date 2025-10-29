#!/usr/bin/env python3
"""Task Completion Tracker

Parses git history to determine which tasks have been completed.
Part of Issue #57: Add task decomposition file output to /decompose command

Task completion is tracked via commit messages that reference task IDs:
- Format: "feat: implement T001 - description"
- Example: "feat: implement T001 - create XML schema template"

This provides an immutable audit trail via git history.

Usage:
    from task_completion_tracker import get_task_completion_status

    status = get_task_completion_status()
    # Returns: {"T001": True, "T002": False, ...}
"""

import re
import subprocess
import sys
from typing import Dict, List, Set


def get_git_log(since_ref: str = "main") -> List[str]:
    """
    Get git commit messages.

    Args:
        since_ref: Git ref to limit history (default: "main")
                  Use "main" to get commits in current branch since diverging
                  Use None or "" to get all commits in current branch

    Returns:
        List of commit messages
    """
    try:
        if since_ref:
            cmd = ["git", "log", f"{since_ref}..HEAD", "--pretty=format:%s"]
        else:
            cmd = ["git", "log", "--pretty=format:%s"]

        result = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            check=True
        )
        return result.stdout.strip().split('\n') if result.stdout.strip() else []
    except subprocess.CalledProcessError:
        # No commits yet or git not initialized
        return []


def extract_task_ids_from_commit(commit_message: str) -> Set[str]:
    """
    Extract task IDs from a commit message.

    Looks for patterns like:
    - "implement T001"
    - "T001:"
    - "T001,"
    - "T001 -"
    - "[T001]"

    Args:
        commit_message: Git commit message

    Returns:
        Set of task IDs found in the message
    """
    # Pattern matches T followed by digits, with word boundaries
    # Handles: T001, T002, T123, etc.
    pattern = r'\bT\d{3,}\b'
    matches = re.findall(pattern, commit_message, re.IGNORECASE)
    return set(match.upper() for match in matches)


def get_completed_tasks(since_ref: str = "main") -> Set[str]:
    """
    Get set of completed task IDs from git history.

    Args:
        since_ref: Git ref to limit history (default: "main")

    Returns:
        Set of task IDs that have been referenced in commits
    """
    commits = get_git_log(since_ref)
    completed = set()

    for commit in commits:
        task_ids = extract_task_ids_from_commit(commit)
        completed.update(task_ids)

    return completed


def get_task_completion_status(
    task_ids: List[str],
    since_ref: str = "main"
) -> Dict[str, bool]:
    """
    Get completion status for a list of task IDs.

    Args:
        task_ids: List of task IDs to check (e.g., ["T001", "T002"])
        since_ref: Git ref to limit history (default: "main")

    Returns:
        Dictionary mapping task ID to completion status
        Example: {"T001": True, "T002": False, "T003": True}
    """
    completed = get_completed_tasks(since_ref)

    return {
        task_id: task_id in completed
        for task_id in task_ids
    }


def get_task_completion_stats(task_ids: List[str]) -> Dict:
    """
    Get comprehensive completion statistics.

    Args:
        task_ids: List of all task IDs from tasks.xml

    Returns:
        Dictionary with completion statistics:
        {
            "total": 10,
            "completed": 3,
            "pending": 7,
            "completion_rate": 0.3,
            "completed_tasks": ["T001", "T002", "T003"],
            "pending_tasks": ["T004", "T005", ...],
            "status": {"T001": True, "T002": True, ...}
        }
    """
    status = get_task_completion_status(task_ids)

    completed_tasks = [tid for tid, done in status.items() if done]
    pending_tasks = [tid for tid, done in status.items() if not done]

    total = len(task_ids)
    completed = len(completed_tasks)
    pending = len(pending_tasks)

    return {
        "total": total,
        "completed": completed,
        "pending": pending,
        "completion_rate": completed / total if total > 0 else 0.0,
        "completed_tasks": sorted(completed_tasks),
        "pending_tasks": sorted(pending_tasks),
        "status": status
    }


def main():
    """CLI interface for testing task completion tracker."""
    if len(sys.argv) < 2:
        print("Usage: task_completion_tracker.py <test|check TASK_ID...>")
        print("")
        print("Examples:")
        print("  task_completion_tracker.py test")
        print("  task_completion_tracker.py check T001 T002 T003")
        sys.exit(1)

    command = sys.argv[1]

    if command == "test":
        # Test with sample task IDs
        test_task_ids = [f"T{i:03d}" for i in range(1, 11)]  # T001-T010

        print("🔍 Scanning git history for task completions...")
        print("")

        stats = get_task_completion_stats(test_task_ids)

        print(f"📊 Task Completion Statistics:")
        print(f"   Total tasks: {stats['total']}")
        print(f"   Completed: {stats['completed']}")
        print(f"   Pending: {stats['pending']}")
        print(f"   Completion rate: {stats['completion_rate']:.1%}")
        print("")

        if stats['completed_tasks']:
            print(f"✅ Completed tasks:")
            for task_id in stats['completed_tasks']:
                print(f"   - {task_id}")
            print("")

        if stats['pending_tasks']:
            print(f"⏳ Pending tasks:")
            for task_id in stats['pending_tasks']:
                print(f"   - {task_id}")

    elif command == "check":
        # Check specific task IDs
        task_ids = sys.argv[2:]
        if not task_ids:
            print("Error: Please provide task IDs to check")
            sys.exit(1)

        status = get_task_completion_status(task_ids)

        print("Task completion status:")
        for task_id, completed in status.items():
            status_icon = "✅" if completed else "⏳"
            status_text = "Complete" if completed else "Pending"
            print(f"  {status_icon} {task_id}: {status_text}")

    else:
        print(f"Unknown command: {command}")
        sys.exit(1)


if __name__ == "__main__":
    main()
