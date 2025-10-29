#!/bin/bash

# Git Sync Helpers Library
# Provides branch staleness detection and safe synchronization functions
# Part of fix for Issue #76: Prevent silent PR reversions from merge conflicts

set -euo pipefail

# Colors for output
readonly GREEN="\033[0;32m"
readonly RED="\033[1;31m"
readonly YELLOW="\033[1;33m"
readonly BLUE="\033[1;34m"
readonly RESET="\033[0m"

# ============================================================================
# Branch Staleness Detection
# ============================================================================

# check_branch_staleness()
#
# Checks if current branch is behind, ahead, or diverged from origin/main
#
# Returns:
#   0 - Branch up to date with origin/main
#   1 - Branch behind main (can safely sync)
#   2 - Branch diverged (has both behind and ahead commits)
#   3 - Cannot determine status (no remote, fetch failed, etc.)
#
# Outputs (stdout):
#   COMMITS_BEHIND: Number of commits behind
#   COMMITS_AHEAD: Number of commits ahead
#   STATUS: "up-to-date"|"behind"|"diverged"|"unknown"
#
check_branch_staleness() {
    local current_branch
    local base_branch="${1:-main}"

    # Get current branch name
    current_branch=$(git branch --show-current 2>/dev/null)
    if [ -z "$current_branch" ]; then
        echo "STATUS=unknown"
        echo "ERROR=Not on a branch (detached HEAD?)"
        return 3
    fi

    # Fetch latest from origin (silently)
    if ! git fetch origin "$base_branch" &>/dev/null; then
        echo "STATUS=unknown"
        echo "ERROR=Failed to fetch origin/$base_branch"
        return 3
    fi

    # Get commit counts
    local commits_behind
    local commits_ahead

    commits_behind=$(git rev-list --count "HEAD..origin/$base_branch" 2>/dev/null || echo "0")
    commits_ahead=$(git rev-list --count "origin/$base_branch..HEAD" 2>/dev/null || echo "0")

    # Determine status
    local status
    local exit_code

    if [ "$commits_behind" -eq 0 ] && [ "$commits_ahead" -eq 0 ]; then
        status="up-to-date"
        exit_code=0
    elif [ "$commits_behind" -gt 0 ] && [ "$commits_ahead" -eq 0 ]; then
        status="behind"
        exit_code=1
    elif [ "$commits_behind" -gt 0 ] && [ "$commits_ahead" -gt 0 ]; then
        status="diverged"
        exit_code=2
    elif [ "$commits_behind" -eq 0 ] && [ "$commits_ahead" -gt 0 ]; then
        status="up-to-date"
        exit_code=0
    else
        status="unknown"
        exit_code=3
    fi

    # Output results
    echo "COMMITS_BEHIND=$commits_behind"
    echo "COMMITS_AHEAD=$commits_ahead"
    echo "STATUS=$status"
    echo "CURRENT_BRANCH=$current_branch"
    echo "BASE_BRANCH=origin/$base_branch"

    return $exit_code
}

# ============================================================================
# Conflict Detection
# ============================================================================

# detect_merge_conflicts()
#
# Predicts if merging origin/main would cause conflicts
# Uses git merge-tree to perform a "dry-run" merge
#
# Returns:
#   0 - No conflicts detected
#   1 - Conflicts detected
#   2 - Cannot determine (merge-tree failed)
#
# Outputs (stdout):
#   HAS_CONFLICTS: true|false
#   CONFLICTING_FILES: Space-separated list of files
#   CONFLICT_COUNT: Number of conflicting files
#
detect_merge_conflicts() {
    local base_branch="${1:-main}"
    local current_branch

    current_branch=$(git branch --show-current 2>/dev/null)
    if [ -z "$current_branch" ]; then
        echo "HAS_CONFLICTS=unknown"
        echo "ERROR=Not on a branch"
        return 2
    fi

    # Ensure origin/main is fetched
    git fetch origin "$base_branch" &>/dev/null || {
        echo "HAS_CONFLICTS=unknown"
        echo "ERROR=Failed to fetch origin/$base_branch"
        return 2
    }

    # Use git merge-tree to detect conflicts (git 2.38+)
    # Fall back to merge --no-commit --no-ff for older git
    local merge_output
    local has_conflicts=false
    local conflicting_files=()

    if git merge-tree --help &>/dev/null; then
        # Modern git with merge-tree
        merge_output=$(git merge-tree "$(git merge-base HEAD origin/$base_branch)" HEAD "origin/$base_branch" 2>&1)

        if echo "$merge_output" | grep -q "^<<<<<"; then
            has_conflicts=true
            # Extract conflicting file paths from merge-tree output
            mapfile -t conflicting_files < <(echo "$merge_output" | grep -B 5 "^<<<<<" | grep "^@@" | sed 's/.*+++ b\///' | sort -u)
        fi
    else
        # Fallback: attempt merge in temp working tree
        # This is more invasive but works on older git
        local temp_dir
        temp_dir=$(mktemp -d)

        # Clone current state to temp directory
        if git clone --quiet --single-branch --branch "$current_branch" . "$temp_dir" 2>/dev/null; then
            pushd "$temp_dir" >/dev/null || return 2

            # Attempt merge
            if ! git merge --no-commit --no-ff "origin/$base_branch" &>/dev/null; then
                has_conflicts=true
                mapfile -t conflicting_files < <(git diff --name-only --diff-filter=U)
                # Abort merge
                git merge --abort &>/dev/null || true
            fi

            popd >/dev/null || true
            rm -rf "$temp_dir"
        else
            echo "HAS_CONFLICTS=unknown"
            echo "ERROR=Failed to create temp workspace"
            return 2
        fi
    fi

    # Output results
    if [ "$has_conflicts" = true ]; then
        echo "HAS_CONFLICTS=true"
        echo "CONFLICTING_FILES=${conflicting_files[*]}"
        echo "CONFLICT_COUNT=${#conflicting_files[@]}"
        return 1
    else
        echo "HAS_CONFLICTS=false"
        echo "CONFLICTING_FILES="
        echo "CONFLICT_COUNT=0"
        return 0
    fi
}

# ============================================================================
# User-Facing Summaries
# ============================================================================

# get_divergence_summary()
#
# Generates user-friendly summary of branch divergence
# Combines staleness check with conflict detection
#
# Returns: Same as check_branch_staleness
#
# Outputs (stderr): Formatted user message
#
get_divergence_summary() {
    local base_branch="${1:-main}"
    local staleness_output
    local status
    local commits_behind
    local commits_ahead

    # Get staleness info
    staleness_output=$(check_branch_staleness "$base_branch")
    local staleness_exit=$?

    # Parse output
    eval "$staleness_output"

    # Display summary based on status
    case "$STATUS" in
        "up-to-date")
            echo -e "${GREEN}✅ Branch is up to date with origin/$base_branch${RESET}" >&2
            echo -e "${BLUE}ℹ️  No sync required${RESET}" >&2
            ;;

        "behind")
            echo -e "${YELLOW}⚠️  Branch is behind origin/$base_branch${RESET}" >&2
            echo -e "${BLUE}ℹ️  Commits behind: $COMMITS_BEHIND${RESET}" >&2
            echo -e "${BLUE}ℹ️  Commits ahead: $COMMITS_AHEAD${RESET}" >&2
            echo -e "${YELLOW}   Recommendation: Sync before creating PR${RESET}" >&2
            echo -e "${YELLOW}   Command: ~/.claude/scripts/sync-with-main.sh${RESET}" >&2

            # Check for potential conflicts
            if detect_merge_conflicts "$base_branch" >/dev/null 2>&1; then
                echo -e "${GREEN}   No merge conflicts detected${RESET}" >&2
            else
                echo -e "${RED}   ⚠️  Merge conflicts likely - manual resolution needed${RESET}" >&2
            fi
            ;;

        "diverged")
            echo -e "${RED}⚠️  Branch has diverged from origin/$base_branch${RESET}" >&2
            echo -e "${BLUE}ℹ️  Commits behind: $COMMITS_BEHIND${RESET}" >&2
            echo -e "${BLUE}ℹ️  Commits ahead: $COMMITS_AHEAD${RESET}" >&2
            echo -e "${RED}   Manual intervention required${RESET}" >&2
            echo -e "${YELLOW}   Options:${RESET}" >&2
            echo -e "${YELLOW}   1. Sync: ~/.claude/scripts/sync-with-main.sh${RESET}" >&2
            echo -e "${YELLOW}   2. Manual: git fetch && git rebase origin/$base_branch${RESET}" >&2
            ;;

        "unknown")
            echo -e "${RED}❌ Cannot determine branch status${RESET}" >&2
            if [ -n "${ERROR:-}" ]; then
                echo -e "${RED}   Error: $ERROR${RESET}" >&2
            fi
            ;;
    esac

    # Return staleness exit code
    return $staleness_exit
}

# ============================================================================
# Post-Merge Verification
# ============================================================================

# verify_pr_changes()
#
# Verifies that PR changes are still present after merge
# Compares PR diff with recent commits on main
#
# Args:
#   $1: PR number
#   $2: Base branch (default: main)
#
# Returns:
#   0 - All PR changes verified
#   1 - Some changes missing (potential reversion)
#   2 - Cannot validate (missing PR, git errors, etc.)
#
# Outputs (stdout):
#   VERIFIED: true|false|unknown
#   MISSING_CHANGES: List of files with missing changes
#   VERIFICATION_METHOD: How verification was performed
#
verify_pr_changes() {
    local pr_number="$1"
    local base_branch="${2:-main}"

    if [ -z "$pr_number" ]; then
        echo "VERIFIED=unknown"
        echo "ERROR=PR number required"
        return 2
    fi

    # Ensure we have latest main
    git fetch origin "$base_branch" &>/dev/null || {
        echo "VERIFIED=unknown"
        echo "ERROR=Failed to fetch origin/$base_branch"
        return 2
    }

    # Get PR details from GitHub
    local pr_diff_files
    if ! pr_diff_files=$(gh pr view "$pr_number" --json files -q '.files[].path' 2>/dev/null); then
        echo "VERIFIED=unknown"
        echo "ERROR=Failed to fetch PR #$pr_number details"
        return 2
    fi

    # Check if PR files are present in recent main commits
    local missing_files=()
    local pr_merge_commit

    # Find the merge commit for this PR
    pr_merge_commit=$(git log origin/"$base_branch" --grep="Merge pull request #$pr_number" --format="%H" -n 1 2>/dev/null)

    if [ -z "$pr_merge_commit" ]; then
        echo "VERIFIED=unknown"
        echo "ERROR=Cannot find merge commit for PR #$pr_number"
        return 2
    fi

    # Verify each file in the PR appears in the merge commit's diff
    while IFS= read -r file; do
        if ! git diff "$pr_merge_commit^..$pr_merge_commit" --name-only | grep -qFx "$file"; then
            missing_files+=("$file")
        fi
    done <<< "$pr_diff_files"

    # Output results
    if [ ${#missing_files[@]} -eq 0 ]; then
        echo "VERIFIED=true"
        echo "MISSING_CHANGES="
        echo "VERIFICATION_METHOD=merge_commit_diff"
        echo "MERGE_COMMIT=$pr_merge_commit"
        return 0
    else
        echo "VERIFIED=false"
        echo "MISSING_CHANGES=${missing_files[*]}"
        echo "VERIFICATION_METHOD=merge_commit_diff"
        echo "MERGE_COMMIT=$pr_merge_commit"
        return 1
    fi
}

# ============================================================================
# Library Info
# ============================================================================

# show_library_info()
#
# Displays library version and available functions
#
show_library_info() {
    cat <<EOF
Git Sync Helpers Library v1.0
Part of Issue #76: Prevent silent PR reversions

Available Functions:
  check_branch_staleness [base_branch]  - Check if branch is behind/ahead/diverged
  detect_merge_conflicts [base_branch]  - Predict merge conflicts
  get_divergence_summary [base_branch]  - User-friendly branch status
  verify_pr_changes <pr_number> [base]  - Verify PR changes after merge

Usage:
  source scripts/lib/git-sync-helpers.sh
  check_branch_staleness main
  echo \$?  # Exit code: 0=up-to-date, 1=behind, 2=diverged, 3=unknown
EOF
}

# If sourced, export functions; if executed, show info
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    show_library_info
fi
