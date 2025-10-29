#!/bin/bash
# Orchestrator Manager - Deterministic State Machine for Hierarchical Orchestration
#
# PURPOSE:
#   Coordinates hierarchical orchestration via deterministic state machine pattern.
#   Isolates side effects from pure state logic (Factor 12: Stateless Reducer).
#
# 12-FACTOR COMPLIANCE:
#   - Factor 8: Own Control Flow (deterministic state machine, no LLM-dependent branching)
#   - Factor 12: Stateless Reducer (pure functions for state transitions)
#
# OPERATIONS:
#   spawn <issue>     - Spawn issue-orchestrator for specific issue
#   monitor           - Check status of active orchestrations
#   update            - Update roadmap based on current state
#   complete <issue>  - Mark issue as completed, move to history
#   status            - Display current orchestration status
#
# USAGE:
#   scripts/orchestrator-manager.sh spawn 67
#   scripts/orchestrator-manager.sh monitor
#   scripts/orchestrator-manager.sh update
#   scripts/orchestrator-manager.sh status
#
# STATE FILE:
#   .orchestration/active-orchestrations.xml (single source of truth)

set -euo pipefail

OPERATION="${1:-status}"
ISSUE_NUM="${2:-}"
STATE_FILE=".orchestration/active-orchestrations.xml"
ROADMAP_FILE=".orchestration/roadmap.md"

# Check for --state-file flag in arguments (applies to all operations)
PREV_ARG=""
for arg in "$@"; do
    if [[ "$arg" == --state-file=* ]]; then
        STATE_FILE="${arg#--state-file=}"
    elif [[ "$PREV_ARG" == "--state-file" ]]; then
        STATE_FILE="$arg"
    fi
    PREV_ARG="$arg"
done

# Initialize variables for flag-based commands
SPAWN_STATE_FILE=""
SPAWN_ISSUE=""
SPAWN_TITLE=""
SPAWN_PRIORITY=""
SPAWN_WORKTREE=""
SPAWN_LABELS=""

# Parse flags for spawn command if present
if [ "$OPERATION" = "spawn" ] && [ "$#" -gt 1 ]; then
    if [[ "${2:-}" == --* ]]; then
        # Flag-based spawn

        shift  # Skip 'spawn'
        while [[ $# -gt 0 ]]; do
            case "$1" in
                --state-file)
                    SPAWN_STATE_FILE="$2"
                    shift 2
                    ;;
                --issue)
                    SPAWN_ISSUE="$2"
                    ISSUE_NUM="$2"  # Also set ISSUE_NUM for compatibility
                    shift 2
                    ;;
                --title)
                    SPAWN_TITLE="$2"
                    shift 2
                    ;;
                --priority)
                    SPAWN_PRIORITY="$2"
                    shift 2
                    ;;
                --worktree)
                    SPAWN_WORKTREE="$2"
                    shift 2
                    ;;
                --labels)
                    SPAWN_LABELS="$2"
                    shift 2
                    ;;
                *)
                    shift
                    ;;
            esac
        done

        # Use custom state file if provided
        if [ -n "$SPAWN_STATE_FILE" ]; then
            STATE_FILE="$SPAWN_STATE_FILE"
        fi
    fi
fi

# Ensure state file exists
if [ ! -f "$STATE_FILE" ]; then
    echo "❌ Error: State file not found: $STATE_FILE"
    echo "Run from project root with initialized orchestration system"
    exit 1
fi

# ============================================================================
# PURE FUNCTIONS - State Transitions (Factor 12)
# ============================================================================

# Pure function: Add new orchestration to state
# Input: issue_number, priority, title, worktree_path
# Output: Updated XML (written to state file)
orchestration_spawn() {
    local issue="$1"
    local priority="$2"
    local title="$3"
    local worktree="$4"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    python3 "$(dirname "$0")/orchestrator_lib.py" spawn "$STATE_FILE" "$issue" "$priority" "$title" "$worktree" "$timestamp"
}

# Pure function: Update orchestration progress
# Input: issue_number, phase, tasks_completed, tasks_total, current_task
orchestration_update_progress() {
    local issue="$1"
    local phase="$2"
    local tasks_completed="$3"
    local tasks_total="$4"
    local current_task="$5"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    python3 "$(dirname "$0")/orchestrator_lib.py" update "$STATE_FILE" "$issue" "$phase" "$tasks_completed" "$tasks_total" "$current_task" "$timestamp"
}
orchestration_complete() {
    local issue="$1"
    local pr_number="${2:-}"
    local cycle_time_input="${3:-}"
    local outcome="${4:-success}"
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    
    # Calculate cycle time if not provided
    local cycle_time="${cycle_time_input}"
    if [ -z "$cycle_time" ]; then
        cycle_time=0
    fi
    
    python3 "$(dirname "$0")/orchestrator_lib.py" complete "$STATE_FILE" "$issue" "$pr_number" "$cycle_time" "$outcome" "$timestamp"
}

# ============================================================================
# DETERMINISTIC STATE MACHINE (Factor 8)
# ============================================================================

# Parse flags for update and complete commands if present
if [ "$OPERATION" = "update" ] && [ "$#" -gt 1 ]; then
    # Check if using flag-based syntax
    if [[ "${2:-}" == --* ]]; then
        # Flag-based update for orchestration progress
        OPERATION="update-progress"
        UPDATE_STATE_FILE=""
        UPDATE_ISSUE=""
        UPDATE_PHASE=""
        UPDATE_TASKS_COMPLETED=""
        UPDATE_TASKS_TOTAL=""
        UPDATE_CURRENT_TASK=""

        while [[ $# -gt 0 ]]; do
            case "$1" in
                --state-file)
                    UPDATE_STATE_FILE="$2"
                    shift 2
                    ;;
                --issue)
                    UPDATE_ISSUE="$2"
                    shift 2
                    ;;
                --phase)
                    UPDATE_PHASE="$2"
                    shift 2
                    ;;
                --tasks-completed)
                    UPDATE_TASKS_COMPLETED="$2"
                    shift 2
                    ;;
                --tasks-total)
                    UPDATE_TASKS_TOTAL="$2"
                    shift 2
                    ;;
                --current-task)
                    UPDATE_CURRENT_TASK="$2"
                    shift 2
                    ;;
                update)
                    shift
                    ;;
                *)
                    shift
                    ;;
            esac
        done

        # Use custom state file if provided
        if [ -n "$UPDATE_STATE_FILE" ]; then
            STATE_FILE="$UPDATE_STATE_FILE"
        fi
    fi
elif [ "$OPERATION" = "complete" ] && [ "$#" -gt 2 ]; then
    # Parse complete command flags
    COMPLETE_STATE_FILE=""
    COMPLETE_ISSUE="$ISSUE_NUM"
    COMPLETE_PR_NUMBER=""
    COMPLETE_OUTCOME=""
    COMPLETE_CYCLE_TIME=""

    shift  # Skip 'complete'
    if [ -n "$ISSUE_NUM" ] && [[ "$ISSUE_NUM" != --* ]]; then
        shift  # Skip issue number
    fi

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --state-file)
                COMPLETE_STATE_FILE="$2"
                shift 2
                ;;
            --issue)
                COMPLETE_ISSUE="$2"
                shift 2
                ;;
            --pr-number)
                COMPLETE_PR_NUMBER="$2"
                shift 2
                ;;
            --outcome)
                COMPLETE_OUTCOME="$2"
                shift 2
                ;;
            --cycle-time-minutes)
                COMPLETE_CYCLE_TIME="$2"
                shift 2
                ;;
            *)
                shift
                ;;
        esac
    done

    # Use custom state file if provided
    if [ -n "$COMPLETE_STATE_FILE" ]; then
        STATE_FILE="$COMPLETE_STATE_FILE"
    fi
fi

case "$OPERATION" in
    update-progress)
        # Update orchestration progress with flags
        if [ -z "$UPDATE_ISSUE" ]; then
            echo "❌ Error: --issue required for update operation"
            exit 1
        fi

        orchestration_update_progress \
            "$UPDATE_ISSUE" \
            "${UPDATE_PHASE:-discussion}" \
            "${UPDATE_TASKS_COMPLETED:-0}" \
            "${UPDATE_TASKS_TOTAL:-0}" \
            "${UPDATE_CURRENT_TASK:-Initializing}"
        ;;

    spawn)
        # Deterministic spawning logic
        if [ -z "$ISSUE_NUM" ]; then
            echo "❌ Error: Issue number required for spawn operation"
            echo "Usage: $0 spawn <issue_number>"
            exit 1
        fi

        echo "🚀 Spawning issue-orchestrator for issue #$ISSUE_NUM..."

        # Check capacity
        ACTIVE_COUNT=$(python3 "$(dirname "$0")/orchestrator_lib.py" active_count "$STATE_FILE")

        MAX_CONCURRENT=$(python3 "$(dirname "$0")/orchestrator_lib.py" max_concurrent "$STATE_FILE")

        if [ "$ACTIVE_COUNT" -ge "$MAX_CONCURRENT" ]; then
            echo "⚠️  At capacity: $ACTIVE_COUNT/$MAX_CONCURRENT active orchestrations"
            echo "Cannot spawn new orchestrator. Wait for completion or increase max_concurrent."
            exit 1
        fi

        # Fetch issue details from GitHub or use provided values
        if [ -n "$SPAWN_TITLE" ]; then
            ISSUE_TITLE="$SPAWN_TITLE"
        else
            ISSUE_DATA=$(gh issue view "$ISSUE_NUM" --json title,labels 2>/dev/null || echo "{}")
            ISSUE_TITLE=$(echo "$ISSUE_DATA" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data.get('title', 'Unknown issue'))")
        fi

        # Determine priority from labels or use provided value
        if [ -n "$SPAWN_PRIORITY" ]; then
            PRIORITY="$SPAWN_PRIORITY"
        else
            PRIORITY="medium"  # Default
            if echo "$ISSUE_DATA" | grep -q "critical"; then
                PRIORITY="critical"
            elif echo "$ISSUE_DATA" | grep -q "high"; then
                PRIORITY="high"
            elif echo "$ISSUE_DATA" | grep -q "low"; then
                PRIORITY="low"
            fi
        fi

        # Determine worktree path or use provided value
        if [ -n "$SPAWN_WORKTREE" ]; then
            WORKTREE_PATH="$SPAWN_WORKTREE"
        else
            ISSUE_SLUG=$(echo "$ISSUE_TITLE" | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | head -c 30)
            WORKTREE_PATH="worktrees/issue-${ISSUE_NUM}-${ISSUE_SLUG}"
        fi

        # Spawn orchestration (pure state update)
        orchestration_spawn "$ISSUE_NUM" "$PRIORITY" "$ISSUE_TITLE" "$WORKTREE_PATH"

        echo "✅ Issue-orchestrator spawned for #$ISSUE_NUM"
        echo "   Title: $ISSUE_TITLE"
        echo "   Priority: $PRIORITY"
        echo "   Worktree: $WORKTREE_PATH"
        echo "   Active: $((ACTIVE_COUNT + 1))/$MAX_CONCURRENT"
        ;;

    monitor)
        # Deterministic monitoring loop
        echo "🔍 Monitoring active orchestrations..."

        ACTIVE_ISSUES=$(python3 "$(dirname "$0")/orchestrator_lib.py" active_issues "$STATE_FILE")

        if [ -z "$ACTIVE_ISSUES" ]; then
            echo "   No active orchestrations"
        else
            echo "$ACTIVE_ISSUES" | while IFS='|' read -r issue status phase percent task; do
                echo "   Issue #$issue: [$phase] $percent% - $task"
            done
        fi
        ;;

    update)
        # Deterministic roadmap update
        echo "📝 Updating roadmap from orchestration state..."

        # This would read active-orchestrations.xml and update roadmap.md
        # For now, just report what would be updated

        python3 "$(dirname "$0")/orchestrator_lib.py" roadmap_status "$STATE_FILE"

        echo ""
        echo "✅ Roadmap update preview complete"
        echo "   (Actual roadmap.md update would happen here)"
        ;;

    complete)
        # Mark orchestration as complete
        # Use COMPLETE_ISSUE if set from flags, otherwise ISSUE_NUM
        ISSUE_TO_COMPLETE="${COMPLETE_ISSUE:-$ISSUE_NUM}"

        if [ -z "$ISSUE_TO_COMPLETE" ]; then
            echo "❌ Error: Issue number required for complete operation"
            echo "Usage: $0 complete <issue_number> [--pr-number N] [--outcome success|failure] [--cycle-time-minutes N]"
            exit 1
        fi

        echo "✅ Completing orchestration for issue #$ISSUE_TO_COMPLETE..."
        orchestration_complete "$ISSUE_TO_COMPLETE" "$COMPLETE_PR_NUMBER" "$COMPLETE_CYCLE_TIME" "$COMPLETE_OUTCOME"
        ;;

    status)
        python3 "$(dirname "$0")/orchestrator_lib.py" status "$STATE_FILE"
        ;;

    *)
        echo "❌ Unknown operation: $OPERATION"
        echo ""
        echo "Usage: $0 <operation> [args]"
        echo ""
        echo "Operations:"
        echo "  spawn <issue>  - Spawn issue-orchestrator for specific issue"
        echo "  monitor        - Check status of active orchestrations"
        echo "  update         - Update roadmap based on current state"
        echo "  complete <issue> - Mark issue as completed"
        echo "  status         - Display orchestration status (default)"
        echo ""
        exit 1
        ;;
esac
