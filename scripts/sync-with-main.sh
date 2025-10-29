#!/bin/bash

# Sync with Main Script
# Interactive script to safely sync issue branch with origin/main
# Part of fix for Issue #76: Prevent silent PR reversions from merge conflicts

set -euo pipefail

# Colors for output
readonly GREEN="\033[0;32m"
readonly RED="\033[1;31m"
readonly YELLOW="\033[1;33m"
readonly BLUE="\033[1;34m"
readonly RESET="\033[0m"

# ============================================================================
# Configuration
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE_BRANCH="${1:-main}"
DRY_RUN="${DRY_RUN:-false}"
AUTO_RESOLVE="${AUTO_RESOLVE:-false}"

# ============================================================================
# Load Dependencies
# ============================================================================

# Source git-sync-helpers library
if [ -f "$SCRIPT_DIR/lib/git-sync-helpers.sh" ]; then
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/lib/git-sync-helpers.sh"
elif [ -f ~/.claude/scripts/lib/git-sync-helpers.sh ]; then
    # shellcheck source=/dev/null
    source ~/.claude/scripts/lib/git-sync-helpers.sh
else
    echo -e "${RED}❌ ERROR: git-sync-helpers.sh library not found${RESET}"
    echo -e "${BLUE}ℹ️  Expected location: scripts/lib/git-sync-helpers.sh${RESET}"
    exit 1
fi

# Source session-helpers for event logging (optional)
SESSION_HELPERS_AVAILABLE=false
if [ -f "$SCRIPT_DIR/session-helpers.sh" ]; then
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/session-helpers.sh"
    SESSION_HELPERS_AVAILABLE=true
elif [ -f ~/.claude/scripts/session-helpers.sh ]; then
    # shellcheck source=/dev/null
    source ~/.claude/scripts/session-helpers.sh
    SESSION_HELPERS_AVAILABLE=true
fi

# ============================================================================
# Helper Functions
# ============================================================================

log_sync_event() {
    if [ "$SESSION_HELPERS_AVAILABLE" = true ] && [ -f .context/session-log.xml ]; then
        # Use session-helpers if available
        if declare -f log_sync_event_xml &>/dev/null; then
            log_sync_event_xml "$@"
        fi
    fi
}

show_banner() {
    cat <<EOF
${BLUE}╔══════════════════════════════════════════════════════════════╗
║                  Sync with Main Workflow                     ║
║          Safe branch synchronization with origin/main        ║
╚══════════════════════════════════════════════════════════════╝${RESET}

EOF
}

confirm_action() {
    local prompt="$1"
    local response

    if [ "$AUTO_RESOLVE" = true ]; then
        echo -e "${BLUE}ℹ️  AUTO_RESOLVE=true, auto-confirming: $prompt${RESET}"
        return 0
    fi

    while true; do
        echo -ne "${YELLOW}$prompt [y/N]: ${RESET}"
        read -r response
        case "$response" in
            [Yy]* ) return 0;;
            [Nn]* ) return 1;;
            "" ) return 1;;
            * ) echo "Please answer yes or no.";;
        esac
    done
}

# ============================================================================
# Main Sync Logic
# ============================================================================

perform_sync() {
    local sync_method="$1"
    local current_branch
    current_branch=$(git branch --show-current)

    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${YELLOW}🔄 Starting sync with origin/$BASE_BRANCH using method: $sync_method${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

    # Log sync initiation
    log_sync_event "SYNC_INITIATED" "$BASE_BRANCH" "$sync_method"

    # Fetch latest changes
    echo -e "${BLUE}ℹ️  Fetching latest changes from origin/$BASE_BRANCH...${RESET}"
    if ! git fetch origin "$BASE_BRANCH"; then
        echo -e "${RED}❌ Failed to fetch from origin/$BASE_BRANCH${RESET}"
        log_sync_event "SYNC_FAILED" "$BASE_BRANCH" "$sync_method" "fetch_failed"
        return 1
    fi

    # Perform sync based on method
    local success=true
    local conflicts_detected=false

    case "$sync_method" in
        "rebase")
            echo -e "${BLUE}ℹ️  Attempting rebase onto origin/$BASE_BRANCH...${RESET}"

            if [ "$DRY_RUN" = true ]; then
                echo -e "${YELLOW}[DRY RUN] Would execute: git rebase origin/$BASE_BRANCH${RESET}"
            else
                if git rebase "origin/$BASE_BRANCH"; then
                    echo -e "${GREEN}✅ Rebase completed successfully${RESET}"
                else
                    conflicts_detected=true
                    success=false
                    echo -e "${RED}⚠️  Rebase conflicts detected${RESET}"

                    # Show conflicting files
                    echo -e "${BLUE}ℹ️  Conflicting files:${RESET}"
                    git diff --name-only --diff-filter=U | while read -r file; do
                        echo -e "${YELLOW}   - $file${RESET}"
                    done

                    log_sync_event "CONFLICT_DETECTED" "$BASE_BRANCH" "$sync_method"

                    # Provide resolution guidance
                    echo ""
                    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
                    echo -e "${YELLOW}⚠️  Manual conflict resolution required${RESET}"
                    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
                    echo -e "${BLUE}Steps to resolve:${RESET}"
                    echo -e "${BLUE}  1. Edit conflicting files (listed above)${RESET}"
                    echo -e "${BLUE}  2. Remove conflict markers (<<<<<<<, =======, >>>>>>>)${RESET}"
                    echo -e "${BLUE}  3. Stage resolved files: ${YELLOW}git add <file>${RESET}"
                    echo -e "${BLUE}  4. Continue rebase: ${YELLOW}git rebase --continue${RESET}"
                    echo -e "${BLUE}  5. Or abort: ${YELLOW}git rebase --abort${RESET}"
                    echo ""

                    if confirm_action "Abort rebase and try merge instead?"; then
                        git rebase --abort
                        perform_sync "merge"
                    fi

                    return 1
                fi
            fi
            ;;

        "merge")
            echo -e "${BLUE}ℹ️  Attempting merge with origin/$BASE_BRANCH...${RESET}"

            if [ "$DRY_RUN" = true ]; then
                echo -e "${YELLOW}[DRY RUN] Would execute: git merge origin/$BASE_BRANCH${RESET}"
            else
                if git merge "origin/$BASE_BRANCH" --no-edit; then
                    echo -e "${GREEN}✅ Merge completed successfully${RESET}"
                else
                    conflicts_detected=true
                    success=false
                    echo -e "${RED}⚠️  Merge conflicts detected${RESET}"

                    # Show conflicting files
                    echo -e "${BLUE}ℹ️  Conflicting files:${RESET}"
                    git diff --name-only --diff-filter=U | while read -r file; do
                        echo -e "${YELLOW}   - $file${RESET}"
                    done

                    log_sync_event "CONFLICT_DETECTED" "$BASE_BRANCH" "$sync_method"

                    # Provide resolution guidance
                    echo ""
                    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
                    echo -e "${YELLOW}⚠️  Manual conflict resolution required${RESET}"
                    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
                    echo -e "${BLUE}Steps to resolve:${RESET}"
                    echo -e "${BLUE}  1. Edit conflicting files (listed above)${RESET}"
                    echo -e "${BLUE}  2. Remove conflict markers (<<<<<<<, =======, >>>>>>>)${RESET}"
                    echo -e "${BLUE}  3. Stage resolved files: ${YELLOW}git add <file>${RESET}"
                    echo -e "${BLUE}  4. Complete merge: ${YELLOW}git commit${RESET}"
                    echo -e "${BLUE}  5. Or abort: ${YELLOW}git merge --abort${RESET}"
                    echo ""

                    return 1
                fi
            fi
            ;;

        "manual")
            echo -e "${YELLOW}⚠️  Manual sync required${RESET}"
            echo -e "${BLUE}ℹ️  Choose your preferred method:${RESET}"
            echo -e "${BLUE}     - Rebase: ${YELLOW}git rebase origin/$BASE_BRANCH${RESET}"
            echo -e "${BLUE}     - Merge: ${YELLOW}git merge origin/$BASE_BRANCH${RESET}"
            echo -e "${BLUE}     - Interactive rebase: ${YELLOW}git rebase -i origin/$BASE_BRANCH${RESET}"
            return 2
            ;;
    esac

    # Log completion
    if [ "$success" = true ]; then
        log_sync_event "SYNC_COMPLETE" "$BASE_BRANCH" "$sync_method" "success"

        echo ""
        echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
        echo -e "${GREEN}✅ Sync completed successfully${RESET}"
        echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
        echo -e "${BLUE}ℹ️  Branch ${YELLOW}$current_branch${BLUE} is now synced with ${YELLOW}origin/$BASE_BRANCH${RESET}"

        # Show new status
        echo ""
        get_divergence_summary "$BASE_BRANCH"

        return 0
    else
        log_sync_event "SYNC_FAILED" "$BASE_BRANCH" "$sync_method" "conflicts"
        return 1
    fi
}

# ============================================================================
# Main Entry Point
# ============================================================================

main() {
    show_banner

    # Verify we're in a git repository
    if ! git rev-parse --git-dir >/dev/null 2>&1; then
        echo -e "${RED}❌ ERROR: Not in a git repository${RESET}"
        exit 1
    fi

    # Verify we're on a branch
    local current_branch
    current_branch=$(git branch --show-current 2>/dev/null)
    if [ -z "$current_branch" ]; then
        echo -e "${RED}❌ ERROR: Not on a branch (detached HEAD?)${RESET}"
        exit 1
    fi

    # Show current status
    echo -e "${BLUE}ℹ️  Current branch: ${YELLOW}$current_branch${RESET}"
    echo -e "${BLUE}ℹ️  Base branch: ${YELLOW}origin/$BASE_BRANCH${RESET}"
    echo ""

    # Check branch staleness
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${YELLOW}📊 Checking branch status...${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

    local staleness_output
    staleness_output=$(check_branch_staleness "$BASE_BRANCH")
    local staleness_exit=$?
    eval "$staleness_output"

    echo -e "${BLUE}ℹ️  Status: ${YELLOW}$STATUS${RESET}"
    echo -e "${BLUE}ℹ️  Commits behind: ${YELLOW}$COMMITS_BEHIND${RESET}"
    echo -e "${BLUE}ℹ️  Commits ahead: ${YELLOW}$COMMITS_AHEAD${RESET}"
    echo ""

    # Handle based on status
    case "$STATUS" in
        "up-to-date")
            echo -e "${GREEN}✅ Branch is already up to date with origin/$BASE_BRANCH${RESET}"
            echo -e "${BLUE}ℹ️  No sync required${RESET}"
            exit 0
            ;;

        "behind")
            echo -e "${YELLOW}⚠️  Branch is behind origin/$BASE_BRANCH${RESET}"

            # Check for potential conflicts
            echo -e "${BLUE}ℹ️  Checking for potential merge conflicts...${RESET}"
            if detect_merge_conflicts "$BASE_BRANCH" >/dev/null 2>&1; then
                echo -e "${GREEN}✅ No merge conflicts detected${RESET}"
                echo -e "${BLUE}ℹ️  Rebase should be safe${RESET}"

                if confirm_action "Proceed with rebase?"; then
                    perform_sync "rebase"
                else
                    echo -e "${YELLOW}ℹ️  Sync cancelled by user${RESET}"
                    exit 0
                fi
            else
                echo -e "${RED}⚠️  Merge conflicts likely${RESET}"
                echo -e "${YELLOW}ℹ️  Merge is safer than rebase when conflicts are expected${RESET}"

                if confirm_action "Proceed with merge?"; then
                    perform_sync "merge"
                else
                    echo -e "${YELLOW}ℹ️  Sync cancelled by user${RESET}"
                    exit 0
                fi
            fi
            ;;

        "diverged")
            echo -e "${RED}⚠️  Branch has diverged from origin/$BASE_BRANCH${RESET}"
            echo -e "${YELLOW}ℹ️  This requires manual intervention${RESET}"
            echo ""
            echo -e "${BLUE}Choose sync method:${RESET}"
            echo -e "${BLUE}  1. Rebase (rewrites history, cleaner but riskier)${RESET}"
            echo -e "${BLUE}  2. Merge (preserves history, safer for diverged branches)${RESET}"
            echo -e "${BLUE}  3. Manual (you choose the commands)${RESET}"
            echo ""

            local choice
            echo -ne "${YELLOW}Enter choice [1-3]: ${RESET}"
            read -r choice

            case "$choice" in
                1)
                    if confirm_action "Proceed with rebase? This will rewrite history"; then
                        perform_sync "rebase"
                    fi
                    ;;
                2)
                    if confirm_action "Proceed with merge?"; then
                        perform_sync "merge"
                    fi
                    ;;
                3)
                    perform_sync "manual"
                    ;;
                *)
                    echo -e "${YELLOW}ℹ️  Invalid choice. Exiting.${RESET}"
                    exit 0
                    ;;
            esac
            ;;

        "unknown")
            echo -e "${RED}❌ Cannot determine branch status${RESET}"
            if [ -n "${ERROR:-}" ]; then
                echo -e "${RED}   Error: $ERROR${RESET}"
            fi
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
