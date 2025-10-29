#!/bin/bash

# Log Orchestrator Action Hook: Record direct tool usage by orchestrator
# Captures Write, Edit, MultiEdit, and Bash operations for visibility and audit

set -e

# Detect worktree context (only log in orchestration sessions)
if [[ "$PWD" == */worktrees/issue-* ]] || [[ "$PWD" == */worktrees/iss-* ]]; then
    WORKTREE_PATH="$PWD"
    ACTION_LOG="${WORKTREE_PATH}/.context/orchestrator-actions.xml"
    SESSION_LOG="${WORKTREE_PATH}/.context/session-log.xml"
else
    # Not in orchestration context, exit silently
    exit 0
fi

# Exit early if action log doesn't exist
if [ ! -f "$ACTION_LOG" ]; then
    # Try to initialize if session log exists
    if [ -f "$SESSION_LOG" ]; then
        cat > "$ACTION_LOG" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<orchestrator-actions>
  <!-- Orchestrator action log for phase enforcement tracking -->
</orchestrator-actions>
EOF
    else
        exit 0
    fi
fi

# Read JSON input from Claude Code hook
HOOK_INPUT=$(cat)

# Extract tool name and parameters
TOOL_NAME=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    print(data.get('tool_name', 'unknown'))
except:
    print('unknown')
")

# Extract file path for file operations
FILE_PATH=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    tool_input = data.get('tool_input', {})
    # Try different possible file path fields
    path = tool_input.get('file_path') or tool_input.get('path') or tool_input.get('command', '')
    print(path)
except:
    print('')
")

# Get current phase from session-log.xml
CURRENT_PHASE=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('$SESSION_LOG')
    root = tree.getroot()
    phases = root.find('phases')
    if phases:
        for phase in reversed(phases.findall('phase')):
            status = phase.get('status', '')
            if status == 'in_progress':
                print(phase.get('name', 'unknown'))
                break
        else:
            print('unknown')
    else:
        print('unknown')
except:
    print('unknown')
" 2>/dev/null || echo "unknown")

# Generate action ID and timestamp
ACTION_ID="A$(date +%s%N | cut -b1-13)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

# Determine if this is an authorized action (orchestrators can use Task tool, but other direct edits are logged)
if [ "$TOOL_NAME" = "Task" ]; then
    AUTHORIZED="true"
else
    # Direct file operations are logged but not blocked (visibility mode)
    AUTHORIZED="n/a"
fi

# Create description based on tool
if [ -n "$FILE_PATH" ]; then
    DESCRIPTION="$TOOL_NAME operation on $FILE_PATH"
else
    DESCRIPTION="$TOOL_NAME operation"
fi

# Use flock for concurrent access safety
(
    flock -x 200

    # Append action to orchestrator-actions.xml
    python3 -c "
import xml.etree.ElementTree as ET

tree = ET.parse('$ACTION_LOG')
root = tree.getroot()

# Create action element
action = ET.SubElement(root, 'action')
action.set('id', '$ACTION_ID')
action.set('ts', '$TIMESTAMP')
action.set('phase', '$CURRENT_PHASE')

# Add tool name
tool_elem = ET.SubElement(action, 'tool')
tool_elem.text = '$TOOL_NAME'

# Add description
desc_elem = ET.SubElement(action, 'description')
desc_elem.text = '''$DESCRIPTION'''

# Add authorized status
auth_elem = ET.SubElement(action, 'authorized')
auth_elem.text = '$AUTHORIZED'

# Add file path if present
if '''$FILE_PATH''':
    file_elem = ET.SubElement(action, 'file')
    file_elem.text = '''$FILE_PATH'''

tree.write('$ACTION_LOG', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null

) 200>"${ACTION_LOG}.lock"

# Clean up lock file
rm -f "${ACTION_LOG}.lock"

exit 0
