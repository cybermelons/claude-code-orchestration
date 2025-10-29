#!/bin/bash
set -euo pipefail

# orchestrator-coordinator.sh
# Deterministic orchestrator state machine with pure bash control flow
# No LLM dependency for control flow - uses switch/loop structures

# orchestrator_reduce(state, event) -> new_state
# Pure function that takes current state and event, returns new state

# Usage: orchestrator-coordinator.sh <operation> [args...]

OPERATION="${1:-}"
shift || true

# Configuration
CONTEXT_DIR=".context"
SESSION_LOG="$CONTEXT_DIR/session-log.xml"
STATE_FILE="$CONTEXT_DIR/orchestrator-state.json"

# Ensure context directory exists
mkdir -p "$CONTEXT_DIR"

# Helper functions
log_info() {
    echo "[INFO] $*" >&2
}

log_error() {
    echo "[ERROR] $*" >&2
}

get_current_state() {
    if [[ -f "$STATE_FILE" ]]; then
        cat "$STATE_FILE"
    else
        echo '{"phase":"uninitialized","status":"pending"}'
    fi
}

update_state() {
    local new_state="$1"
    echo "$new_state" > "$STATE_FILE"
    log_info "State updated: $new_state"
}

# State reduction function
orchestrator_reduce() {
    local current_state="$1"
    local event="$2"

    # Parse current state
    local phase=$(echo "$current_state" | jq -r '.phase // "uninitialized"')
    local status=$(echo "$current_state" | jq -r '.status // "pending"')

    # State machine logic
    case "$event" in
        INIT)
            echo '{"phase":"discussion","status":"active","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}'
            ;;
        SPEC_COMPLETE)
            echo '{"phase":"execute","status":"active","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}'
            ;;
        IMPL_COMPLETE)
            echo '{"phase":"compact","status":"active","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}'
            ;;
        COMPACT_COMPLETE)
            echo '{"phase":"complete","status":"ready_for_merge","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}'
            ;;
        MERGE_COMPLETE)
            echo '{"phase":"complete","status":"merged","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}'
            ;;
        PROPOSAL_APPLIED)
            echo "$current_state" | jq '.status = "proposal_applied" | .last_proposal = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'" | .timestamp = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"'
            ;;
        SYNC_COMPLETE)
            echo "$current_state" | jq '.status = "synced" | .last_sync = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'" | .timestamp = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"'
            ;;
        ROADMAP_UPDATE)
            echo "$current_state" | jq '.status = "updating_roadmap" | .timestamp = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"'
            ;;
        ERROR)
            echo "$current_state" | jq '.status = "error" | .timestamp = "'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"'
            ;;
        *)
            log_error "Unknown event: $event"
            echo "$current_state"
            ;;
    esac
}

# Operation router - deterministic switch statement
case "$OPERATION" in
    view)
        # View current orchestrator state
        log_info "Viewing orchestrator state"
        if [[ -f "$STATE_FILE" ]]; then
            cat "$STATE_FILE" | jq .
        else
            echo '{"phase":"uninitialized","status":"pending"}' | jq .
        fi
        ;;
    
    update)
        # Update state based on event
        EVENT="${1:-}"
        if [[ -z "$EVENT" ]]; then
            log_error "Usage: orchestrator-coordinator.sh update <EVENT>"
            exit 1
        fi
        
        log_info "Processing event: $EVENT"
        current_state=$(get_current_state)
        new_state=$(orchestrator_reduce "$current_state" "$EVENT")
        update_state "$new_state"
        echo "$new_state" | jq .
        ;;
    
    sync)
        # Sync state with session-log.xml
        log_info "Syncing state with session-log.xml"
        
        if [[ ! -f "$SESSION_LOG" ]]; then
            log_error "Session log not found: $SESSION_LOG"
            exit 1
        fi
        
        # Deterministic step execution using for loop
        STEPS=(
            "detect_phase"
            "check_spec_status"
            "check_impl_status"
            "check_compact_status"
            "update_state"
        )
        
        # Initialize sync state
        declare -A sync_data
        sync_data[spec_finalized]="false"
        sync_data[impl_complete]="false"
        sync_data[compact_complete]="false"
        
        # Execute steps in explicit order
        for step in "${STEPS[@]}"; do
            log_info "Executing step: $step"
            
            case "$step" in
                detect_phase)
                    # Check if session-log exists and has phase markers
                    if grep -q "<spec" "$SESSION_LOG" 2>/dev/null; then
                        sync_data[has_spec]="true"
                    fi
                    ;;
                
                check_spec_status)
                    # Check if spec is finalized
                    if grep -q 'status="finalized"' "$SESSION_LOG" 2>/dev/null; then
                        sync_data[spec_finalized]="true"
                    fi
                    ;;
                
                check_impl_status)
                    # Check if implementation tasks are complete
                    if grep -q '<task.*status="completed"' "$SESSION_LOG" 2>/dev/null; then
                        sync_data[impl_complete]="true"
                    fi
                    ;;
                
                check_compact_status)
                    # Check if compaction is complete
                    if grep -q "<compact" "$SESSION_LOG" 2>/dev/null; then
                        sync_data[compact_complete]="true"
                    fi
                    ;;
                
                update_state)
                    # Determine current phase based on sync data
                    current_state=$(get_current_state)
                    
                    if [[ "${sync_data[compact_complete]}" == "true" ]]; then
                        new_state=$(orchestrator_reduce "$current_state" "COMPACT_COMPLETE")
                    elif [[ "${sync_data[impl_complete]}" == "true" ]]; then
                        new_state=$(orchestrator_reduce "$current_state" "IMPL_COMPLETE")
                    elif [[ "${sync_data[spec_finalized]}" == "true" ]]; then
                        new_state=$(orchestrator_reduce "$current_state" "SPEC_COMPLETE")
                    elif [[ "${sync_data[has_spec]}" == "true" ]]; then
                        new_state=$(orchestrator_reduce "$current_state" "INIT")
                    else
                        new_state='{"phase":"uninitialized","status":"pending"}'
                    fi
                    
                    update_state "$new_state"
                    echo "$new_state" | jq .
                    ;;
            esac
        done
        ;;
    
    propose)
        # Process change proposal from agent
        PROPOSAL_FILE="${1:-}"
        if [[ -z "$PROPOSAL_FILE" ]]; then
            log_error "Usage: orchestrator-coordinator.sh propose <proposal_file.json>"
            exit 1
        fi

        if [[ ! -f "$PROPOSAL_FILE" ]]; then
            log_error "Proposal file not found: $PROPOSAL_FILE"
            exit 1
        fi

        log_info "Processing change proposal: $PROPOSAL_FILE"

        # Validate proposal structure
        if ! jq empty "$PROPOSAL_FILE" 2>/dev/null; then
            log_error "Invalid JSON in proposal file"
            exit 1
        fi

        # Extract proposal metadata
        PROPOSAL_TYPE=$(jq -r '.type // "unknown"' "$PROPOSAL_FILE")
        PROPOSAL_MODE=$(jq -r '.mode // "unknown"' "$PROPOSAL_FILE")
        PROPOSAL_CHANGES=$(jq -r '.changes // []' "$PROPOSAL_FILE")

        log_info "Proposal type: $PROPOSAL_TYPE, mode: $PROPOSAL_MODE"

        # Apply changes via reducer pattern
        current_state=$(get_current_state)

        case "$PROPOSAL_TYPE" in
            roadmap_update)
                # Apply roadmap changes deterministically
                log_info "Applying roadmap update proposal"

                # Process each change in the proposal
                num_changes=$(jq '.changes | length' "$PROPOSAL_FILE")
                log_info "Processing $num_changes changes"

                for ((i=0; i<num_changes; i++)); do
                    action=$(jq -r ".changes[$i].action" "$PROPOSAL_FILE")

                    case "$action" in
                        update_file)
                            file=$(jq -r ".changes[$i].file" "$PROPOSAL_FILE")
                            log_info "Updating file: $file"

                            if [[ ! -f "$file" ]]; then
                                log_error "File not found: $file"
                                continue
                            fi

                            # Extract sections to update
                            sections=$(jq -r ".changes[$i].sections_to_update // empty" "$PROPOSAL_FILE")

                            if [[ -n "$sections" ]]; then
                                # Apply section updates using Python
                                python3 - "$PROPOSAL_FILE" "$i" "$file" << 'PYEOF'
import json
import sys
import re

# Load proposal
with open(sys.argv[1], 'r') as f:
    proposal = json.load(f)

change_index = int(sys.argv[2])
file_path = sys.argv[3]
change = proposal['changes'][change_index]

# Read target file
with open(file_path, 'r') as f:
    content = f.read()

# Apply section updates
if 'sections_to_update' in change:
    sections = change['sections_to_update']

    for section_name, new_items in sections.items():
        # Find section in markdown
        section_pattern = rf'^## {re.escape(section_name)}$'
        section_match = re.search(section_pattern, content, re.MULTILINE)

        if section_match:
            # Find next section or end of file
            next_section = re.search(r'^## ', content[section_match.end():], re.MULTILINE)

            if next_section:
                section_end = section_match.end() + next_section.start()
            else:
                section_end = len(content)

            # Build new section content
            new_section_content = f"## {section_name}\n"
            for item in new_items:
                new_section_content += f"{item}\n"
            new_section_content += "\n"

            # Replace section content
            content = content[:section_match.start()] + new_section_content + content[section_end:]
            print(f"Updated section: {section_name}", file=sys.stderr)
        else:
            print(f"Warning: Section '{section_name}' not found in {file_path}", file=sys.stderr)

# Write updated content
with open(file_path, 'w') as f:
    f.write(content)

print(f"File updated: {file_path}", file=sys.stderr)
PYEOF
                                log_info "Applied changes to $file"
                            fi
                            ;;

                        display_status)
                            # Display status changes (no file mutation)
                            log_info "Display action - no file changes"
                            current_focus=$(jq -r ".changes[$i].current_focus // empty" "$PROPOSAL_FILE")
                            [[ -n "$current_focus" ]] && echo "Current Focus: $current_focus"
                            ;;

                        *)
                            log_error "Unknown action: $action"
                            ;;
                    esac
                done

                # Commit changes if files were updated
                if git diff --quiet .orchestration/roadmap.md 2>/dev/null; then
                    log_info "No changes to commit"
                else
                    log_info "Committing roadmap changes"
                    git add .orchestration/roadmap.md
                    git commit -m "docs: update roadmap via project-orchestrator

🤖 Generated with Claude Code
Automated sync from project-orchestrator agent

Co-Authored-By: Claude <noreply@anthropic.com>"
                    log_info "Changes committed"
                fi

                # Update state to reflect proposal applied
                new_state=$(orchestrator_reduce "$current_state" "PROPOSAL_APPLIED")
                update_state "$new_state"

                echo '{"status":"applied","proposal_file":"'"$PROPOSAL_FILE"'","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}' | jq .
                ;;

            state_sync)
                # Sync state based on agent findings
                log_info "Applying state sync proposal"
                new_state=$(orchestrator_reduce "$current_state" "SYNC_COMPLETE")
                update_state "$new_state"
                echo '{"status":"synced","proposal_file":"'"$PROPOSAL_FILE"'","timestamp":"'"$(date -u +%Y-%m-%dT%H:%M:%SZ)"'"}' | jq .
                ;;

            *)
                log_error "Unknown proposal type: $PROPOSAL_TYPE"
                exit 1
                ;;
        esac
        ;;

    help|--help|-h)
        cat << 'HELP'
orchestrator-coordinator.sh - Deterministic orchestrator state machine

USAGE:
    orchestrator-coordinator.sh <operation> [args...]

OPERATIONS:
    view                View current orchestrator state
    update <EVENT>      Update state based on event
    sync                Sync state with session-log.xml
    propose <file>      Process change proposal from agent
    help                Show this help message

EVENTS:
    INIT               Initialize orchestration (discussion phase)
    SPEC_COMPLETE      Specification finalized (execute phase)
    IMPL_COMPLETE      Implementation complete (compact phase)
    COMPACT_COMPLETE   Compaction complete (ready for merge)
    MERGE_COMPLETE     PR merged (complete phase)
    ERROR              Mark current phase as error
    PROPOSAL_APPLIED   Agent proposal applied
    SYNC_COMPLETE      State sync completed

EXAMPLES:
    # View current state
    orchestrator-coordinator.sh view

    # Update state when spec is complete
    orchestrator-coordinator.sh update SPEC_COMPLETE

    # Sync state from session-log.xml
    orchestrator-coordinator.sh sync

    # Process agent change proposal
    orchestrator-coordinator.sh propose /tmp/roadmap-changes.json

NOTES:
    - Pure bash implementation with no LLM dependency
    - Uses deterministic switch/loop structures
    - State stored in .context/orchestrator-state.json
    - Implements orchestrator_reduce(state, event) -> new_state
    - LLM generates proposals, coordinator applies them
HELP
        ;;
    
    *)
        log_error "Unknown operation: $OPERATION"
        log_error "Use 'orchestrator-coordinator.sh help' for usage"
        exit 1
        ;;
esac
