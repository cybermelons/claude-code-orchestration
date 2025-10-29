#!/bin/bash

# Pre-Agent Hook: Execute before Task tool use
# Updates session-log.xml with task assignment (only in orchestration context)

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

# Extract subagent_type and description from JSON
AGENT_NAME=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    tool_input = data.get('tool_input', {})
    print(tool_input.get('subagent_type', 'unknown'))
except Exception as e:
    print('unknown')
")

TASK_DESCRIPTION=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    tool_input = data.get('tool_input', {})
    print(tool_input.get('description', tool_input.get('prompt', 'Task execution')))
except:
    print('Task execution')
")

# Generate task ID
TASK_ID="T$(date +%s)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Update session-log.xml with task assignment
python3 -c "
import xml.etree.ElementTree as ET

tree = ET.parse('$SESSION_LOG')
root = tree.getroot()

# Find or create tasks element
tasks = root.find('tasks')
if tasks is None:
    tasks = ET.SubElement(root, 'tasks')

# Create new task element
task = ET.SubElement(tasks, 'task')
task.set('id', '$TASK_ID')
task.set('agent', '$AGENT_NAME')
task.set('status', 'assigned')

# Add assignment element
assign_elem = ET.SubElement(task, 'assign')
assign_elem.set('ts', '$TIMESTAMP')
assign_elem.text = '''$TASK_DESCRIPTION'''

tree.write('$SESSION_LOG', xml_declaration=True, encoding='UTF-8')
print(f'✅ Task $TASK_ID assigned to $AGENT_NAME')
"