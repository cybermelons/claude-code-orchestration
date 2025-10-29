#!/bin/bash
# ~/.claude/hooks/post-compaction.sh
# Strategic review hook triggered after issue compaction

set -euo pipefail

# This hook is called after successful compaction
# Context: Currently in issue worktree with fresh .orchestration/ commits

echo ""
echo "🔍 Post-Compaction Strategic Review"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Extract issue number from current worktree path
ISSUE_NUM=$(basename "$PWD" | sed 's/issue-\([0-9]*\)-.*/\1/')

if [ -z "$ISSUE_NUM" ]; then
    echo "⚠️  Warning: Could not extract issue number from path: $PWD"
    echo "Skipping strategic review"
    exit 0
fi

echo "📋 Issue #$ISSUE_NUM compaction complete"
echo ""

# Check if project-orchestrator agent is available
AGENT_PATH="$HOME/.claude/agents/project-orchestrator.md"
if [ ! -f "$AGENT_PATH" ]; then
    echo "⚠️  Warning: project-orchestrator agent not found"
    echo "Skipping strategic review"
    exit 0
fi

# Function to spawn project-orchestrator agent
spawn_project_orchestrator() {
    local issue_num=$1
    local retry_count=${2:-0}  # Optional retry count parameter (default: 0)
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    echo "🚀 Spawning project-orchestrator agent..."
    if [ "$retry_count" -gt 0 ]; then
        echo "   (Attempt $((retry_count + 1)) of 3)"
    fi

    # Extract agent frontmatter to build JSON
    local agent_name=$(grep '^name:' "$AGENT_PATH" | sed 's/name: //')
    local agent_desc=$(grep '^description:' "$AGENT_PATH" | sed 's/description: //')
    local agent_model=$(grep '^recommended_model:' "$AGENT_PATH" | sed 's/recommended_model: //')
    local agent_tools=$(grep '^tools:' "$AGENT_PATH" | sed 's/tools: //')

    # Build agent JSON structure
    local agent_json=$(cat <<EOF
{
  "$agent_name": {
    "description": "$agent_desc",
    "model": "$agent_model",
    "tools": ["Read", "Bash", "Grep", "Glob"]
  }
}
EOF
)

    # Build structured prompt with issue completion context
    local prompt=$(cat <<EOF
Issue #$issue_num has been compacted and organizational learning extracted.

Your task:
1. **Roadmap Update**: Move issue #$issue_num from "Active Work" to "Completed"
2. **Documentation Check**: Review if README.md, CHANGELOG.md need updates
3. **Pattern Analysis**: Review archived session for cross-issue patterns
4. **Strategic Recommendations**: Identify next high-priority issue

Output format: JSON change proposals following the Change Proposal Pattern.

Context files:
- .orchestration/compaction-history.xml
- .orchestration/archived-sessions/issue-$issue_num-session.xml
- .orchestration/roadmap.md
- README.md
- CHANGELOG.md
EOF
)

    # Log spawn attempt to hook execution log
    local log_file=".orchestration/hook-execution-log.xml"
    local project_root=$(git rev-parse --show-toplevel)

    if [ -f "$project_root/$log_file" ]; then
        # Append spawn entry to log
        python3 <<PYEOF
import xml.etree.ElementTree as ET
from datetime import datetime

log_path = "$project_root/$log_file"
tree = ET.parse(log_path)
root = tree.getroot()

spawn_entry = ET.SubElement(root, 'agent-spawn')
spawn_entry.set('timestamp', '$timestamp')
spawn_entry.set('hook_name', 'post-compaction.sh')
spawn_entry.set('agent', 'project-orchestrator')
spawn_entry.set('issue_number', '$issue_num')
spawn_entry.set('retry_count', '$retry_count')
spawn_entry.set('status', 'initiated')

tree.write(log_path, xml_declaration=True, encoding='UTF-8')
PYEOF
    fi

    # Invoke claude CLI with explicit agent spawning
    local output_file="/tmp/orchestrator-proposals-$issue_num-$timestamp.json"

    if claude -p --agents "$agent_json" --output-format json "$prompt" > "$output_file" 2>&1; then
        echo "✅ Agent spawned successfully"
        echo "📄 Output saved to: $output_file"

        # Update log with success status
        if [ -f "$project_root/$log_file" ]; then
            python3 <<PYEOF
import xml.etree.ElementTree as ET

log_path = "$project_root/$log_file"
tree = ET.parse(log_path)
root = tree.getroot()

# Find most recent spawn entry and update status
for spawn_entry in reversed(list(root.findall('agent-spawn'))):
    if spawn_entry.get('timestamp') == '$timestamp':
        spawn_entry.set('status', 'success')
        spawn_entry.set('output_file', '$output_file')
        break

tree.write(log_path, xml_declaration=True, encoding='UTF-8')
PYEOF
        fi

        echo ""
        echo "Next steps:"
        echo "1. Review proposals in: $output_file"
        echo "2. Apply proposals: cat $output_file | python3 .orchestration/apply-proposals.py"

        # Export output file path for caller
        LAST_OUTPUT_FILE="$output_file"

        return 0
    else
        echo "❌ Agent spawn failed (attempt $((retry_count + 1)))"
        local error_msg=$(cat "$output_file" 2>/dev/null || echo "Unknown error")
        echo "Error: $error_msg"

        # Update log with failure status
        if [ -f "$project_root/$log_file" ]; then
            local error_snippet=$(echo "$error_msg" | head -n 5 | tr '\n' ' ')
            python3 <<PYEOF
import xml.etree.ElementTree as ET

log_path = "$project_root/$log_file"
tree = ET.parse(log_path)
root = tree.getroot()

# Find most recent spawn entry and update status
for spawn_entry in reversed(list(root.findall('agent-spawn'))):
    if spawn_entry.get('timestamp') == '$timestamp':
        spawn_entry.set('status', 'failure')
        spawn_entry.set('error_message', '''$error_snippet''')
        break

tree.write(log_path, xml_declaration=True, encoding='UTF-8')
PYEOF
        fi

        return 1
    fi
}

# Retry logic with exponential backoff
retry_with_backoff() {
    local issue_num=$1
    local max_attempts=3
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        if spawn_project_orchestrator "$issue_num" "$attempt"; then
            return 0
        fi

        attempt=$((attempt + 1))

        if [ $attempt -lt $max_attempts ]; then
            local backoff=$((2 ** (attempt - 1)))  # Exponential: 1, 2, 4 seconds
            echo ""
            echo "⏳ Waiting ${backoff}s before retry..."
            sleep "$backoff"
            echo ""
        fi
    done

    echo ""
    echo "❌ All retry attempts exhausted ($max_attempts attempts)"
    return 1
}

# Function to update orchestrator issue history
update_issue_history() {
    local issue_num=$1
    local output_file=$2
    local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    local project_root=$(git rev-parse --show-toplevel)
    local history_file="$project_root/.orchestration/orchestrator-issue-history.xml"

    echo "📊 Updating issue history..."

    # Check if history file exists
    if [ ! -f "$history_file" ]; then
        echo "⚠️  Warning: orchestrator-issue-history.xml not found"
        return 1
    fi

    # Parse output file for success/failure indicators
    local roadmap_updated="false"
    local docs_updated="false"
    local patterns_extracted="false"
    local compaction_status="completed"

    if [ -f "$output_file" ]; then
        # Parse JSON output for proposal types
        if grep -q '"type":\s*"roadmap"' "$output_file" 2>/dev/null; then
            roadmap_updated="true"
        fi

        if grep -q '"type":\s*"documentation"' "$output_file" 2>/dev/null || \
           grep -q '"file":\s*"README.md"' "$output_file" 2>/dev/null || \
           grep -q '"file":\s*"CHANGELOG.md"' "$output_file" 2>/dev/null; then
            docs_updated="true"
        fi

        if grep -q '"type":\s*"pattern"' "$output_file" 2>/dev/null || \
           grep -q 'cross-issue' "$output_file" 2>/dev/null; then
            patterns_extracted="true"
        fi

        # Check for failure indicators
        if grep -q '"status":\s*"failed"' "$output_file" 2>/dev/null || \
           grep -q 'error' "$output_file" 2>/dev/null; then
            compaction_status="partial"
        fi
    else
        echo "⚠️  Warning: Output file not found, marking as partial"
        compaction_status="partial"
    fi

    # Update XML with Python
    python3 <<PYEOF
import xml.etree.ElementTree as ET
from datetime import datetime

history_path = "$history_file"
tree = ET.parse(history_path)
root = tree.getroot()

# Check if issue already exists in history
existing_issue = root.find(f".//issue[@number='$issue_num']")

if existing_issue is not None:
    # Update existing entry
    existing_issue.set('completion_date', '$timestamp')
    existing_issue.set('roadmap_updated', '$roadmap_updated')
    existing_issue.set('docs_updated', '$docs_updated')
    existing_issue.set('patterns_extracted', '$patterns_extracted')
    existing_issue.set('compaction_status', '$compaction_status')
else:
    # Create new entry
    issue_entry = ET.SubElement(root, 'issue')
    issue_entry.set('number', '$issue_num')
    issue_entry.set('completion_date', '$timestamp')
    issue_entry.set('roadmap_updated', '$roadmap_updated')
    issue_entry.set('docs_updated', '$docs_updated')
    issue_entry.set('patterns_extracted', '$patterns_extracted')
    issue_entry.set('compaction_status', '$compaction_status')

tree.write(history_path, xml_declaration=True, encoding='UTF-8')
print("✅ Issue history updated successfully")
PYEOF

    local python_exit=$?

    if [ $python_exit -eq 0 ]; then
        echo ""
        echo "Issue #$issue_num recorded in orchestrator history:"
        echo "  - Roadmap updated: $roadmap_updated"
        echo "  - Docs updated: $docs_updated"
        echo "  - Patterns extracted: $patterns_extracted"
        echo "  - Compaction status: $compaction_status"
        return 0
    else
        echo "❌ Failed to update issue history"
        return 1
    fi
}

# Function to apply documentation updates from proposals
apply_documentation_updates() {
    local output_file=$1
    local project_root=$(git rev-parse --show-toplevel)

    echo "📝 Checking for documentation update proposals..."

    # Check if output file exists and is valid JSON
    if [ ! -f "$output_file" ]; then
        echo "⚠️  Warning: Output file not found: $output_file"
        return 1
    fi

    # Parse JSON for documentation_update type proposals
    local doc_proposals=$(python3 <<PYEOF
import json
import sys

try:
    with open('$output_file', 'r') as f:
        data = json.load(f)

    # Extract documentation update proposals
    if 'proposals' in data:
        doc_updates = [p for p in data['proposals'] if p.get('type') == 'documentation_update']
        print(json.dumps(doc_updates))
    else:
        print('[]')
except Exception as e:
    print('[]', file=sys.stderr)
    sys.exit(0)
PYEOF
)

    local doc_count=$(echo "$doc_proposals" | python3 -c "import sys, json; print(len(json.load(sys.stdin)))")

    if [ "$doc_count" -eq 0 ]; then
        echo "ℹ️  No documentation updates proposed"
        return 0
    fi

    echo "📄 Found $doc_count documentation update proposal(s)"
    echo ""

    # Apply each documentation proposal via orchestrator-coordinator
    local applied=0
    local failed=0

    for i in $(seq 0 $((doc_count - 1))); do
        local proposal=$(echo "$doc_proposals" | python3 -c "import sys, json; data=json.load(sys.stdin); print(json.dumps(data[$i]))")
        local proposal_id=$(echo "$proposal" | python3 -c "import sys, json; print(json.load(sys.stdin).get('proposal_id', 'unknown'))")
        local target=$(echo "$proposal" | python3 -c "import sys, json; print(json.load(sys.stdin).get('target', 'unknown'))")

        echo "  Applying: $proposal_id → $target"

        # Create temporary proposal file for coordinator
        local temp_proposal="/tmp/doc-proposal-$proposal_id.json"
        echo "$proposal" > "$temp_proposal"

        # Apply via orchestrator-coordinator
        if "$project_root/scripts/orchestrator-coordinator.sh" propose "$temp_proposal" > /dev/null 2>&1; then
            echo "    ✅ Applied successfully"
            applied=$((applied + 1))

            # Show what changed
            if [ -f "$project_root/$target" ]; then
                echo "    📋 Verifying changes:"
                git -C "$project_root" diff --stat "$target" 2>/dev/null || echo "    (No git diff available)"
            fi
        else
            echo "    ❌ Application failed"
            failed=$((failed + 1))
        fi

        # Cleanup temp file
        rm -f "$temp_proposal"
        echo ""
    done

    # Summary
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Documentation Update Summary:"
    echo "  ✅ Applied: $applied"
    if [ $failed -gt 0 ]; then
        echo "  ❌ Failed: $failed"
    fi
    echo ""

    if [ $applied -gt 0 ]; then
        echo "Updated files:"
        echo "$doc_proposals" | python3 <<PYEOF
import sys, json
try:
    proposals = json.load(sys.stdin)
    for p in proposals:
        print(f"  - {p.get('target', 'unknown')}")
except:
    pass
PYEOF
        return 0
    else
        return 1
    fi
}

echo "Initiating strategic review tasks:"
echo ""
echo "  1. ✓ Compaction completed (organizational learning saved)"
echo "  2. → Update roadmap with completion"
echo "  3. → Check documentation drift"
echo "  4. → Extract cross-issue patterns"
echo "  5. → Recommend next strategic action"
echo ""

# Spawn project-orchestrator agent using explicit CLI invocation with retry
SPAWN_EXIT=0

if retry_with_backoff "$ISSUE_NUM"; then
    echo ""
    echo "✅ Strategic review agent spawned successfully"
    echo ""

    # Apply documentation updates from proposals
    if apply_documentation_updates "$LAST_OUTPUT_FILE"; then
        echo "✅ Documentation updates applied"
    else
        echo "ℹ️  No documentation updates or application skipped"
    fi

    # Update issue history with results (use LAST_OUTPUT_FILE from spawn function)
    if update_issue_history "$ISSUE_NUM" "$LAST_OUTPUT_FILE"; then
        echo ""
        echo "✅ Post-compaction feedback reporting complete"
        SPAWN_EXIT=0
    else
        echo ""
        echo "⚠️  Issue history update failed (but agent spawn succeeded)"
        SPAWN_EXIT=1
    fi
else
    echo ""
    echo "⚠️  Strategic review agent spawn failed after 3 attempts"
    echo "Manual fallback: You can run strategic review manually with:"
    echo "  $ cd <project-root>"
    echo "  $ /roadmap sync"

    # Still attempt to update history with failure status
    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
    OUTPUT_FILE="/tmp/orchestrator-proposals-$ISSUE_NUM-$TIMESTAMP.json"
    update_issue_history "$ISSUE_NUM" "$OUTPUT_FILE"

    SPAWN_EXIT=1
fi

echo ""
exit $SPAWN_EXIT
