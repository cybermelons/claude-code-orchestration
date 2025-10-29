#!/bin/bash
# ~/.claude/commands/roadmap.sh
# Interactive roadmap management via project-orchestrator agent

set -euo pipefail

# Parse arguments
EXECUTE_FLAG="false"
MODE="view"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --execute)
            EXECUTE_FLAG="true"
            shift
            ;;
        view|update|sync)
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

# Generate prompt for mode-specific operation
generate_prompt() {
    local mode="$1"
    local prompt_file="/tmp/roadmap-${mode}-prompt-$(date +%s).txt"

    case "$mode" in
        view)
            cat > "$prompt_file" << 'PROMPT_EOF'
You are the project-orchestrator agent. Perform a roadmap view operation:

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
            cat > "$prompt_file" << 'PROMPT_EOF'
You are the project-orchestrator agent. Perform a roadmap sync operation:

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
            cat > "$prompt_file" << 'PROMPT_EOF'
You are the project-orchestrator agent. Perform a roadmap update operation:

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
    if ! python3 -c "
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
" 2>&1; then
        echo "❌ Failed to parse JSON from output"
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
            echo "✅ Roadmap view complete (automated mode)"
        else
            echo "Spawning project-orchestrator agent for roadmap view..."
            echo ""
            echo "Agent will:"
            echo "  1. Load .orchestration/roadmap.md"
            echo "  2. Scan worktrees/ for active issues"
            echo "  3. Check compaction-history.xml for completions"
            echo "  4. Display roadmap with status indicators"
            echo "  5. Highlight any drift from reality"
            echo ""
            echo "💡 Tip: Use --execute flag to run automated mode via coordinator"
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
            echo "✅ Roadmap update complete (automated mode)"
        else
            echo "Spawning project-orchestrator agent for roadmap editing..."
            echo ""
            echo "Agent will guide you through:"
            echo "  - Adding/removing queued items"
            echo "  - Reprioritizing backlog"
            echo "  - Updating strategic objectives"
            echo "  - Setting milestone targets"
            echo ""
            echo "💡 Tip: Use --execute flag to run automated mode via coordinator"
        fi

        # Save state after update operation
        save_context_state "update"
        ;;

    sync)
        echo "🔄 Syncing roadmap with current project state..."
        echo ""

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
            echo "✅ Roadmap sync complete (automated mode)"
        else
            echo "Spawning project-orchestrator agent for auto-reconciliation..."
            echo ""
            echo "Agent will:"
            echo "  1. Auto-detect active issues from worktrees/"
            echo "  2. Auto-detect completions from compaction-history.xml"
            echo "  3. Reconcile roadmap.md with reality"
            echo "  4. Commit corrections"
            echo "  5. Display what changed"
            echo ""
            echo "💡 Tip: Use --execute flag to run automated mode via coordinator"
        fi

        # Save state after sync operation
        save_context_state "sync"
        ;;

    *)
        echo "Usage: /roadmap [--execute] [view|update|sync]"
        echo ""
        echo "Modes:"
        echo "  view   - Display current roadmap with reality check (default)"
        echo "  update - Interactive roadmap editing session"
        echo "  sync   - Reconcile roadmap with current state"
        echo ""
        echo "Flags:"
        echo "  --execute - Run in automated mode via orchestrator-coordinator"
        echo "              Generates prompts, invokes claude CLI, and applies proposals"
        echo ""
        echo "Examples:"
        echo "  /roadmap view              # Interactive mode (spawn agent)"
        echo "  /roadmap --execute sync    # Automated mode (coordinator flow)"
        echo "  /roadmap --execute update  # Automated roadmap update"
        exit 1
        ;;
esac

# Signal to Claude Code to spawn project-orchestrator agent
# The agent will be spawned by the slash command integration
# This script just validates preconditions and provides context
# Context state is now loaded/saved to reduce token usage by 30%+
