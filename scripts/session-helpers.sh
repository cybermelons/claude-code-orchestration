#!/bin/bash

# Session Log Helper Scripts
# Simple utilities for session-log.xml manipulation

# Usage: session-helpers.sh COMMAND [args...]

set -e

COMMAND="$1"
shift

case "$COMMAND" in
    "start-phase")
        PHASE_NAME="$1"
        BYPASS_CHECKPOINT="$2"  # Optional bypass flag for automated workflows
        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            echo "ℹ️  No active session found (.context/session-log.xml missing)"

            # Look for archived session
            NEWEST_ARCHIVE=$(find .orchestration/archived-sessions -name "*session.xml" -exec stat -c '%Y %n' {} \; 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2)

            if [ -n "$NEWEST_ARCHIVE" ]; then
                echo "📁 Found archived session: $NEWEST_ARCHIVE"
                echo "✅ This is normal after compaction - session already complete!"
                echo "💡 Phase transitions not needed after compaction (PR = completion)"
            else
                echo "❌ No session found - run /issue {number} to start orchestration"
            fi
            exit 0
        fi

        # Run checkpoint before phase transition (unless bypassed)
        if [ "$BYPASS_CHECKPOINT" != "--bypass-checkpoint" ]; then
            echo "🔍 Phase transition checkpoint - reviewing error patterns before entering: $PHASE_NAME"
            echo ""

            # Special pre-compaction review gate
            if [ "$PHASE_NAME" = "compact" ]; then
                echo "🔍 Final Review: Any manual patterns to record?"
                echo "  - Were there immediate corrections during implementation?"
                echo "  - Any spec divergences discovered?"
                echo "  - Architecture decisions that changed course?"
                echo ""
                echo "This is your last chance to capture learning before compaction."
                echo ""
            fi

            while true; do
                echo -n "Any error patterns to log before continuing to $PHASE_NAME? (y/n): "
                read -r response

                case "$response" in
                    [yY]|[yY][eE][sS])
                        echo ""
                        echo "📝 Enter error pattern details:"

                        echo -n "Enter context: "
                        read -r context

                        echo -n "Enter failure description: "
                        read -r failure

                        echo -n "Enter solution: "
                        read -r solution

                        echo -n "Enter keywords (comma-separated): "
                        read -r keywords

                        # Validate that all fields have content
                        if [ -z "$context" ] || [ -z "$failure" ] || [ -z "$solution" ] || [ -z "$keywords" ]; then
                            echo "❌ All fields are required. Error pattern not logged."
                            echo ""
                            continue
                        fi

                        # Call the existing log-error-pattern function
                        ERROR_ID="E$(date +%s)"
                        CHECKPOINT_TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

                        python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create manual-errors section
manual_errors = root.find('manual-errors')
if manual_errors is None:
    manual_errors = ET.SubElement(root, 'manual-errors')

# Create new error entry
error = ET.SubElement(manual_errors, 'error')
error.set('id', '$ERROR_ID')
error.set('ts', '$CHECKPOINT_TIMESTAMP')

# Add context
context_elem = ET.SubElement(error, 'context')
context_elem.text = '''$context'''

# Add failure description
failure_elem = ET.SubElement(error, 'failure')
failure_elem.text = '''$failure'''

# Add solution
solution_elem = ET.SubElement(error, 'solution')
solution_elem.text = '''$solution'''

# Add keywords
keywords_elem = ET.SubElement(error, 'keywords')
keywords_elem.text = '$keywords'

# Add detected-by field with phase context
detected_by_elem = ET.SubElement(error, 'detected-by')
detected_by_elem.text = 'phase-transition-checkpoint:$PHASE_NAME'

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
print(f'✅ Error pattern logged: $ERROR_ID')
"

                        echo ""
                        echo -n "Log another error pattern? (y/n): "
                        read -r another

                        case "$another" in
                            [yY]|[yY][eE][sS])
                                echo ""
                                continue
                                ;;
                            *)
                                break
                                ;;
                        esac
                        ;;
                    [nN]|[nN][oO]|done|DONE)
                        break
                        ;;
                    *)
                        echo "Please enter 'y' for yes or 'n' for no."
                        ;;
                esac
            done

            echo "✅ Checkpoint complete. Proceeding to phase: $PHASE_NAME"
            echo ""
        fi

        python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
phases = root.find('phases')
if phases is None:
    phases = ET.SubElement(root, 'phases')

# End any in_progress phase
for phase in phases.findall('phase[@status=\"in_progress\"]'):
    phase.set('status', 'completed')
    phase.set('end', '$TIMESTAMP')

# Start new phase
new_phase = ET.SubElement(phases, 'phase')
new_phase.set('name', '$PHASE_NAME')
new_phase.set('status', 'in_progress')
new_phase.set('start', '$TIMESTAMP')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
print(f'✅ Started phase: $PHASE_NAME')
"
        ;;

    "end-phase")
        PHASE_NAME="$1"
        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
        python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
phases = root.find('phases')
if phases is not None:
    phase = phases.find('phase[@name=\"$PHASE_NAME\"][@status=\"in_progress\"]')
    if phase is not None:
        phase.set('status', 'completed')
        phase.set('end', '$TIMESTAMP')
        tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
        print(f'✅ Completed phase: $PHASE_NAME')
    else:
        print(f'❌ Phase $PHASE_NAME not found or not in progress')
        exit(1)
"
        ;;

    "update-spec")
        STATUS="$1"
        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            echo "ℹ️  No active session found (.context/session-log.xml missing)"

            # Look for archived session
            NEWEST_ARCHIVE=$(find .orchestration/archived-sessions -name "*session.xml" -exec stat -c '%Y %n' {} \; 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2)

            if [ -n "$NEWEST_ARCHIVE" ]; then
                echo "📁 Found archived session: $NEWEST_ARCHIVE"
                echo "✅ This is normal after compaction - session already complete!"
                echo "💡 Spec updates not needed after compaction"
            else
                echo "❌ No session found - run /issue {number} to start orchestration"
            fi
            exit 0
        fi

        python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()
spec = root.find('spec')
if spec is None:
    spec = ET.SubElement(root, 'spec')
    # Extract issue number and slug from session
    issue_number = root.get('issue', '0')
    worktree_path = root.get('worktree', '')
    if worktree_path:
        # Extract slug from worktree path (e.g., "issue-6-issue-orchestration-path" -> "issue-orchestration-path")
        slug = worktree_path.split('-', 2)[-1] if '-' in worktree_path else 'unknown'
    else:
        slug = 'unknown'
    spec_path = f'docs/specs/issue-{issue_number}-{slug}.spec.md'
    spec.set('path', spec_path)

spec.set('status', '$STATUS')
spec.set('last_sync', '$TIMESTAMP')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
print(f'✅ Spec status updated: $STATUS')
"
        ;;

    "show-status")
        python3 -c "
import xml.etree.ElementTree as ET
import json

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

print(f'Issue: #{root.get(\"issue\")}')
print(f'Worktree: {root.get(\"worktree\")}')

# Current phase
phases = root.find('phases')
current_phase = 'none'
if phases is not None:
    for phase in phases.findall('phase[@status=\"in_progress\"]'):
        current_phase = phase.get('name')
        break
print(f'Current phase: {current_phase}')

# Spec status
spec = root.find('spec')
spec_status = 'none'
if spec is not None:
    spec_status = spec.get('status', 'none')
print(f'Spec status: {spec_status}')

# Task counts
tasks = root.find('tasks')
completed = pending = 0
if tasks is not None:
    completed = len(tasks.findall('task[@status=\"completed\"]'))
    pending = len(tasks.findall('task[@status!=\"completed\"]'))

print(f'Tasks: {completed} completed, {pending} pending')
"
        ;;

    "list-tasks")
        python3 -c "
import xml.etree.ElementTree as ET

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

tasks = root.find('tasks')
if tasks is not None:
    for task in tasks.findall('task'):
        task_id = task.get('id', '')
        status = task.get('status', '')
        agent = task.get('agent', '')

        assign_elem = task.find('assign')
        description = assign_elem.text if assign_elem is not None else 'No description'

        print(f'{task_id}: [{status}] {description} (agent: {agent})')
else:
    print('No tasks found')
"
        ;;

    "log-error-pattern")
        CONTEXT="$1"
        FAILURE_DESCRIPTION="$2"
        SOLUTION="$3"
        KEYWORDS="$4"

        # Validate required parameters
        if [ -z "$CONTEXT" ] || [ -z "$FAILURE_DESCRIPTION" ] || [ -z "$SOLUTION" ] || [ -z "$KEYWORDS" ]; then
            echo "❌ Error: All parameters are required"
            echo "Usage: session-helpers.sh log-error-pattern \"context\" \"failure-description\" \"solution\" \"keywords\""
            exit 1
        fi

        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            echo "❌ Error: No active session found (.context/session-log.xml missing)"
            echo "Run /issue {number} to start orchestration before logging errors"
            exit 1
        fi

        # Generate unique error ID with timestamp
        ERROR_ID="E$(date +%s)"
        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

        python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create manual-errors section
manual_errors = root.find('manual-errors')
if manual_errors is None:
    manual_errors = ET.SubElement(root, 'manual-errors')

# Create new error entry
error = ET.SubElement(manual_errors, 'error')
error.set('id', '$ERROR_ID')
error.set('ts', '$TIMESTAMP')

# Add context
context_elem = ET.SubElement(error, 'context')
context_elem.text = '''$CONTEXT'''

# Add failure description
failure_elem = ET.SubElement(error, 'failure')
failure_elem.text = '''$FAILURE_DESCRIPTION'''

# Add solution
solution_elem = ET.SubElement(error, 'solution')
solution_elem.text = '''$SOLUTION'''

# Add keywords
keywords_elem = ET.SubElement(error, 'keywords')
keywords_elem.text = '$KEYWORDS'

# Add detected-by field
detected_by_elem = ET.SubElement(error, 'detected-by')
detected_by_elem.text = 'human-review'

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
print(f'✅ Error pattern logged: $ERROR_ID')
print(f'📝 Context: $CONTEXT')
print(f'❌ Failure: $FAILURE_DESCRIPTION')
print(f'✅ Solution: $SOLUTION')
print(f'🏷️  Keywords: $KEYWORDS')
"
        ;;

    "checkpoint-errors")
        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            echo "❌ Error: No active session found (.context/session-log.xml missing)"
            echo "Run /issue {number} to start orchestration before logging errors"
            exit 1
        fi

        echo "🔍 Phase transition checkpoint - reviewing error patterns"
        echo ""

        while true; do
            echo -n "Any error patterns to log before continuing? (y/n): "
            read -r response

            case "$response" in
                [yY]|[yY][eE][sS])
                    echo ""
                    echo "📝 Enter error pattern details:"

                    echo -n "Enter context: "
                    read -r context

                    echo -n "Enter failure description: "
                    read -r failure

                    echo -n "Enter solution: "
                    read -r solution

                    echo -n "Enter keywords (comma-separated): "
                    read -r keywords

                    # Validate that all fields have content
                    if [ -z "$context" ] || [ -z "$failure" ] || [ -z "$solution" ] || [ -z "$keywords" ]; then
                        echo "❌ All fields are required. Error pattern not logged."
                        echo ""
                        continue
                    fi

                    # Call the existing log-error-pattern function
                    ERROR_ID="E$(date +%s)"
                    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

                    python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create manual-errors section
manual_errors = root.find('manual-errors')
if manual_errors is None:
    manual_errors = ET.SubElement(root, 'manual-errors')

# Create new error entry
error = ET.SubElement(manual_errors, 'error')
error.set('id', '$ERROR_ID')
error.set('ts', '$TIMESTAMP')

# Add context
context_elem = ET.SubElement(error, 'context')
context_elem.text = '''$context'''

# Add failure description
failure_elem = ET.SubElement(error, 'failure')
failure_elem.text = '''$failure'''

# Add solution
solution_elem = ET.SubElement(error, 'solution')
solution_elem.text = '''$solution'''

# Add keywords
keywords_elem = ET.SubElement(error, 'keywords')
keywords_elem.text = '$keywords'

# Add detected-by field
detected_by_elem = ET.SubElement(error, 'detected-by')
detected_by_elem.text = 'human-review-checkpoint'

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
print(f'✅ Error pattern logged: $ERROR_ID')
"

                    echo ""
                    echo -n "Log another error pattern? (y/n): "
                    read -r another

                    case "$another" in
                        [yY]|[yY][eE][sS])
                            echo ""
                            continue
                            ;;
                        *)
                            break
                            ;;
                    esac
                    ;;
                [nN]|[nN][oO]|done|DONE)
                    break
                    ;;
                *)
                    echo "Please enter 'y' for yes or 'n' for no."
                    ;;
            esac
        done

        echo "✅ Checkpoint complete."
        ;;

    "init-orchestrator-actions")
        # Initialize orchestrator-actions.xml for action logging and enforcement

        if [ -f .context/orchestrator-actions.xml ]; then
            echo "ℹ️  orchestrator-actions.xml already exists"
            exit 0
        fi

        # Create orchestrator-actions.xml with initial structure
        cat > .context/orchestrator-actions.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<orchestrator-actions>
  <!-- Orchestrator action log for phase enforcement tracking -->
  <!-- Schema: action[@id, @ts, @phase] -> tool, description, authorized, [file|agent] -->
</orchestrator-actions>
EOF

        echo "✅ Created .context/orchestrator-actions.xml"
        ;;

    "log-sync-event")
        # Log sync operation event to session-log.xml (Issue #76, #87)
        # Now with event deduplication to prevent session-log bloat
        # Usage: session-helpers.sh log-sync-event EVENT_TYPE BASE_BRANCH METHOD [ADDITIONAL_DATA]

        EVENT_TYPE="$1"
        BASE_BRANCH="$2"
        METHOD="$3"
        ADDITIONAL_DATA="${4:-}"

        # Validate required parameters
        if [ -z "$EVENT_TYPE" ] || [ -z "$BASE_BRANCH" ]; then
            echo "❌ Error: EVENT_TYPE and BASE_BRANCH are required"
            echo "Usage: session-helpers.sh log-sync-event EVENT_TYPE BASE_BRANCH METHOD [ADDITIONAL_DATA]"
            echo "EVENT_TYPE: SYNC_INITIATED | SYNC_COMPLETE | SYNC_FAILED | CONFLICT_DETECTED"
            exit 1
        fi

        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            # Not in an orchestrated context, skip logging
            return 0
        fi

        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

        python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create events section
events = root.find('events')
if events is None:
    events = ET.SubElement(root, 'events')

# Calculate event fingerprint for deduplication
fingerprint = '$EVENT_TYPE:$BASE_BRANCH:$METHOD'

# Search for existing event with matching fingerprint
existing_event = None
for event in events.findall('event'):
    event_type = event.find('type')
    if event_type is None:
        continue

    details = event.find('details')
    if details is None:
        continue

    base_branch = details.find('base_branch')
    method = details.find('method')

    base_branch_text = base_branch.text if base_branch is not None else ''
    method_text = method.text if method is not None else ''

    event_fingerprint = f\"{event_type.text}:{base_branch_text}:{method_text}\"

    if event_fingerprint == fingerprint:
        existing_event = event
        break

if existing_event is not None:
    # Update existing event with deduplication
    attempts = int(existing_event.get('attempts', '1'))
    existing_event.set('attempts', str(attempts + 1))
    existing_event.set('last', '$TIMESTAMP')
    print(f'✅ Event deduplicated: $EVENT_TYPE (attempts={attempts + 1})')
else:
    # Create new event
    EVENT_ID = 'SYNC_' + str(int(datetime.now().timestamp()))
    event = ET.SubElement(events, 'event')
    event.set('id', EVENT_ID)
    event.set('ts', '$TIMESTAMP')
    event.set('attempts', '1')

    # Add event type
    event_type = ET.SubElement(event, 'type')
    event_type.text = '$EVENT_TYPE'

    # Add details
    details = ET.SubElement(event, 'details')

    base_branch = ET.SubElement(details, 'base_branch')
    base_branch.text = '$BASE_BRANCH'

    if '$METHOD':
        method = ET.SubElement(details, 'method')
        method.text = '$METHOD'

    if '$ADDITIONAL_DATA':
        additional = ET.SubElement(details, 'additional')
        additional.text = '''$ADDITIONAL_DATA'''

    print(f'✅ Sync event logged: $EVENT_TYPE')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null || echo "⚠️  Warning: Could not write sync event (non-critical)"
        ;;

    "log-conflict-event")
        # Log conflict detection event to session-log.xml (Issue #76, #87)
        # Now with event deduplication to prevent session-log bloat
        # Usage: session-helpers.sh log-conflict-event BASE_BRANCH CONFLICTING_FILES RESOLUTION_STATUS

        BASE_BRANCH="$1"
        CONFLICTING_FILES="$2"
        RESOLUTION_STATUS="${3:-pending}"

        # Validate required parameters
        if [ -z "$BASE_BRANCH" ]; then
            echo "❌ Error: BASE_BRANCH is required"
            echo "Usage: session-helpers.sh log-conflict-event BASE_BRANCH CONFLICTING_FILES [RESOLUTION_STATUS]"
            exit 1
        fi

        # Check if session log exists
        if [ ! -f .context/session-log.xml ]; then
            # Not in an orchestrated context, skip logging
            return 0
        fi

        TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

        python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create events section
events = root.find('events')
if events is None:
    events = ET.SubElement(root, 'events')

# Calculate event fingerprint (conflicts deduplicated per branch)
fingerprint = 'CONFLICT_DETECTED:$BASE_BRANCH'

# Search for existing conflict event with matching fingerprint
existing_event = None
for event in events.findall('event'):
    event_type = event.find('type')
    if event_type is None or event_type.text != 'CONFLICT_DETECTED':
        continue

    details = event.find('details')
    if details is None:
        continue

    base_branch = details.find('base_branch')
    if base_branch is None:
        continue

    event_fingerprint = f\"CONFLICT_DETECTED:{base_branch.text}\"

    if event_fingerprint == fingerprint:
        existing_event = event
        break

if existing_event is not None:
    # Update existing conflict event with deduplication
    attempts = int(existing_event.get('attempts', '1'))
    existing_event.set('attempts', str(attempts + 1))
    existing_event.set('last', '$TIMESTAMP')

    # Update files list (append new conflicts)
    details = existing_event.find('details')
    files = details.find('files')
    if files is not None:
        existing_files = set(files.text.split()) if files.text else set()
        new_files = set('$CONFLICTING_FILES'.split()) if '$CONFLICTING_FILES' else set()
        all_files = existing_files | new_files
        files.text = ' '.join(sorted(all_files))

    print(f'✅ Conflict event deduplicated (attempts={attempts + 1})')
else:
    # Create new conflict event
    EVENT_ID = 'CONFLICT_' + str(int(datetime.now().timestamp()))
    event = ET.SubElement(events, 'event')
    event.set('id', EVENT_ID)
    event.set('ts', '$TIMESTAMP')
    event.set('attempts', '1')

    # Add event type
    event_type = ET.SubElement(event, 'type')
    event_type.text = 'CONFLICT_DETECTED'

    # Add details
    details = ET.SubElement(event, 'details')

    base_branch = ET.SubElement(details, 'base_branch')
    base_branch.text = '$BASE_BRANCH'

    files = ET.SubElement(details, 'files')
    files.text = '''$CONFLICTING_FILES'''

    resolution = ET.SubElement(details, 'resolution_status')
    resolution.text = '$RESOLUTION_STATUS'

    print(f'✅ Conflict event logged')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null || echo "⚠️  Warning: Could not write conflict event (non-critical)"
        ;;

    *)
        echo "Usage: session-helpers.sh COMMAND [args...]"
        echo ""
        echo "Commands:"
        echo "  start-phase PHASE_NAME [--bypass-checkpoint]  Start new orchestration phase with optional checkpoint"
        echo "  end-phase PHASE_NAME                Complete current phase"
        echo "  update-spec STATUS                  Update spec status (draft|finalized)"
        echo "  show-status                         Display current session status"
        echo "  list-tasks                          List all tasks with status"
        echo "  log-error-pattern CONTEXT FAILURE SOLUTION KEYWORDS"
        echo "                                      Log manual error pattern to session"
        echo "  checkpoint-errors                   Interactive error pattern logging for phase transitions"
        echo "  init-orchestrator-actions           Initialize orchestrator-actions.xml for action logging"
        echo "  log-sync-event EVENT_TYPE BASE_BRANCH METHOD [DATA]"
        echo "                                      Log sync operation event (Issue #76)"
        echo "  log-conflict-event BASE_BRANCH FILES [STATUS]"
        echo "                                      Log conflict detection event (Issue #76)"
        echo ""
        echo "Examples:"
        echo "  session-helpers.sh start-phase implementation"
        echo "  session-helpers.sh start-phase compact --bypass-checkpoint"
        echo "  session-helpers.sh update-spec finalized"
        echo "  session-helpers.sh show-status"
        echo "  session-helpers.sh log-error-pattern \"npm install\" \"permission denied\" \"use sudo\" \"npm,permissions,install\""
        echo "  session-helpers.sh checkpoint-errors"
        echo "  session-helpers.sh log-sync-event SYNC_INITIATED main rebase"
        echo "  session-helpers.sh log-conflict-event main \"file1.sh file2.md\" pending"
        exit 1
        ;;
esac