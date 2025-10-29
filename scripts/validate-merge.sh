#!/bin/bash

# Validate Merge Script
# Post-merge validation to ensure PR changes are present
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
PR_NUMBER="${1:-}"
BASE_BRANCH="${2:-main}"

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

# ============================================================================
# Helper Functions
# ============================================================================

show_banner() {
    cat <<EOF
${BLUE}╔══════════════════════════════════════════════════════════════╗
║              Post-Merge Validation Workflow                  ║
║       Verify PR changes survived merge without reversions    ║
╚══════════════════════════════════════════════════════════════╝${RESET}

EOF
}

show_usage() {
    cat <<EOF
Usage: $0 <pr_number> [base_branch]

Arguments:
  pr_number     - GitHub PR number to validate
  base_branch   - Base branch to check against (default: main)

Description:
  Validates that all changes from a PR are present after merge.
  Detects silent reversions caused by improper conflict resolution.

Examples:
  $0 213                  # Validate PR #213 against main
  $0 213 develop          # Validate PR #213 against develop

Exit Codes:
  0 - All PR changes verified present
  1 - Some changes missing (potential reversion)
  2 - Cannot validate (missing PR, git errors, etc.)

Part of Issue #76: Prevent silent PR reversions
EOF
}

# ============================================================================
# Validation Logic
# ============================================================================

perform_validation() {
    local pr_number="$1"
    local base_branch="$2"

    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo -e "${YELLOW}🔍 Validating PR #$pr_number against $base_branch${RESET}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
    echo ""

    # Fetch latest from base branch
    echo -e "${BLUE}ℹ️  Fetching latest from origin/$base_branch...${RESET}"
    if ! git fetch origin "$base_branch" &>/dev/null; then
        echo -e "${RED}❌ Failed to fetch from origin/$base_branch${RESET}"
        return 2
    fi

    # Verify PR changes using library function
    echo -e "${BLUE}ℹ️  Verifying PR changes are present...${RESET}"
    local verification_output
    verification_output=$(verify_pr_changes "$pr_number" "$base_branch")
    local verification_exit=$?

    # Parse output
    eval "$verification_output"

    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"

    case "$verification_exit" in
        0)
            # All changes verified
            echo -e "${GREEN}✅ Validation PASSED${RESET}"
            echo ""
            echo -e "${GREEN}All PR changes are present in the merge commit${RESET}"
            echo -e "${BLUE}ℹ️  Merge commit: ${YELLOW}$MERGE_COMMIT${RESET}"
            echo -e "${BLUE}ℹ️  Verification method: ${YELLOW}$VERIFICATION_METHOD${RESET}"
            echo ""
            echo -e "${GREEN}No silent reversions detected.${RESET}"
            echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
            return 0
            ;;

        1)
            # Some changes missing
            echo -e "${RED}❌ Validation FAILED${RESET}"
            echo ""
            echo -e "${RED}⚠️  Some PR changes are MISSING from the merge!${RESET}"
            echo ""
            echo -e "${YELLOW}This indicates a potential silent reversion.${RESET}"
            echo -e "${BLUE}ℹ️  Merge commit: ${YELLOW}$MERGE_COMMIT${RESET}"
            echo ""
            echo -e "${RED}Missing changes in files:${RESET}"
            echo "$MISSING_CHANGES" | tr ' ' '\n' | while read -r file; do
                echo -e "${YELLOW}   - $file${RESET}"
            done
            echo ""
            echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
            echo -e "${YELLOW}Recommended Actions:${RESET}"
            echo -e "${BLUE}1. Inspect merge commit:${RESET}"
            echo -e "${YELLOW}   git show $MERGE_COMMIT${RESET}"
            echo ""
            echo -e "${BLUE}2. Compare PR diff with merge:${RESET}"
            echo -e "${YELLOW}   gh pr view $pr_number --json files${RESET}"
            echo -e "${YELLOW}   git diff $MERGE_COMMIT^..$MERGE_COMMIT${RESET}"
            echo ""
            echo -e "${BLUE}3. If changes were lost:${RESET}"
            echo -e "${YELLOW}   a. Create revert commit:${RESET}"
            echo -e "${YELLOW}      git revert $MERGE_COMMIT${RESET}"
            echo -e "${YELLOW}   b. Re-apply PR with proper conflict resolution${RESET}"
            echo -e "${YELLOW}   c. Use sync-with-main.sh before future PRs${RESET}"
            echo ""
            echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
            return 1
            ;;

        2)
            # Cannot validate
            echo -e "${YELLOW}⚠️  Validation SKIPPED${RESET}"
            echo ""
            echo -e "${YELLOW}Cannot validate PR changes${RESET}"
            if [ -n "${ERROR:-}" ]; then
                echo -e "${RED}Error: $ERROR${RESET}"
            fi
            echo ""
            echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
            echo -e "${YELLOW}Possible causes:${RESET}"
            echo -e "${BLUE}- PR not yet merged${RESET}"
            echo -e "${BLUE}- Merge commit not found${RESET}"
            echo -e "${BLUE}- GitHub CLI (gh) not authenticated${RESET}"
            echo -e "${BLUE}- Network connectivity issues${RESET}"
            echo ""
            echo -e "${YELLOW}Manual verification recommended${RESET}"
            echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${RESET}"
            return 2
            ;;
    esac
}

# ============================================================================
# Main Entry Point
# ============================================================================

main() {
    # Check for help flag
    if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
        show_usage
        exit 0
    fi

    show_banner

    # Validate arguments
    if [ -z "$PR_NUMBER" ]; then
        echo -e "${RED}❌ ERROR: PR number required${RESET}"
        echo ""
        show_usage
        exit 2
    fi

    # Verify we're in a git repository
    if ! git rev-parse --git-dir >/dev/null 2>&1; then
        echo -e "${RED}❌ ERROR: Not in a git repository${RESET}"
        exit 2
    fi

    # Verify gh CLI is available
    if ! command -v gh &>/dev/null; then
        echo -e "${RED}❌ ERROR: GitHub CLI (gh) not found${RESET}"
        echo -e "${BLUE}ℹ️  Install: https://cli.github.com/${RESET}"
        exit 2
    fi

    # Verify gh is authenticated
    if ! gh auth status &>/dev/null; then
        echo -e "${RED}❌ ERROR: GitHub CLI not authenticated${RESET}"
        echo -e "${BLUE}ℹ️  Run: gh auth login${RESET}"
        exit 2
    fi

    # Perform validation
    perform_validation "$PR_NUMBER" "$BASE_BRANCH"
}

# Run main function
main "$@"
