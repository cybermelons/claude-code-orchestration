#!/bin/bash

# Post-Agent Hook: Execute after Task tool use
# Updates session-log.xml with completion status (only in orchestration context)

set -e

# Enhanced worktree detection - handle both issue-* and iss-* patterns
if [[ "$PWD" == */worktrees/issue-* ]] || [[ "$PWD" == */worktrees/iss-* ]]; then
    WORKTREE_PATH="$PWD"
    SESSION_LOG="${WORKTREE_PATH}/.context/session-log.xml"
else
    # Find most recent worktree by session timestamp
    RECENT_SESSION=$(find ~/.claude/worktrees -name session-log.xml \
        -exec stat -c '%Y %n' {} \; 2>/dev/null | sort -rn | head -1)

    if [ -n "$RECENT_SESSION" ]; then
        SESSION_LOG=$(echo "$RECENT_SESSION" | cut -d' ' -f2)
        WORKTREE_PATH=$(dirname "$(dirname "$SESSION_LOG")")
    else
        # No active worktrees found
        exit 0
    fi
fi

# Exit early if session log doesn't exist
if [ ! -f "$SESSION_LOG" ]; then
    exit 0
fi

# Read JSON input from Claude Code hook
HOOK_INPUT=$(cat)

# Extract result information from JSON
AGENT_RESULT=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    result = data.get('result', {})
    # Check if result indicates success/failure
    content = result.get('content', '')
    if 'error' in content.lower() or 'failed' in content.lower():
        print('failed')
    else:
        print('completed')
except:
    print('completed')
")

# Find most recent task (highest timestamp)
TASK_ID=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('$SESSION_LOG')
    root = tree.getroot()
    tasks = root.find('tasks')
    if tasks is not None:
        task_list = tasks.findall('task[@status=\"assigned\"]')
        if task_list:
            # Get most recent task by ID (timestamp-based)
            latest_task = max(task_list, key=lambda t: t.get('id', ''))
            print(latest_task.get('id', ''))
        else:
            print('none')
    else:
        print('none')
except:
    print('none')
")

if [ "$TASK_ID" != "none" ]; then
    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    # Get latest commit hash
    COMMIT_HASH=$(git rev-parse HEAD 2>/dev/null || echo "none")

    # Update session-log.xml with completion
    python3 -c "
import xml.etree.ElementTree as ET

tree = ET.parse('$SESSION_LOG')
root = tree.getroot()

# Find task by ID
tasks = root.find('tasks')
if tasks is not None:
    task = tasks.find('task[@id=\"$TASK_ID\"]')
    if task is not None:
        # Update task status
        task.set('status', '$AGENT_RESULT')
        if '$COMMIT_HASH' != 'none':
            task.set('commit', '$COMMIT_HASH')

        # Add completion element
        complete_elem = ET.SubElement(task, 'complete')
        complete_elem.set('ts', '$TIMESTAMP')
        complete_elem.text = 'Task $AGENT_RESULT'

        tree.write('$SESSION_LOG', xml_declaration=True, encoding='UTF-8')
        print(f'✅ Task $TASK_ID marked as $AGENT_RESULT')
"
fi