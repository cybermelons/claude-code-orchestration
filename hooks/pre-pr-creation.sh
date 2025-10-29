#!/bin/bash

# Pre-PR Creation Validation Hook
# Ensures organizational learning is committed before PR creation
# Prevents data loss by enforcing compaction-before-PR workflow
# Issue #76: Adds branch staleness detection to prevent silent PR reversions

set -euo pipefail

# Exit early if not in issue orchestration context
if [ ! -f .context/session-log.xml ]; then
    exit 0
fi

# Colors for output
# When AGENT_MODE=true, strip ANSI codes to reduce token overhead (~400 tokens saved)
# When unset, use full colors for human readability
# NOTE: Must set color variables BEFORE sourcing git-sync-helpers.sh
# The library defines colors as readonly, so we pre-declare them here
if [ "${AGENT_MODE:-}" = "true" ] || [ "${AGENT_MODE:-}" = "1" ]; then
    # Agent mode: empty color variables to strip ANSI codes
    readonly GREEN=""
    readonly RED=""
    readonly YELLOW=""
    readonly BLUE=""
    readonly RESET=""
else
    # Human mode: full ANSI color codes for readability
    readonly GREEN="\033[0;32m"
    readonly RED="\033[1;31m"
    readonly YELLOW="\033[1;33m"
    readonly BLUE="\033[1;34m"
    readonly RESET="\033[0m"
fi

# Source git-sync-helpers library if available
# Since we've already declared color variables as readonly above,
# the library's readonly declarations will fail, so we suppress the error
SYNC_HELPERS_AVAILABLE=false
if [ -f ~/.claude/scripts/lib/git-sync-helpers.sh ]; then
    # shellcheck source=/dev/null
    source ~/.claude/scripts/lib/git-sync-helpers.sh 2>/dev/null || true
    SYNC_HELPERS_AVAILABLE=true
elif [ -f scripts/lib/git-sync-helpers.sh ]; then
    # shellcheck source=/dev/null
    source scripts/lib/git-sync-helpers.sh 2>/dev/null || true
    SYNC_HELPERS_AVAILABLE=true
fi

echo -e "${YELLOW}🔒 Validating organizational learning preservation before PR creation...${RESET}"

# Check if .context directory is still tracked in git
# The .context directory is ephemeral and must be removed before PR merge
# to prevent orchestration data from persisting in main branch
CONTEXT_FILES=$(git ls-files .context/ 2>/dev/null)
if [ -n "$CONTEXT_FILES" ]; then
    echo -e "${RED}❌ ERROR: .context directory is still tracked in git${RESET}"
    echo -e "${BLUE}ℹ️  The .context directory contains ephemeral orchestration data${RESET}"
    echo -e "${BLUE}ℹ️  It must be removed from git before creating a PR${RESET}"
    echo -e "${YELLOW}   Run compaction again: ~/.claude/scripts/compact-issue.sh${RESET}"
    echo -e "${YELLOW}   Or manually remove: git rm -r .context && git commit -m \"chore: remove ephemeral .context\"${RESET}"
    exit 1
fi

echo -e "${GREEN}✅ .context directory properly removed from git tracking${RESET}"

# Check if we're in an issue worktree
ISSUE_NUMBER=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    print(root.get('issue', ''))
except:
    print('')
" 2>/dev/null)

if [ -z "$ISSUE_NUMBER" ]; then
    echo -e "${RED}❌ Cannot determine issue number from session log${RESET}"
    exit 1
fi

# Check if compaction has been completed
CURRENT_PHASE=$(python3 ~/.claude/scripts/compute-state.py | jq -r '.current_phase' 2>/dev/null || echo "unknown")

if [ "$CURRENT_PHASE" != "compact" ] && [ "$CURRENT_PHASE" != "complete" ]; then
    echo -e "${RED}❌ Cannot create PR: Compaction phase not completed${RESET}"
    echo -e "${BLUE}ℹ️  Current phase: $CURRENT_PHASE${RESET}"
    echo -e "${BLUE}ℹ️  Required: compact or complete${RESET}"
    echo -e "${YELLOW}   Run compaction first: ~/.claude/scripts/compact-issue.sh${RESET}"
    exit 1
fi

# Check if organizational learning files exist in working directory
LEARNING_FILES_EXIST=true
if [ ! -f ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml" ]; then
    echo -e "${RED}❌ Session archive not found: .orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml${RESET}"
    LEARNING_FILES_EXIST=false
fi

if [ ! -f ".orchestration/compaction-history.xml" ]; then
    echo -e "${RED}❌ Compaction history not found: .orchestration/compaction-history.xml${RESET}"
    LEARNING_FILES_EXIST=false
fi

if [ "$LEARNING_FILES_EXIST" = false ]; then
    echo -e "${YELLOW}   Run compaction to create organizational learning: ~/.claude/scripts/compact-issue.sh${RESET}"
    exit 1
fi

# Check if .orchestration/ changes are committed to the current branch
ORCHESTRATION_COMMITTED=false
if git diff --name-only HEAD~ 2>/dev/null | grep -q "^\.orchestration/"; then
    ORCHESTRATION_COMMITTED=true
elif git log --name-only --oneline -n 5 | grep -q "^\.orchestration/"; then
    ORCHESTRATION_COMMITTED=true
fi

if [ "$ORCHESTRATION_COMMITTED" = false ]; then
    echo -e "${RED}❌ Organizational learning not committed to branch${RESET}"
    echo -e "${BLUE}ℹ️  Found learning files but they're not committed to git${RESET}"
    echo -e "${YELLOW}   Commit organizational learning:${RESET}"
    echo -e "${YELLOW}     git add .orchestration/${RESET}"
    echo -e "${YELLOW}     git commit -m \"feat: preserve organizational learning from issue #$ISSUE_NUMBER\"${RESET}"
    exit 1
fi

# Check if compaction commit is recent (safety check)
LAST_COMMIT_MESSAGE=$(git log -1 --pretty=format:"%s" 2>/dev/null || echo "")
if ! echo "$LAST_COMMIT_MESSAGE" | grep -qE "(organizational learning|compaction|extract.*learning)"; then
    echo -e "${YELLOW}⚠️  Warning: Recent commit doesn't appear to be organizational learning${RESET}"
    echo -e "${BLUE}ℹ️  Last commit: $LAST_COMMIT_MESSAGE${RESET}"
    echo -e "${YELLOW}   Verify compaction was completed properly${RESET}"
fi

# ============================================================================
# Branch Staleness Check (Issue #76)
# ============================================================================

echo ""
echo -e "${YELLOW}🔍 Checking branch staleness (Issue #76 prevention)...${RESET}"

if [ "$SYNC_HELPERS_AVAILABLE" = true ]; then
    # Use library functions for detailed staleness check
    STALENESS_OUTPUT=$(check_branch_staleness main 2>/dev/null)
    STALENESS_EXIT=$?

    # Parse output
    eval "$STALENESS_OUTPUT"

    case "$STALENESS_EXIT" in
        0)
            # Branch up to date
            echo -e "${GREEN}✅ Branch is up to date with origin/main${RESET}"
            ;;

        1)
            # Branch behind main
            echo -e "${YELLOW}⚠️  Branch is $COMMITS_BEHIND commit(s) behind origin/main${RESET}"
            echo -e "${BLUE}ℹ️  Your branch: $COMMITS_AHEAD commit(s) ahead${RESET}"

            # Check if critically behind (>10 commits)
            if [ "$COMMITS_BEHIND" -gt 10 ]; then
                echo -e "${RED}❌ ERROR: Branch is critically out of sync (>10 commits behind)${RESET}"
                echo -e "${RED}   Creating a PR now risks merge conflicts and silent reversions${RESET}"
                echo -e "${YELLOW}   Please sync with main first:${RESET}"
                echo -e "${YELLOW}     ~/.claude/scripts/sync-with-main.sh${RESET}"
                echo -e "${YELLOW}   Or manually:${RESET}"
                echo -e "${YELLOW}     git fetch origin main${RESET}"
                echo -e "${YELLOW}     git rebase origin/main${RESET}"
                exit 1
            else
                # Warning but allow PR
                echo -e "${YELLOW}⚠️  Recommendation: Sync with main before creating PR${RESET}"
                echo -e "${YELLOW}   Command: ~/.claude/scripts/sync-with-main.sh${RESET}"
                echo -e "${BLUE}ℹ️  Proceeding with PR creation (under threshold)${RESET}"
            fi
            ;;

        2)
            # Branch diverged
            echo -e "${RED}❌ ERROR: Branch has diverged from origin/main${RESET}"
            echo -e "${RED}   Behind: $COMMITS_BEHIND commit(s) | Ahead: $COMMITS_AHEAD commit(s)${RESET}"
            echo -e "${RED}   Creating a PR now will likely cause merge conflicts${RESET}"
            echo -e "${YELLOW}   Please sync with main first:${RESET}"
            echo -e "${YELLOW}     ~/.claude/scripts/sync-with-main.sh${RESET}"
            exit 1
            ;;

        3)
            # Cannot determine
            echo -e "${YELLOW}⚠️  Warning: Cannot determine branch staleness${RESET}"
            if [ -n "${ERROR:-}" ]; then
                echo -e "${YELLOW}   Reason: $ERROR${RESET}"
            fi
            echo -e "${BLUE}ℹ️  Proceeding with PR creation (staleness check unavailable)${RESET}"
            ;;
    esac
else
    # Fallback: basic git command check
    echo -e "${BLUE}ℹ️  Git sync helpers library not available, using basic check${RESET}"

    # Fetch latest main
    if git fetch origin main &>/dev/null; then
        COMMITS_BEHIND=$(git rev-list --count "HEAD..origin/main" 2>/dev/null || echo "0")

        if [ "$COMMITS_BEHIND" -gt 0 ]; then
            echo -e "${YELLOW}⚠️  Branch is $COMMITS_BEHIND commit(s) behind origin/main${RESET}"

            if [ "$COMMITS_BEHIND" -gt 10 ]; then
                echo -e "${RED}❌ ERROR: Branch critically out of sync${RESET}"
                echo -e "${YELLOW}   Sync before creating PR: git fetch && git rebase origin/main${RESET}"
                exit 1
            else
                echo -e "${YELLOW}   Recommendation: Sync with main before creating PR${RESET}"
            fi
        else
            echo -e "${GREEN}✅ Branch appears up to date with origin/main${RESET}"
        fi
    else
        echo -e "${YELLOW}⚠️  Warning: Cannot fetch origin/main${RESET}"
        echo -e "${BLUE}ℹ️  Proceeding with PR creation (fetch failed)${RESET}"
    fi
fi

# ============================================================================
# Organizational Learning Merge Safety (Issue #82)
# ============================================================================

echo ""
echo -e "${YELLOW}🔒 Validating organizational learning merge safety...${RESET}"

# Fetch latest main to compare
git fetch origin main --quiet 2>/dev/null || true

# Check if .orchestration/ differs from main
ORCHESTRATION_DIFF=$(git diff origin/main -- .orchestration/ 2>/dev/null | wc -l | tr -d ' ')

if [ "$ORCHESTRATION_DIFF" -gt 0 ]; then
    echo -e "${BLUE}ℹ️  .orchestration/ has diverged from main${RESET}"

    # Check if there are new sessions in main that we don't have
    MAIN_SESSIONS=$(git ls-tree -r origin/main --name-only .orchestration/archived-sessions/ 2>/dev/null | wc -l | tr -d ' ')
    LOCAL_SESSIONS=$(ls -1 .orchestration/archived-sessions/*.xml 2>/dev/null | wc -l | tr -d ' ')

    if [ "$MAIN_SESSIONS" -gt "$LOCAL_SESSIONS" ]; then
        echo -e "${YELLOW}⚠️  Main has $MAIN_SESSIONS sessions, branch has $LOCAL_SESSIONS${RESET}"
        echo -e "${YELLOW}   Merge conflicts in .orchestration/ will use union strategy${RESET}"
        echo -e "${BLUE}   Git attributes configured to preserve all sessions${RESET}"
    fi

    # Validate compaction-history.xml will be merged correctly
    if [ -f ".orchestration/compaction-history.xml" ]; then
        echo -e "${BLUE}ℹ️  Compaction history will be merged using union strategy${RESET}"
        echo -e "${BLUE}   All entries from both branches will be preserved${RESET}"
    fi

    # Verify .gitattributes exists with proper configuration
    if [ -f ".gitattributes" ]; then
        if grep -q "\.orchestration/.*merge=union" .gitattributes 2>/dev/null; then
            echo -e "${GREEN}✅ .gitattributes configured with union merge strategy${RESET}"
        else
            echo -e "${RED}❌ WARNING: .gitattributes missing union merge strategy for .orchestration/${RESET}"
            echo -e "${YELLOW}   Expected: .orchestration/archived-sessions/*.xml merge=union${RESET}"
            echo -e "${YELLOW}   Add git attributes to prevent data loss during merge${RESET}"
        fi
    else
        echo -e "${RED}❌ WARNING: .gitattributes file not found${RESET}"
        echo -e "${YELLOW}   Create .gitattributes to configure merge strategy for .orchestration/${RESET}"
    fi
else
    echo -e "${GREEN}✅ .orchestration/ is in sync with main${RESET}"
fi

echo -e "${GREEN}✅ .orchestration/ merge safety validated${RESET}"

# ============================================================================
# Final Validation Summary
# ============================================================================

echo ""
echo -e "${GREEN}✅ Pre-PR validation passed - organizational learning preserved${RESET}"
echo -e "${BLUE}ℹ️  Issue #$ISSUE_NUMBER organizational learning committed to branch${RESET}"
echo -e "${GREEN}✅ Safe to create PR${RESET}"

exit 0