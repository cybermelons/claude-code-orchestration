#!/bin/bash

# Pre-Task-Spawn Hook: Validate agent spawns against phase whitelist
# Blocks unauthorized agent spawns and logs all attempts

set -e

# Detect worktree context (only enforce in orchestration sessions)
if [[ "$PWD" == */worktrees/issue-* ]] || [[ "$PWD" == */worktrees/iss-* ]]; then
    WORKTREE_PATH="$PWD"
    SESSION_LOG="${WORKTREE_PATH}/.context/session-log.xml"
    ACTION_LOG="${WORKTREE_PATH}/.context/orchestrator-actions.xml"
else
    # Not in orchestration context, allow without enforcement
    exit 0
fi

# Exit early if session log doesn't exist (not initialized)
if [ ! -f "$SESSION_LOG" ]; then
    exit 0
fi

# Load phase-agents configuration
PHASE_AGENTS_CONFIG="$HOME/.claude/config/phase-agents.json"
if [ ! -f "$PHASE_AGENTS_CONFIG" ]; then
    # No config, allow without enforcement
    exit 0
fi

# Read JSON input from Claude Code hook
HOOK_INPUT=$(cat)

# Extract agent name from Task tool parameters
AGENT_NAME=$(echo "$HOOK_INPUT" | python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    tool_input = data.get('tool_input', {})
    print(tool_input.get('subagent_type', 'unknown'))
except:
    print('unknown')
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

# Validate agent against phase whitelist
# Capture stdout for status, stderr for error details
VALIDATION_STATUS=$(python3 -c "
import json
import sys

# Load phase-agents configuration
with open('$PHASE_AGENTS_CONFIG', 'r') as f:
    config = json.load(f)

current_phase = '$CURRENT_PHASE'
agent_name = '$AGENT_NAME'

# Check if strict mode is enabled
strict_mode = config.get('validation', {}).get('strict_mode', True)

if not strict_mode:
    print('ALLOWED')
    sys.exit(0)

# Get allowed agents for current phase
phases = config.get('phases', {})
phase_config = phases.get(current_phase, {})
allowed_agents = phase_config.get('allowed_agents', [])

if not allowed_agents:
    # No restrictions defined for this phase
    print('ALLOWED')
elif agent_name in allowed_agents:
    print('ALLOWED')
else:
    print('BLOCKED')
    print(f'Phase: {current_phase}', file=sys.stderr)
    print(f'Agent: {agent_name}', file=sys.stderr)
    print(f'Allowed: {', '.join(allowed_agents)}', file=sys.stderr)
" 2>/tmp/phase-enforcement-error.txt)

VALIDATION_ERROR=$(cat /tmp/phase-enforcement-error.txt 2>/dev/null || echo "")

# Log validation attempt to orchestrator-actions.xml
ACTION_ID="A$(date +%s%N | cut -b1-13)"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ -f "$ACTION_LOG" ]; then
    (
        flock -x 200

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
tool_elem.text = 'Task'

# Add description
desc_elem = ET.SubElement(action, 'description')
desc_elem.text = 'Agent spawn: $AGENT_NAME'

# Add authorized status
auth_elem = ET.SubElement(action, 'authorized')
if '$VALIDATION_STATUS' == 'ALLOWED':
    auth_elem.text = 'true'
else:
    auth_elem.text = 'false'

# Add agent name
agent_elem = ET.SubElement(action, 'agent')
agent_elem.text = '$AGENT_NAME'

tree.write('$ACTION_LOG', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null

    ) 200>"${ACTION_LOG}.lock"

    rm -f "${ACTION_LOG}.lock"
fi

# Block if unauthorized
if [ "$VALIDATION_STATUS" = "BLOCKED" ]; then
    echo "❌ Unauthorized agent spawn blocked by phase enforcement" >&2
    echo "" >&2
    echo "$VALIDATION_ERROR" >&2
    echo "" >&2
    echo "Phase enforcement prevents spawning agents outside the allowed whitelist." >&2
    echo "See ~/.claude/config/phase-agents.json for phase-agent mappings." >&2
    exit 1
fi

# Allow if validation passed
exit 0
