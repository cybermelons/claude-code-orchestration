#!/bin/bash

# Issue Dashboard: List active sessions and open GitHub issues
# Usage:
#   issue.sh - Show dashboard

set -e

echo "📋 Issue Orchestration Dashboard:"
echo ""

# List active worktrees/sessions
echo "🔧 Active Sessions:"
if git worktree list | grep -q "issue-"; then
    while read -r line; do
        worktree_path=$(echo "$line" | awk '{print $1}')
        branch=$(echo "$line" | grep -o '\[.*\]' | tr -d '[]')
        issue_num=$(echo "$branch" | grep -o 'issue-[0-9]*' | cut -d'-' -f2)

        # Fallback for unparseable branch names
        if [ -z "$issue_num" ]; then
            issue_num="unknown"
        fi

        # Check session status
        if [ -f "$worktree_path/.context/session-log.xml" ]; then
            # Compute state with orchestrator actions
            state_json=$(cd "$worktree_path" && python3 ~/.claude/scripts/compute-state.py 2>/dev/null || echo "{}")

            current_phase=$(echo "$state_json" | python3 -c "
import json, sys
try:
    state = json.load(sys.stdin)
    print(state.get('current_phase', 'unknown'))
except:
    print('unknown')
")

            # Extract orchestrator action metrics
            action_summary=$(echo "$state_json" | python3 -c "
import json, sys
try:
    state = json.load(sys.stdin)
    actions = state.get('orchestrator_actions', {})
    total = actions.get('total_actions', 0)
    unauthorized = actions.get('unauthorized_actions', 0)

    if total > 0:
        if unauthorized > 0:
            print(f'{total} actions (⚠️  {unauthorized} unauthorized)')
        else:
            print(f'{total} actions (✅ all authorized)')
    else:
        print('no actions yet')
except:
    print('')
")

            # Extract phase compliance
            compliance_info=$(echo "$state_json" | python3 -c "
import json, sys
try:
    state = json.load(sys.stdin)
    compliance = state.get('phase_compliance', {})
    allowed = compliance.get('allowed_agents', [])
    violations = compliance.get('violations', [])

    if allowed:
        agents_str = ', '.join(allowed[:2])
        ellipsis = '...' if len(allowed) > 2 else ''
        if violations:
            print(f'Phase agents: {agents_str}... (⚠️  {len(violations)} violations)')
        else:
            print(f'Phase agents: {agents_str}{ellipsis}')
except:
    print('')
")

            echo "  #$issue_num [$current_phase]"
            if [ -n "$action_summary" ]; then
                echo "    📊 $action_summary"
            fi
            if [ -n "$compliance_info" ]; then
                echo "    🔒 $compliance_info"
            fi
            echo "    💻 Use /issue-load $issue_num to resume"
        else
            echo "  #$issue_num [no session] - Use /issue-load $issue_num to resume"
        fi
    done < <(git worktree list | grep "issue-")
else
    echo "  No active sessions found"
fi

echo ""
echo "🔍 Open GitHub Issues:"
# Fetch open issues (limit to first 10 for readability)
if command -v gh >/dev/null 2>&1; then
    gh issue list --state open --limit 10 --json number,title,labels | python3 -c "
import json, sys
try:
    issues = json.load(sys.stdin)
    for issue in issues:
        number = issue['number']
        title = issue['title'][:60] + ('...' if len(issue['title']) > 60 else '')
        labels = ', '.join([label['name'] for label in issue.get('labels', [])[:3]])
        label_text = f' [{labels}]' if labels else ''
        print(f'  #{number}: {title}{label_text}')
except:
    print('  Error fetching issues')
"
else
    echo "  GitHub CLI not available (install 'gh' to see open issues)"
fi

echo ""
echo "🏥 Repository Health Check:"
# Determine repo root (handle both main repo and worktree contexts)
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    REPO_ROOT=$(git rev-parse --show-toplevel)
    # If in a worktree, find the main repo
    if git worktree list >/dev/null 2>&1; then
        MAIN_REPO=$(git worktree list | head -1 | awk '{print $1}')
        CURRENT_BRANCH=$(git -C "$MAIN_REPO" branch --show-current 2>/dev/null || echo "unknown")
    else
        CURRENT_BRANCH=$(git branch --show-current 2>/dev/null || echo "unknown")
    fi

    if [[ "$CURRENT_BRANCH" != "main" ]]; then
        echo "  ⚠️  WARNING: Main repo is on branch '$CURRENT_BRANCH' (expected 'main')"
        echo "     This violates worktree isolation. To fix: git checkout main"
        echo "     If this is an active issue branch, it should be in worktrees/ directory"
    else
        echo "  ✓ Main repository is on 'main' branch"
    fi
else
    echo "  ⚠️  Not in a git repository"
fi

echo ""
echo "💡 Usage:"
echo "  /issue-load {number}  # Start/resume issue orchestration"
echo "  Example: /issue-load 42"