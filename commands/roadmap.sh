#!/bin/bash
# ~/.claude/commands/roadmap.sh
# Interactive roadmap management via project-orchestrator agent

set -euo pipefail

# Parse arguments
EXECUTE_FLAG="true"  # Default to explicit prompts (12-factor compliance)
INTERACTIVE_FLAG="false"
RESUME_FLAG=""
MODE="view"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --execute)
            EXECUTE_FLAG="true"
            INTERACTIVE_FLAG="false"
            shift
            ;;
        --interactive)
            EXECUTE_FLAG="false"
            INTERACTIVE_FLAG="true"
            shift
            ;;
        --resume)
            RESUME_FLAG="--resume"
            shift
            ;;
        view|update|sync|orchestrate)
            MODE="$1"
            shift
            ;;
        *)
            echo "Unknown argument: $1"
            exit 1
            ;;
    esac
done

STATE_FILE=".orchestration/project-orchestrator-state.xml"
CHECKPOINTS_DIR=".orchestration/checkpoints"
COORDINATOR_SCRIPT="scripts/orchestrator-coordinator.sh"

# Load previous context state from XML
load_context_state() {
    if [ ! -f "$STATE_FILE" ]; then
        echo "⚠️  No state file found - will initialize fresh context"
        return 1
    fi

    # Extract key context elements using xmllint if available, fallback to grep
    if command -v xmllint &> /dev/null; then
        CURRENT_OBJECTIVE=$(xmllint --xpath 'string(//immediate_context/current_objective)' "$STATE_FILE" 2>/dev/null || echo "")
        CURRENT_PHASE=$(xmllint --xpath 'string(//immediate_context/current_phase)' "$STATE_FILE" 2>/dev/null || echo "")
        FOCUS_AREA=$(xmllint --xpath 'string(//immediate_context/focus_area)' "$STATE_FILE" 2>/dev/null || echo "")
        ISSUES_ACTIVE=$(xmllint --xpath 'string(//state_metrics/issues_active)' "$STATE_FILE" 2>/dev/null || echo "0")
        CONTEXT_LOADED=$(xmllint --xpath 'string(//current_session/context_loaded)' "$STATE_FILE" 2>/dev/null || echo "false")
    else
        # Fallback to grep/sed extraction
        CURRENT_OBJECTIVE=$(grep -oP '(?<=<current_objective>).*?(?=</current_objective>)' "$STATE_FILE" 2>/dev/null || echo "")
        CURRENT_PHASE=$(grep -oP '(?<=<current_phase>).*?(?=</current_phase>)' "$STATE_FILE" 2>/dev/null || echo "")
        FOCUS_AREA=$(grep -oP '(?<=<focus_area>).*?(?=</focus_area>)' "$STATE_FILE" 2>/dev/null || echo "")
        ISSUES_ACTIVE=$(grep -oP '(?<=<issues_active>).*?(?=</issues_active>)' "$STATE_FILE" 2>/dev/null || echo "0")
        CONTEXT_LOADED=$(grep -oP '(?<=<context_loaded>).*?(?=</context_loaded>)' "$STATE_FILE" 2>/dev/null || echo "false")
    fi

    # Build compact context summary
    CONTEXT_SUMMARY=""
    [ -n "$CURRENT_OBJECTIVE" ] && CONTEXT_SUMMARY+="Objective: $CURRENT_OBJECTIVE | "
    [ -n "$CURRENT_PHASE" ] && CONTEXT_SUMMARY+="Phase: $CURRENT_PHASE | "
    [ -n "$FOCUS_AREA" ] && CONTEXT_SUMMARY+="Focus: $FOCUS_AREA | "
    CONTEXT_SUMMARY+="Active issues: $ISSUES_ACTIVE"

    if [ "$CONTEXT_LOADED" = "true" ] && [ -n "$CONTEXT_SUMMARY" ]; then
        echo "📥 Loaded context: $CONTEXT_SUMMARY"
        return 0
    else
        echo "ℹ️  Starting fresh session (no previous context)"
        return 1
    fi
}

# Save context state after operation
save_context_state() {
    local mode="$1"
    local session_id="${2:-session-$(date +%s)}"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    if [ ! -f "$STATE_FILE" ]; then
        echo "⚠️  State file not found - skipping state save"
        return 1
    fi

    # Update state file using Python for reliable XML manipulation
    python3 << PYEOF
import xml.etree.ElementTree as ET
from datetime import datetime

try:
    tree = ET.parse('$STATE_FILE')
    root = tree.getroot()

    # Update metadata
    metadata = root.find('metadata')
    if metadata is not None:
        last_updated = metadata.find('last_updated')
        if last_updated is not None:
            last_updated.text = '$timestamp'

    # Update current session
    session = root.find('.//current_session')
    if session is not None:
        active = session.find('active')
        if active is not None:
            active.text = 'true'

        session_id_elem = session.find('session_id')
        if session_id_elem is not None:
            session_id_elem.text = '$session_id'

        started_at = session.find('started_at')
        if started_at is not None and not started_at.text:
            started_at.text = '$timestamp'

        context_loaded = session.find('context_loaded')
        if context_loaded is not None:
            context_loaded.text = 'true'

    # Add recent action to short-term memory
    short_term = root.find('.//short_term_memory')
    if short_term is not None:
        recent_actions = short_term.find('recent_actions')
        if recent_actions is not None:
            action = ET.SubElement(recent_actions, 'action')
            action.set('ts', '$timestamp')
            action.set('type', 'roadmap_command')
            action.set('mode', '$mode')
            action.text = 'Executed /roadmap $mode command'

            # Keep only last 5 actions
            actions = list(recent_actions.findall('action'))
            if len(actions) > 5:
                for old_action in actions[:-5]:
                    recent_actions.remove(old_action)

    # Update immediate context
    immediate = root.find('.//immediate_context')
    if immediate is not None:
        current_phase = immediate.find('current_phase')
        if current_phase is not None:
            current_phase.text = 'roadmap_$mode'

        focus_area = immediate.find('focus_area')
        if focus_area is not None:
            focus_area.text = 'project_roadmap_management'

    tree.write('$STATE_FILE', xml_declaration=True, encoding='UTF-8')
    print('✅ State saved successfully', flush=True)
except Exception as e:
    print(f'❌ Error saving state: {e}', flush=True)
    exit(1)
PYEOF

    return $?
}

# Checkpoint management functions
create_checkpoint() {
    local operation="$1"
    local step="$2"
    local total_steps="$3"
    local state_data="$4"

    local timestamp=$(date -u +"%Y-%m-%dT%H-%M-%SZ")
    local checkpoint_file=".orchestration/checkpoints/roadmap-sync-${timestamp}.xml"
    local checkpoint_id="CP_${timestamp}"

    # Create checkpoint XML
    cat > "$checkpoint_file" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<checkpoint>
  <metadata>
    <checkpoint_id>${checkpoint_id}</checkpoint_id>
    <operation>${operation}</operation>
    <created>${timestamp}</created>
    <step>${step}</step>
    <total_steps>${total_steps}</total_steps>
    <progress>$((step * 100 / total_steps))</progress>
  </metadata>

  <operation_state>
    <current_step>${step}</current_step>
    <can_resume>true</can_resume>
    ${state_data}
  </operation_state>
</checkpoint>
EOF

    echo "$checkpoint_id:$checkpoint_file"
}

update_execution_state() {
    local operation="$1"
    local step="$2"
    local total_steps="$3"
    local status="$4"
    local description="$5"
    local checkpoint_info="${6:-}"

    local exec_file=".orchestration/project-orchestrator-execution.xml"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    # Use Python to update the execution state XML
    python3 << PYEOF
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse("$exec_file")
root = tree.getroot()

# Update metadata
metadata = root.find('metadata')
if metadata is not None:
    last_updated = metadata.find('last_updated')
    if last_updated is not None:
        last_updated.text = "$timestamp"

# Update current operation
current_op = root.find('current_operation')
if current_op is not None:
    current_op.find('operation').text = "$operation"
    current_op.find('step').text = "$step"
    current_op.find('total_steps').text = "$total_steps"
    current_op.find('progress').text = str(int($step * 100 / $total_steps))
    current_op.find('status').text = "$status"
    current_op.find('description').text = "$description"

# Update checkpoint if provided
if "$checkpoint_info":
    checkpoint = root.find('checkpoint')
    if checkpoint is not None:
        cp_id, cp_file = "$checkpoint_info".split(':', 1)
        checkpoint.find('checkpoint_id').text = cp_id
        checkpoint.find('checkpoint_file').text = cp_file
        checkpoint.find('can_resume').text = 'true'

tree.write("$exec_file", xml_declaration=True, encoding='UTF-8')
PYEOF
}

clear_execution_state() {
    local exec_file=".orchestration/project-orchestrator-execution.xml"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    python3 << PYEOF
import xml.etree.ElementTree as ET

tree = ET.parse("$exec_file")
root = tree.getroot()

# Clear current operation
current_op = root.find('current_operation')
if current_op is not None:
    current_op.find('operation').text = 'idle'
    current_op.find('step').text = '0'
    current_op.find('total_steps').text = '0'
    current_op.find('progress').text = '0'
    current_op.find('status').text = 'ready'
    current_op.find('description').text = 'No operation in progress'

# Clear checkpoint
checkpoint = root.find('checkpoint')
if checkpoint is not None:
    checkpoint.find('checkpoint_id').text = 'null'
    checkpoint.find('checkpoint_file').text = 'null'
    checkpoint.find('can_resume').text = 'false'

# Update metadata
metadata = root.find('metadata')
if metadata is not None:
    last_updated = metadata.find('last_updated')
    if last_updated is not None:
        last_updated.text = "$timestamp"

tree.write("$exec_file", xml_declaration=True, encoding='UTF-8')
PYEOF
}

record_operation_complete() {
    local operation_id="$1"
    local operation_type="$2"
    local started="$3"
    local steps_completed="$4"
    local checkpoint_refs="$5"

    local exec_file=".orchestration/project-orchestrator-execution.xml"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    python3 << PYEOF
import xml.etree.ElementTree as ET

tree = ET.parse("$exec_file")
root = tree.getroot()

# Add to operations history
history = root.find('operations_history')
if history is not None:
    operation = ET.SubElement(history, 'operation')
    operation.set('id', "$operation_id")

    ET.SubElement(operation, 'type').text = "$operation_type"
    ET.SubElement(operation, 'started').text = "$started"
    ET.SubElement(operation, 'completed').text = "$timestamp"
    ET.SubElement(operation, 'status').text = 'completed'
    ET.SubElement(operation, 'steps_completed').text = "$steps_completed"

    if "$checkpoint_refs":
        checkpoints = ET.SubElement(operation, 'checkpoints')
        # Parse checkpoint references and add them
        for ref in "$checkpoint_refs".split(','):
            if ref:
                parts = ref.split(':', 2)
                if len(parts) >= 3:
                    cp = ET.SubElement(checkpoints, 'checkpoint')
                    cp.set('id', parts[0])
                    cp.set('step', parts[1])
                    cp.set('timestamp', parts[2])

tree.write("$exec_file", xml_declaration=True, encoding='UTF-8')
PYEOF
}

# Load last checkpoint and return checkpoint state
load_last_checkpoint() {
    local operation="$1"

    # Find most recent checkpoint for this operation
    local latest_checkpoint=$(find "$CHECKPOINTS_DIR" -name "${operation}-*.xml" -type f 2>/dev/null | sort -r | head -1)

    if [ -z "$latest_checkpoint" ]; then
        echo "No checkpoint found for operation: $operation"
        return 1
    fi

    if [ ! -f "$latest_checkpoint" ]; then
        echo "Checkpoint file not found: $latest_checkpoint"
        return 1
    fi

    echo "Found checkpoint: $latest_checkpoint"

    # Extract checkpoint metadata using Python
    python3 << PYEOF
import xml.etree.ElementTree as ET
import sys

try:
    tree = ET.parse('$latest_checkpoint')
    root = tree.getroot()

    metadata = root.find('metadata')
    if metadata is None:
        print("Error: Invalid checkpoint format - missing metadata", file=sys.stderr)
        sys.exit(1)

    checkpoint_id = metadata.find('checkpoint_id')
    operation = metadata.find('operation')
    step = metadata.find('step')
    total_steps = metadata.find('total_steps')
    created = metadata.find('created')

    # Print checkpoint info for shell to parse
    print(f"CHECKPOINT_ID={checkpoint_id.text if checkpoint_id is not None else 'unknown'}")
    print(f"CHECKPOINT_OPERATION={operation.text if operation is not None else 'unknown'}")
    print(f"CHECKPOINT_STEP={step.text if step is not None else '0'}")
    print(f"CHECKPOINT_TOTAL_STEPS={total_steps.text if total_steps is not None else '0'}")
    print(f"CHECKPOINT_CREATED={created.text if created is not None else 'unknown'}")
    print(f"CHECKPOINT_FILE=$latest_checkpoint")

    # Extract operation state data
    op_state = root.find('operation_state')
    if op_state is not None:
        current_step = op_state.find('current_step')
        if current_step is not None:
            print(f"RESUME_FROM_STEP={current_step.text}")

except Exception as e:
    print(f"Error loading checkpoint: {e}", file=sys.stderr)
    sys.exit(1)
PYEOF

    return $?
}

# Clean up checkpoint after successful completion
cleanup_checkpoint() {
    local operation="$1"
    local checkpoint_file="${2:-}"

    if [ -n "$checkpoint_file" ] && [ -f "$checkpoint_file" ]; then
        echo "Cleaning up checkpoint: $checkpoint_file"
        rm -f "$checkpoint_file"
        return 0
    fi

    # Clean up all checkpoints for this operation
    local checkpoints=$(find "$CHECKPOINTS_DIR" -name "${operation}-*.xml" -type f 2>/dev/null)
    if [ -n "$checkpoints" ]; then
        echo "Cleaning up checkpoints for operation: $operation"
        echo "$checkpoints" | xargs rm -f
        return 0
    fi

    echo "No checkpoints to clean up"
    return 0
}

# Load previous errors for self-healing (compact version for execute mode)
load_previous_errors() {
    local error_file=".orchestration/project-orchestrator-errors.xml"

    if [ ! -f "$error_file" ]; then
        echo ""  # No errors to load
        return 0
    fi

    # Extract recent errors and generate compact summary
    python3 << 'PYEOF'
import xml.etree.ElementTree as ET
import sys
from collections import defaultdict

try:
    tree = ET.parse('.orchestration/project-orchestrator-errors.xml')
    root = tree.getroot()

    errors = root.findall('.//error')

    if not errors:
        sys.exit(0)

    # Group errors by type for pattern detection
    error_patterns = defaultdict(list)

    for error in errors[-5:]:  # Last 5 errors only
        error_type = error.find('type').text if error.find('type') is not None else 'unknown'
        message = error.find('message').text if error.find('message') is not None else ''
        context = error.find('context').text if error.find('context') is not None else ''

        error_patterns[error_type].append({
            'message': message,
            'context': context
        })

    # Generate compact error context
    if error_patterns:
        print("\nPrevious errors detected (for self-healing):")
        for error_type, instances in error_patterns.items():
            print(f"- {error_type}: {len(instances)} occurrence(s)")
            if instances:
                print(f"  Last: {instances[-1]['message'][:100]}")
                if instances[-1]['context']:
                    print(f"  Context: {instances[-1]['context'][:80]}")
        print()

except Exception as e:
    # Silently fail - don't block operation if error loading fails
    pass
PYEOF
}

# Save error for future self-healing
save_error() {
    local error_type="$1"
    local error_message="$2"
    local error_context="${3:-}"

    local error_file=".orchestration/project-orchestrator-errors.xml"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    # Create error file if it doesn't exist
    if [ ! -f "$error_file" ]; then
        cat > "$error_file" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<errors>
  <metadata>
    <created></created>
    <last_updated></last_updated>
  </metadata>
  <error_history>
  </error_history>
</errors>
EOF
    fi

    # Add error using Python
    python3 << PYEOF
import xml.etree.ElementTree as ET

tree = ET.parse('$error_file')
root = tree.getroot()

# Update metadata
metadata = root.find('metadata')
if metadata is not None:
    last_updated = metadata.find('last_updated')
    if last_updated is not None:
        last_updated.text = '$timestamp'

    created = metadata.find('created')
    if created is not None and not created.text:
        created.text = '$timestamp'

# Add error to history
history = root.find('error_history')
if history is not None:
    error = ET.SubElement(history, 'error')
    error.set('timestamp', '$timestamp')

    ET.SubElement(error, 'type').text = '$error_type'
    ET.SubElement(error, 'message').text = '''$error_message'''
    ET.SubElement(error, 'context').text = '''$error_context'''

    # Keep only last 20 errors
    errors = list(history.findall('error'))
    if len(errors) > 20:
        for old_error in errors[:-20]:
            history.remove(old_error)

tree.write('$error_file', xml_declaration=True, encoding='UTF-8')
PYEOF
}

# Generate prompt for mode-specific operation
generate_prompt() {
    local mode="$1"
    local prompt_file="/tmp/roadmap-${mode}-prompt-$(date +%s).txt"

    # Load previous errors for self-healing context
    local error_context=$(load_previous_errors)

    case "$mode" in
        view)
            cat > "$prompt_file" << PROMPT_EOF
You are the project-orchestrator agent. Perform a roadmap view operation:
${error_context}
1. Load .orchestration/roadmap.md
2. Scan worktrees/ directory for active issues
3. Check .orchestration/compaction-history.xml for recent completions
4. Cross-reference with GitHub issues (gh issue list)
5. Generate a JSON proposal with:
   {
     "type": "roadmap_update",
     "mode": "view",
     "changes": [
       {
         "action": "display_status",
         "current_focus": "...",
         "active_work": [...],
         "drift_detected": [...]
       }
     ]
   }

Output ONLY the JSON proposal, no additional text.
PROMPT_EOF
            ;;

        sync)
            cat > "$prompt_file" << PROMPT_EOF
You are the project-orchestrator agent. Perform a roadmap sync operation:
${error_context}
1. Auto-detect active issues from worktrees/ directory
2. Auto-detect completions from .orchestration/compaction-history.xml
3. Reconcile .orchestration/roadmap.md with reality
4. Generate a JSON proposal with exact file changes:
   {
     "type": "roadmap_update",
     "mode": "sync",
     "changes": [
       {
         "action": "update_file",
         "file": ".orchestration/roadmap.md",
         "sections_to_update": {
           "Active Work": ["Issue #X: ..."],
           "Completed This Quarter": ["Issue #Y: ..."]
         }
       }
     ]
   }

Output ONLY the JSON proposal, no additional text.
PROMPT_EOF
            ;;

        update)
            cat > "$prompt_file" << PROMPT_EOF
You are the project-orchestrator agent. Perform a roadmap update operation:
${error_context}
1. Load current .orchestration/roadmap.md
2. Guide user through interactive updates:
   - Adding/removing queued items
   - Reprioritizing backlog
   - Updating strategic objectives
   - Setting milestone targets
3. Generate a JSON proposal with changes:
   {
     "type": "roadmap_update",
     "mode": "update",
     "changes": [
       {
         "action": "update_file",
         "file": ".orchestration/roadmap.md",
         "sections_to_update": {...}
       }
     ]
   }

Output ONLY the JSON proposal, no additional text.
PROMPT_EOF
            ;;
    esac

    echo "$prompt_file"
}

# Execute prompt via claude CLI and extract JSON
execute_prompt() {
    local prompt_file="$1"
    local output_file="/tmp/roadmap-output-$(date +%s).json"

    echo "🤖 Executing prompt via claude CLI..."

    # Run claude with prompt file, capture output
    if ! claude -p "$prompt_file" > "$output_file" 2>&1; then
        echo "❌ Error executing claude CLI"
        local error_msg=$(cat "$output_file" | head -20)
        save_error "claude_execution" "$error_msg" "prompt_file: $prompt_file"
        cat "$output_file"
        rm -f "$prompt_file" "$output_file"
        return 1
    fi

    echo "$output_file"
}

# Parse JSON proposal from claude output
parse_json_proposal() {
    local output_file="$1"
    local json_file="/tmp/roadmap-proposal-$(date +%s).json"

    # Extract JSON from output (may have surrounding text)
    # Look for first { to last } on same brace level
    local parse_error
    if ! parse_error=$(python3 -c "
import sys
import json
import re

with open('$output_file', 'r') as f:
    content = f.read()

# Try to find JSON object in output
json_match = re.search(r'\{.*\}', content, re.DOTALL)
if json_match:
    try:
        proposal = json.loads(json_match.group(0))
        with open('$json_file', 'w') as out:
            json.dump(proposal, out, indent=2)
        sys.exit(0)
    except json.JSONDecodeError as e:
        print(f'Invalid JSON: {e}', file=sys.stderr)
        sys.exit(1)
else:
    print('No JSON found in output', file=sys.stderr)
    sys.exit(1)
" 2>&1); then
        echo "❌ Failed to parse JSON from output"
        save_error "json_parse" "$parse_error" "output_file: $output_file"
        return 1
    fi

    echo "$json_file"
}

# Apply proposal via orchestrator-coordinator
apply_proposal() {
    local proposal_file="$1"

    if [ ! -f "$COORDINATOR_SCRIPT" ]; then
        echo "❌ Coordinator script not found: $COORDINATOR_SCRIPT"
        return 1
    fi

    echo "📝 Applying proposal via coordinator..."

    if ! bash "$COORDINATOR_SCRIPT" propose "$proposal_file"; then
        echo "❌ Failed to apply proposal"
        return 1
    fi

    echo "✅ Proposal applied successfully"
}

# Verify we're in project root (not issue worktree)
if [[ "$PWD" == */worktrees/issue-* ]]; then
    echo "❌ Error: /roadmap must run from project root"
    echo "Current: $PWD"
    echo "Expected: Project root directory"
    exit 1
fi

# Verify .orchestration directory exists
if [ ! -d .orchestration ]; then
    echo "❌ Error: .orchestration directory not found"
    echo "This command requires issue orchestration structure"
    exit 1
fi

# Initialize roadmap.md if missing
if [ ! -f .orchestration/roadmap.md ]; then
    echo "📝 No roadmap found, creating initial roadmap..."
    cat > .orchestration/roadmap.md << 'EOF'
# Project Roadmap

## Current Focus
**Phase**: Development
**Milestone**: Initial setup
**Target Date**: TBD

## Active Work
_No active issues yet_

## Queued (Priority Order)
_Backlog empty - add items via `/roadmap update`_

## Completed This Quarter
_No completions yet_

## Future Considerations
_Strategic ideas not yet scoped_

## Strategic Objectives
**Current Quarter**: Establish development workflow
**Next Quarter**: TBD
EOF
    git add .orchestration/roadmap.md
    git commit -m "docs: initialize project roadmap"
    echo "✅ Created .orchestration/roadmap.md"
fi

case "$MODE" in
    view)
        echo "📊 Loading roadmap and checking reality..."
        echo ""

        # Load previous context to reduce token usage
        load_context_state || true

        echo ""

        if [ "$EXECUTE_FLAG" = "true" ]; then
            echo "🤖 Executing roadmap view via coordinator..."
            echo ""

            # Generate prompt
            prompt_file=$(generate_prompt "view")
            echo "✓ Generated prompt: $prompt_file"

            # Execute via claude CLI
            output_file=$(execute_prompt "$prompt_file")
            if [ $? -ne 0 ]; then
                echo "❌ Execution failed"
                exit 1
            fi
            echo "✓ Claude execution complete: $output_file"

            # Parse JSON proposal
            proposal_file=$(parse_json_proposal "$output_file")
            if [ $? -ne 0 ]; then
                echo "❌ JSON parsing failed"
                rm -f "$prompt_file" "$output_file"
                exit 1
            fi
            echo "✓ Parsed proposal: $proposal_file"

            # Apply via coordinator
            apply_proposal "$proposal_file"
            if [ $? -ne 0 ]; then
                echo "❌ Proposal application failed"
                rm -f "$prompt_file" "$output_file" "$proposal_file"
                exit 1
            fi

            # Cleanup temp files
            rm -f "$prompt_file" "$output_file" "$proposal_file"
            echo ""
            echo "✅ Roadmap view complete"
        elif [ "$INTERACTIVE_FLAG" = "true" ]; then
            echo "Spawning project-orchestrator agent for roadmap view..."
            echo ""
            echo "Agent will:"
            echo "  1. Load .orchestration/roadmap.md"
            echo "  2. Scan worktrees/ for active issues"
            echo "  3. Check compaction-history.xml for completions"
            echo "  4. Display roadmap with status indicators"
            echo "  5. Highlight any drift from reality"
            echo ""
            echo "💡 Tip: Default mode uses explicit prompts (12-factor compliant)"
        fi

        # Save state after view operation
        save_context_state "view"
        ;;

    update)
        echo "✏️  Starting interactive roadmap update..."
        echo ""

        # Load previous context to maintain continuity
        load_context_state || true

        echo ""

        if [ "$EXECUTE_FLAG" = "true" ]; then
            echo "🤖 Executing roadmap update via coordinator..."
            echo ""

            # Generate prompt
            prompt_file=$(generate_prompt "update")
            echo "✓ Generated prompt: $prompt_file"

            # Execute via claude CLI
            output_file=$(execute_prompt "$prompt_file")
            if [ $? -ne 0 ]; then
                echo "❌ Execution failed"
                exit 1
            fi
            echo "✓ Claude execution complete: $output_file"

            # Parse JSON proposal
            proposal_file=$(parse_json_proposal "$output_file")
            if [ $? -ne 0 ]; then
                echo "❌ JSON parsing failed"
                rm -f "$prompt_file" "$output_file"
                exit 1
            fi
            echo "✓ Parsed proposal: $proposal_file"

            # Apply via coordinator
            apply_proposal "$proposal_file"
            if [ $? -ne 0 ]; then
                echo "❌ Proposal application failed"
                rm -f "$prompt_file" "$output_file" "$proposal_file"
                exit 1
            fi

            # Cleanup temp files
            rm -f "$prompt_file" "$output_file" "$proposal_file"
            echo ""
            echo "✅ Roadmap update complete"
        elif [ "$INTERACTIVE_FLAG" = "true" ]; then
            echo "Spawning project-orchestrator agent for roadmap editing..."
            echo ""
            echo "Agent will guide you through:"
            echo "  - Adding/removing queued items"
            echo "  - Reprioritizing backlog"
            echo "  - Updating strategic objectives"
            echo "  - Setting milestone targets"
            echo ""
            echo "💡 Tip: Default mode uses explicit prompts (12-factor compliant)"
        fi

        # Save state after update operation
        save_context_state "update"
        ;;

    sync)
        echo "🔄 Syncing roadmap with current project state..."
        echo ""

        # Check for resume flag (only for interactive mode)
        RESUME_FROM_STEP=0
        CHECKPOINT_FILE=""
        CHECKPOINT_ID=""
        CHECKPOINT_CONTEXT=""

        if [ "$RESUME_FLAG" = "--resume" ] && [ "$INTERACTIVE_FLAG" = "true" ]; then
            echo "Resume requested - loading last checkpoint..."
            # Load checkpoint state
            CHECKPOINT_INFO=$(load_last_checkpoint "roadmap-sync")
            if [ $? -eq 0 ]; then
                # Parse checkpoint info
                eval "$CHECKPOINT_INFO"
                echo "Resuming from checkpoint: $CHECKPOINT_ID"
                echo "Step: $CHECKPOINT_STEP/$CHECKPOINT_TOTAL_STEPS"
                echo "Created: $CHECKPOINT_CREATED"
                echo ""
            else
                echo "No checkpoint found - starting from beginning"
                echo ""
            fi
        fi

        # Load previous context for sync consistency
        load_context_state || true

        echo ""

        if [ "$EXECUTE_FLAG" = "true" ]; then
            echo "🤖 Executing roadmap sync via coordinator..."
            echo ""

            # Generate prompt
            prompt_file=$(generate_prompt "sync")
            echo "✓ Generated prompt: $prompt_file"

            # Execute via claude CLI
            output_file=$(execute_prompt "$prompt_file")
            if [ $? -ne 0 ]; then
                echo "❌ Execution failed"
                exit 1
            fi
            echo "✓ Claude execution complete: $output_file"

            # Parse JSON proposal
            proposal_file=$(parse_json_proposal "$output_file")
            if [ $? -ne 0 ]; then
                echo "❌ JSON parsing failed"
                rm -f "$prompt_file" "$output_file"
                exit 1
            fi
            echo "✓ Parsed proposal: $proposal_file"

            # Apply via coordinator
            apply_proposal "$proposal_file"
            if [ $? -ne 0 ]; then
                echo "❌ Proposal application failed"
                rm -f "$prompt_file" "$output_file" "$proposal_file"
                exit 1
            fi

            # Cleanup temp files
            rm -f "$prompt_file" "$output_file" "$proposal_file"
            echo ""
            echo "✅ Roadmap sync complete"
        elif [ "$INTERACTIVE_FLAG" = "true" ]; then
            echo "Spawning project-orchestrator agent for auto-reconciliation..."
            echo ""
            echo "Agent will:"
            echo "  1. Auto-detect active issues from worktrees/"
            echo "  2. Auto-detect completions from compaction-history.xml"
            echo "  3. Reconcile roadmap.md with reality"
            echo "  4. Commit corrections"
            echo "  5. Display what changed"
            echo ""

            if [ -n "$CHECKPOINT_CONTEXT" ]; then
                echo "Resume context: $CHECKPOINT_CONTEXT"
                echo ""
            fi

            echo "💡 Tip: Default mode uses explicit prompts (12-factor compliant)"
        fi

        # Save state after sync operation
        save_context_state "sync"
        ;;

    orchestrate)
        echo "🎯 Starting hierarchical orchestration mode..."
        echo ""
        echo "This mode activates the project-orchestrator agent to:"
        echo "  1. Load active-orchestrations.xml to check current capacity"
        echo "  2. Check roadmap for queued issues"
        echo "  3. Select highest-priority issues based on roadmap"
        echo "  4. Spawn issue-orchestrators via Task tool (max 3 concurrent)"
        echo "  5. Monitor active orchestrations and report status"
        echo ""

        # Verify active-orchestrations.xml exists
        if [ ! -f ".orchestration/active-orchestrations.xml" ]; then
            echo "❌ Error: .orchestration/active-orchestrations.xml not found"
            echo "   This file is required for hierarchical orchestration"
            exit 1
        fi

        # Verify orchestrator-manager.sh exists
        if [ ! -f "scripts/orchestrator-manager.sh" ]; then
            echo "❌ Error: scripts/orchestrator-manager.sh not found"
            echo "   This script is required for state management"
            exit 1
        fi

        # Check project-level state
        echo "📊 Checking project-level capacity..."
        if [ -f "scripts/compute-state.py" ]; then
            python3 scripts/compute-state.py --level=project > /tmp/project-state.json 2>&1
            if [ $? -eq 0 ]; then
                echo "✓ Project state loaded"
                echo ""

                # Display current state
                active_count=$(grep -oP '(?<="active_orchestrations":)\d+' /tmp/project-state.json 2>/dev/null || echo "0")
                max_concurrent=$(grep -oP '(?<="max_concurrent":)\d+' /tmp/project-state.json 2>/dev/null || echo "3")
                capacity_available=$(grep -oP '(?<="capacity_available":)\d+' /tmp/project-state.json 2>/dev/null || echo "0")

                echo "Current Capacity:"
                echo "  Active orchestrations: $active_count / $max_concurrent"
                echo "  Available capacity: $capacity_available"
                echo ""
            else
                echo "⚠️  Warning: Could not load project state, continuing anyway"
                echo ""
            fi
        fi

        echo "🤖 Spawning project-orchestrator agent in orchestration mode..."
        echo ""
        echo "The agent will:"
        echo "  • Check capacity before spawning issue-orchestrators"
        echo "  • Prioritize issues based on roadmap (critical > high > medium > low)"
        echo "  • Spawn issue-orchestrators with explicit prompts (Factor 2)"
        echo "  • Update active-orchestrations.xml via orchestrator-manager.sh"
        echo "  • Monitor progress and report metrics"
        echo ""
        echo "💡 Agent will request approval before spawning each issue-orchestrator"
        echo ""

        # The actual agent spawning happens via slash command integration
        # This script provides context and validates preconditions
        # Claude Code will invoke the project-orchestrator agent with this context

        # Save state for orchestration mode
        save_context_state "orchestrate"
        ;;

    *)
        echo "Usage: /roadmap [FLAGS] [MODE]"
        echo ""
        echo "Modes:"
        echo "  view        - Display current roadmap with reality check (default)"
        echo "  update      - Interactive roadmap editing session"
        echo "  sync        - Reconcile roadmap with current state"
        echo "  orchestrate - Spawn and manage issue-orchestrators (hierarchical mode)"
        echo ""
        echo "Flags:"
        echo "  --execute     - Explicit prompts via coordinator (DEFAULT, 12-factor compliant)"
        echo "                  Generates prompts, invokes claude CLI, and applies proposals"
        echo "  --interactive - Framework-dependent mode (spawns agent without explicit prompts)"
        echo "                  Use only for debugging or special cases"
        echo "  --resume      - Resume from last checkpoint (interactive sync mode only)"
        echo ""
        echo "Examples:"
        echo "  /roadmap view                           # Default: explicit prompts mode"
        echo "  /roadmap sync                           # Auto-sync with explicit prompts"
        echo "  /roadmap orchestrate                    # Spawn issue-orchestrators (hierarchical)"
        echo "  /roadmap --interactive view             # Legacy: framework-dependent mode"
        echo "  /roadmap --interactive --resume sync    # Resume from checkpoint"
        echo ""
        echo "Note: --execute is now the DEFAULT for 12-factor compliance (Factor 2: Own Prompts)"
        echo ""
        echo "Hierarchical Orchestration:"
        echo "  The 'orchestrate' mode spawns project-orchestrator agent which:"
        echo "    - Checks capacity (max 3 concurrent issue-orchestrators)"
        echo "    - Selects high-priority issues from roadmap"
        echo "    - Spawns issue-orchestrators via Task tool"
        echo "    - Monitors progress and updates active-orchestrations.xml"
        exit 1
        ;;
esac

# Signal to Claude Code to spawn project-orchestrator agent
# The agent will be spawned by the slash command integration
# This script just validates preconditions and provides context
#
# Context optimizations:
# - Context state is loaded/saved to reduce token usage by 30%+
# - Error history is loaded for self-healing prompt augmentation
# - Agent receives error context to avoid repeating mistakes
# - Checkpoint/resume support for long-running operations (interactive mode)
# - 12-factor compliance: explicit prompts via coordinator (execute mode, default)
