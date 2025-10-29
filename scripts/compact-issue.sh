#!/bin/bash

# Issue Orchestration: Compact Issue Workflow
# Extract organizational learning and prepare for PR creation

set -e

if [ ! -f .context/session-log.xml ]; then
    echo "Error: Not in an issue worktree with active session"
    exit 1
fi

# Extract issue number from session log
ISSUE_NUMBER=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    print(root.get('issue', 'unknown'))
except:
    print('unknown')
")

if [ "$ISSUE_NUMBER" = "unknown" ]; then
    echo "Error: Could not extract issue number from session log"
    exit 1
fi

echo "🗜️  Compacting Issue #$ISSUE_NUMBER..."
echo ""

# 1. Create .orchestration directory if it doesn't exist
mkdir -p .orchestration/archived-sessions

# 2. Extract error patterns from session log
echo "📊 Extracting error patterns..."
python3 -u -c "
import xml.etree.ElementTree as ET
from datetime import datetime
import os
import hashlib
import re
import sys

def normalize_text(text):
    \"\"\"Normalize text for deduplication comparison\"\"\"
    # Remove issue numbers, timestamps, and variable identifiers
    normalized = re.sub(r'issue-\d+', 'issue-N', text.lower())
    normalized = re.sub(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z?', 'TIMESTAMP', normalized)
    normalized = re.sub(r'[A-Z]\d{10}', 'ID', normalized)
    normalized = re.sub(r'\s+', ' ', normalized).strip()
    return normalized

def generate_semantic_id(error_type, context, failure):
    \"\"\"Generate semantic pattern ID based on error content\"\"\"
    # Extract key concepts for semantic naming
    context_words = re.findall(r'\b\w{4,}\b', context.lower())
    failure_words = re.findall(r'\b\w{4,}\b', failure.lower())

    # Common technical keywords
    tech_keywords = ['implementation', 'specification', 'validation', 'artifact', 'command', 'syntax', 'config']

    # Find most relevant technical terms
    relevant_terms = []
    for word in context_words + failure_words:
        if word in tech_keywords or word.endswith('ation') or word.endswith('ment'):
            relevant_terms.append(word)

    # Take first 2 most relevant terms, fallback to generic
    if len(relevant_terms) >= 2:
        semantic = f\"{relevant_terms[0]}-{relevant_terms[1]}\"
    elif len(relevant_terms) == 1:
        semantic = f\"{relevant_terms[0]}-error\"
    else:
        semantic = f\"{error_type}-general\"

    # Add content hash for uniqueness
    content_hash = hashlib.md5((context + failure).encode()).hexdigest()[:6]
    return f\"{semantic}-{content_hash}\"

def calculate_pattern_signature(context, failure, solution):
    \"\"\"Calculate unique signature for deduplication\"\"\"
    normalized_content = normalize_text(f\"{context}|{failure}|{solution}\")
    return hashlib.sha256(normalized_content.encode()).hexdigest()

def find_similar_pattern(new_signature, existing_patterns, similarity_threshold=0.8):
    \"\"\"Find existing patterns with similar content\"\"\"
    for pattern in existing_patterns:
        existing_context = pattern.find('context').text or ''
        existing_failure = pattern.find('failure').text or ''
        existing_solution = pattern.find('solution').text or ''
        existing_signature = calculate_pattern_signature(existing_context, existing_failure, existing_solution)

        if existing_signature == new_signature:
            return pattern  # Exact match
    return None

# Parse session log for failed tasks and manual errors
try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()

    failed_tasks = []
    manual_errors = []

    # Extract failed tasks
    tasks = root.find('tasks')
    if tasks is not None:
        for task in tasks.findall('task[@status=\"failed\"]'):
            task_id = task.get('id', '')
            agent = task.get('agent', '')

            # Get task description
            assign_elem = task.find('assign')
            description = assign_elem.text if assign_elem is not None else 'Unknown task'

            # Get completion details for failure reason
            complete_elem = task.find('complete')
            failure_reason = complete_elem.text if complete_elem is not None else 'Unknown failure'

            failed_tasks.append({
                'type': 'task_failure',
                'id': task_id,
                'agent': agent,
                'description': description,
                'failure': failure_reason,
                'solution': 'Requires analysis - extracted from automated task failure',
                'keywords': f\"{agent},task-failure,automation,issue-$ISSUE_NUMBER\",
                'detected_by': f'{agent}-agent',
                'category': 'automation'
            })

    # Extract manual errors
    manual_errors_elem = root.find('manual-errors')
    if manual_errors_elem is not None:
        for error in manual_errors_elem.findall('error'):
            error_id = error.get('id', '')
            detected_by = error.find('detected-by')
            detected_by_text = detected_by.text if detected_by is not None else 'unknown'

            # Get error details
            context_elem = error.find('context')
            context = context_elem.text if context_elem is not None else 'Unknown context'

            failure_elem = error.find('failure')
            failure = failure_elem.text if failure_elem is not None else 'Unknown failure'

            solution_elem = error.find('solution')
            solution = solution_elem.text if solution_elem is not None else 'No solution provided'

            keywords_elem = error.find('keywords')
            keywords = keywords_elem.text if keywords_elem is not None else f'manual,issue-$ISSUE_NUMBER'

            # Determine category based on detected-by field
            category = 'human-validation' if 'human' in detected_by_text else 'manual-detection'

            manual_errors.append({
                'type': 'manual_error',
                'id': error_id,
                'agent': detected_by_text,
                'description': context,
                'failure': failure,
                'solution': solution,
                'keywords': f\"{keywords},manual-error,{category},issue-$ISSUE_NUMBER\",
                'detected_by': detected_by_text,
                'category': category
            })

    # Combine all errors
    all_errors = failed_tasks + manual_errors
    print(f'  🔍 Found {len(failed_tasks)} failed tasks, {len(manual_errors)} manual errors', flush=True)

    # Load or create error patterns file
    error_patterns_path = '.orchestration/error-patterns.xml'
    if os.path.exists(error_patterns_path):
        try:
            error_tree = ET.parse(error_patterns_path)
            error_root = error_tree.getroot()
        except:
            error_root = ET.Element('error-patterns', version='1.0')
    else:
        error_root = ET.Element('error-patterns', version='1.0')

    # Process new patterns with deduplication and enhancement
    pattern_count = 0
    duplicate_count = 0
    updated_count = 0
    existing_patterns = error_root.findall('pattern')
    print(f'  📚 Processing {len(all_errors)} errors against {len(existing_patterns)} existing patterns...', flush=True)

    for error in all_errors:
        # Calculate pattern signature for deduplication
        pattern_signature = calculate_pattern_signature(
            error['description'],
            error['failure'],
            error['solution']
        )

        # Check for similar existing patterns
        similar_pattern = find_similar_pattern(pattern_signature, existing_patterns)

        if similar_pattern is not None:
            # Update existing pattern frequency and last-seen
            current_occurrences = int(similar_pattern.get('occurrences', '1'))
            similar_pattern.set('occurrences', str(current_occurrences + 1))
            similar_pattern.set('last-seen', f'issue-$ISSUE_NUMBER')

            # Update confidence if manual error has higher confidence than existing
            current_confidence = similar_pattern.get('confidence', 'low')
            new_confidence = 'high' if error['type'] == 'manual_error' else 'medium'
            if new_confidence == 'high' and current_confidence != 'high':
                similar_pattern.set('confidence', 'high')

            # Append to keywords if not already present
            existing_keywords = similar_pattern.find('keywords').text or ''
            if f'issue-$ISSUE_NUMBER' not in existing_keywords:
                new_keywords = f\"{existing_keywords},issue-$ISSUE_NUMBER\"
                similar_pattern.find('keywords').text = new_keywords

            updated_count += 1
            duplicate_count += 1
            print(f'  📄 Updated existing pattern {similar_pattern.get(\"id\")} (occurrence #{current_occurrences + 1})', flush=True)
        else:
            # Create new pattern with semantic ID
            semantic_id = generate_semantic_id(error['type'], error['description'], error['failure'])

            # Ensure ID uniqueness
            base_id = semantic_id
            counter = 1
            while any(p.get('id') == semantic_id for p in existing_patterns):
                semantic_id = f\"{base_id}-{counter}\"
                counter += 1

            pattern = ET.SubElement(error_root, 'pattern')
            pattern.set('id', semantic_id)
            pattern.set('occurrences', '1')
            pattern.set('last-seen', f'issue-$ISSUE_NUMBER')
            pattern.set('first-seen', f'issue-$ISSUE_NUMBER')

            # Enhanced confidence scoring
            if error['type'] == 'manual_error':
                if 'human-review' in error['detected_by']:
                    confidence = 'high'
                else:
                    confidence = 'medium-high'
            else:  # task_failure
                confidence = 'medium'
            pattern.set('confidence', confidence)

            # Enhanced source categorization
            pattern.set('source', error['type'])
            pattern.set('category', error['category'])
            pattern.set('detected-by', error['detected_by'])

            context_elem = ET.SubElement(pattern, 'context')
            context_elem.text = error['description']

            failure_elem = ET.SubElement(pattern, 'failure')
            failure_elem.text = error['failure']

            solution_elem = ET.SubElement(pattern, 'solution')
            solution_elem.text = error['solution']

            keywords_elem = ET.SubElement(pattern, 'keywords')
            keywords_elem.text = error['keywords']

            # Add pattern signature for future deduplication
            signature_elem = ET.SubElement(pattern, 'signature')
            signature_elem.text = pattern_signature

            existing_patterns.append(pattern)  # Add to list for future deduplication checks
            pattern_count += 1
            print(f'  ✨ Created new pattern {semantic_id} (confidence: {confidence})', flush=True)

    # ALWAYS write error-patterns.xml to ensure git tracks it across all branches
    # Even if no new patterns, file must be committed to maintain cross-worktree consistency (Issue #134)
    # Add last-updated metadata to force file modification
    from datetime import datetime
    error_root.set('last-updated', datetime.utcnow().isoformat()[:19] + 'Z')
    error_root.set('last-compaction-issue', str('$ISSUE_NUMBER'))

    tree = ET.ElementTree(error_root)
    tree.write('.orchestration/error-patterns.xml', xml_declaration=True, encoding='UTF-8')

    # Report results
    if pattern_count > 0 or updated_count > 0:
        failed_count = len(failed_tasks)
        manual_count = len(manual_errors)
        total_processed = len(all_errors)

        print(f'  📊 Organizational learning extraction complete:', flush=True)
        print(f'    - New patterns created: {pattern_count}', flush=True)
        print(f'    - Existing patterns updated: {updated_count}', flush=True)
        print(f'    - Duplicates avoided: {duplicate_count}', flush=True)
        print(f'    - Failed tasks processed: {failed_count}', flush=True)
        print(f'    - Manual errors processed: {manual_count}', flush=True)
        print(f'    - Total patterns in knowledge base: {len(error_root.findall(\"pattern\"))}', flush=True)
    else:
        print('  ℹ️  No new error patterns found - issue completed successfully!', flush=True)
        total_tasks = len(tasks.findall('task')) if tasks else 0
        completed_tasks = len(tasks.findall('task[@status=\"completed\"]')) if tasks else 0
        print(f'  📊 Session summary:', flush=True)
        print(f'    - Total tasks: {total_tasks}', flush=True)
        print(f'    - Completed successfully: {completed_tasks}', flush=True)
        print(f'    - Knowledge base maintained at {len(error_root.findall(\"pattern\"))} patterns', flush=True)

except Exception as e:
    print(f'  ❌ Error extracting patterns: {e}', flush=True, file=sys.stderr)
    import traceback
    traceback.print_exc()
    sys.exit(1)
"

# 3. Archive session log
echo "📁 Archiving session log..."
cp .context/session-log.xml ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml"
echo "  Session archived to .orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml"

# 4. Generate PR summary
echo "📋 Generating PR summary..."
python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

try:
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()

    # Extract basic info
    issue_num = root.get('issue', 'Unknown')
    start_time = root.get('start', 'Unknown')

    # Count tasks
    tasks = root.find('tasks')
    completed_count = 0
    failed_count = 0
    if tasks is not None:
        completed_count = len(tasks.findall('task[@status=\"completed\"]'))
        failed_count = len(tasks.findall('task[@status=\"failed\"]'))

    # Get current phase
    phases = root.find('phases')
    current_phase = 'unknown'
    if phases is not None:
        for phase in phases.findall('phase[@status=\"in_progress\"]'):
            current_phase = phase.get('name', 'unknown')
            break
        if current_phase == 'unknown':
            # Get last completed phase
            completed_phases = phases.findall('phase[@status=\"completed\"]')
            if completed_phases:
                current_phase = completed_phases[-1].get('name', 'unknown') + ' (completed)'

    # Generate summary
    print(f'''## Issue #{issue_num} Implementation Summary

**Session Timeline**: {start_time} → {datetime.utcnow().isoformat()[:19]}Z
**Final Phase**: {current_phase}
**Tasks Completed**: {completed_count}
**Tasks Failed**: {failed_count}

### Implementation Notes
- Orchestrated via automated workflow
- Session logged in .context/session-log.xml
- Error patterns extracted to organizational knowledge base

### Changes Made
[To be filled from git diff and spec divergences]

### Testing Status
[To be filled from validation phase results]
''')

except Exception as e:
    print(f'Error generating summary: {e}')
" > pr-summary.md

echo "  PR summary generated: pr-summary.md"

# 4.5 Update ARCHITECTURAL-CHANGELOG.md (Issue #94)
echo "🏛️  Checking for architectural changes..."
LABELS=$(gh issue view $ISSUE_NUMBER --json labels --jq '.labels[].name' 2>/dev/null | tr '\n' ',' || echo "")
if [[ "$LABELS" == *"breaking"* ]] || [[ "$LABELS" == *"epic"* ]] || [[ "$LABELS" == *"architecture"* ]]; then
    echo "  Issue has architectural significance labels: $LABELS"
    echo ""
    read -p "  Does this issue introduce breaking changes or critical patterns? (y/n): " ADD_TO_CHANGELOG
    echo ""
else
    echo "  No architectural labels detected"
    echo ""
    read -p "  Add this issue to ARCHITECTURAL-CHANGELOG.md anyway? (y/n): " ADD_TO_CHANGELOG
    echo ""
fi

if [[ "$ADD_TO_CHANGELOG" == "y" ]] || [[ "$ADD_TO_CHANGELOG" == "Y" ]]; then
    echo "  Updating ARCHITECTURAL-CHANGELOG.md..."
    python3 << 'EOF_CHANGELOG'
import os
import sys
from datetime import datetime

# Get issue details
issue_number = os.environ.get('ISSUE_NUMBER', 'unknown')
try:
    import subprocess
    result = subprocess.run(
        ['gh', 'issue', 'view', issue_number, '--json', 'title,labels'],
        capture_output=True, text=True, check=True
    )
    import json
    issue_data = json.loads(result.stdout)
    issue_title = issue_data.get('title', 'Unknown')
    labels = [l['name'] for l in issue_data.get('labels', [])]
except Exception as e:
    print(f"Warning: Could not fetch issue details: {e}", file=sys.stderr)
    issue_title = "Unknown"
    labels = []

# Determine category based on labels
if any(l in ['bug', 'bugfix', 'fix'] for l in labels):
    category = "Fixed"
elif any(l in ['enhancement', 'feature', 'new-feature'] for l in labels):
    category = "Added"
else:
    category = "Changed"

# Prepare changelog entry
date_str = datetime.utcnow().strftime('%Y-%m-%d')
entry = f"""
## [{date_str}] Issue #{issue_number} - {issue_title}

### {category}

- **[Brief Pattern/Change Name]** (Issue #{issue_number})
  - Description of what changed or was added
  - Why this is architecturally significant
  - When to use / Migration notes if applicable
  - **See**: `.orchestration/organizational-learning-{issue_number}.md`

---

"""

# Read existing changelog
changelog_path = '.orchestration/ARCHITECTURAL-CHANGELOG.md'
if not os.path.exists(changelog_path):
    print(f"Warning: {changelog_path} not found, skipping update", file=sys.stderr)
    sys.exit(0)

with open(changelog_path, 'r') as f:
    content = f.read()

# Find insertion point (after the "Format Template" section)
marker = "## Format Template"
if marker in content:
    parts = content.split(marker, 1)
    # Insert before the Format Template section
    new_content = parts[0].rstrip() + "\n\n" + entry + "\n" + marker + parts[1]
else:
    # If no template section, insert at the end
    new_content = content.rstrip() + "\n\n" + entry

# Check for duplicates
if f"Issue #{issue_number}" in content:
    print(f"  Issue #{issue_number} already in ARCHITECTURAL-CHANGELOG.md, skipping", file=sys.stderr)
    sys.exit(0)

# Write updated changelog
with open(changelog_path, 'w') as f:
    f.write(new_content)

print(f"  Added issue #{issue_number} to ARCHITECTURAL-CHANGELOG.md")
print(f"  Category: {category}")
print(f"  Please review and customize the entry before committing!")

EOF_CHANGELOG
else
    echo "  Skipping ARCHITECTURAL-CHANGELOG.md update"
fi

# 5. Update CHANGELOG.md
echo "📝 Updating CHANGELOG.md..."
python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime
import subprocess
import json
import os
import re

try:
    # Extract issue number from session log
    tree = ET.parse('.context/session-log.xml')
    root = tree.getroot()
    issue_num = root.get('issue', 'unknown')

    if issue_num == 'unknown':
        print('  ⚠️  Could not extract issue number - skipping CHANGELOG.md update')
        exit(0)

    # Get issue details from GitHub
    try:
        result = subprocess.run(
            ['gh', 'issue', 'view', issue_num, '--json', 'title,labels'],
            capture_output=True,
            text=True,
            check=True
        )
        issue_data = json.loads(result.stdout)
        issue_title = issue_data.get('title', 'Unknown')
        labels = [label['name'] for label in issue_data.get('labels', [])]
    except subprocess.CalledProcessError as e:
        print(f'  ⚠️  Failed to fetch issue details: {e}')
        print('  Using fallback values for CHANGELOG.md')
        issue_title = 'Unknown'
        labels = []

    # Categorize based on labels
    category = 'Changed'  # Default
    if any(label in ['enhancement', 'feature', 'new-feature'] for label in labels):
        category = 'Added'
    elif any(label in ['bug', 'bugfix', 'fix'] for label in labels):
        category = 'Fixed'
    elif any(label in ['documentation', 'docs'] for label in labels):
        category = 'Changed'

    # Get repository root (two levels up from worktree)
    repo_root = os.path.abspath('../..')
    changelog_path = os.path.join(repo_root, 'CHANGELOG.md')

    # Read existing CHANGELOG.md or create new one
    if os.path.exists(changelog_path):
        with open(changelog_path, 'r') as f:
            changelog_content = f.read()
    else:
        changelog_content = '''# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

'''

    # Prepare new entry
    today = datetime.utcnow().strftime('%Y-%m-%d')
    new_entry = f'- {issue_title} ([#{issue_num}](https://github.com/cybermelons/claude-config/issues/{issue_num}))'

    # Check if entry already exists (to avoid duplicates)
    if new_entry in changelog_content:
        print(f'  ℹ️  Entry for issue #{issue_num} already exists in CHANGELOG.md')
        exit(0)

    # Find or create Unreleased section
    unreleased_pattern = r'## \[Unreleased\]'
    if re.search(unreleased_pattern, changelog_content):
        # Find or create category section under Unreleased
        category_pattern = rf'(## \[Unreleased\].*?)(### {category})'
        category_match = re.search(category_pattern, changelog_content, re.DOTALL)

        if category_match:
            # Category exists - add entry under it
            # Find the end of the category section (next ### or ##)
            section_end = re.search(r'(### |\n## )', changelog_content[category_match.end():])
            if section_end:
                insert_pos = category_match.end() + section_end.start()
            else:
                insert_pos = len(changelog_content)

            # Insert entry
            changelog_content = (
                changelog_content[:category_match.end()] +
                '\n' + new_entry +
                changelog_content[category_match.end():]
            )
        else:
            # Category doesn't exist - create it
            unreleased_match = re.search(unreleased_pattern, changelog_content)
            insert_pos = unreleased_match.end()

            # Skip to end of line
            newline_pos = changelog_content.find('\n', insert_pos)
            if newline_pos != -1:
                insert_pos = newline_pos + 1

            # Insert new category section
            new_category_section = f'\n### {category}\n{new_entry}\n'
            changelog_content = (
                changelog_content[:insert_pos] +
                new_category_section +
                changelog_content[insert_pos:]
            )
    else:
        # No Unreleased section - create it
        # Find first ## (usually ## [version])
        first_version = re.search(r'\n## ', changelog_content)
        if first_version:
            insert_pos = first_version.start() + 1
        else:
            # Append to end
            insert_pos = len(changelog_content)

        # Create Unreleased section with category
        unreleased_section = f'''## [Unreleased]

### {category}
{new_entry}

'''
        changelog_content = (
            changelog_content[:insert_pos] +
            unreleased_section +
            changelog_content[insert_pos:]
        )

    # Write updated CHANGELOG.md
    with open(changelog_path, 'w') as f:
        f.write(changelog_content)

    print(f'  ✅ Added issue #{issue_num} to CHANGELOG.md under {category}')

except Exception as e:
    print(f'  ❌ Error updating CHANGELOG.md: {e}')
    import traceback
    traceback.print_exc()
    # Don't fail compaction if CHANGELOG update fails
    exit(0)
"

# 6. Update compaction history
echo "📈 Updating compaction history..."
python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime
import os

# Load or create compaction history
history_path = '.orchestration/compaction-history.xml'
if os.path.exists(history_path):
    try:
        tree = ET.parse(history_path)
        root = tree.getroot()
    except:
        root = ET.Element('compaction-history', version='1.0')
else:
    root = ET.Element('compaction-history', version='1.0')

# Add new entry
entry = ET.SubElement(root, 'compaction')
entry.set('issue', '$ISSUE_NUMBER')
entry.set('timestamp', datetime.utcnow().isoformat() + 'Z')
entry.set('status', 'completed')

summary = ET.SubElement(entry, 'summary')
summary.text = f'Issue #$ISSUE_NUMBER compacted - session archived, patterns extracted'

# Write updated history
tree = ET.ElementTree(root)
tree.write('.orchestration/compaction-history.xml', xml_declaration=True, encoding='UTF-8')
print('  Compaction history updated')
"

# 6. Clean up .context directory after archiving
echo "🧹 Cleaning up ephemeral context..."
if [ -d .context ]; then
    # Archive event-log.xml if it exists
    if [ -f .context/event-log.xml ]; then
        cp .context/event-log.xml ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-event-log.xml"
        echo "  Event log archived to .orchestration/archived-sessions/issue-$ISSUE_NUMBER-event-log.xml"
    fi

    # Remove .context directory from git tracking before filesystem removal
    # This prevents ephemeral orchestration data from persisting in main branch after PR merge
    CONTEXT_FILES=$(git ls-files .context/ 2>/dev/null)
    if [ -n "$CONTEXT_FILES" ]; then
        echo "  Removing .context from git tracking..."
        git rm -rf .context
        echo "  .context removed from git (will be committed with organizational learning)"
    else
        echo "  .context not tracked in git (already clean)"
    fi

    # Remove .context directory from filesystem
    rm -rf .context
    echo "  Removed ephemeral .context directory"
else
    echo "  No .context directory found"
fi

# 6.5. Sync .orchestration/ with main (Issue #82)
echo "🔄 Syncing organizational learning with main..."

# Fetch latest main
git fetch origin main --quiet 2>/dev/null || true

# Check if main has new organizational learning
if git diff --quiet origin/main -- .orchestration/ 2>/dev/null; then
    echo "  ✅ .orchestration/ is in sync with main"
else
    echo "  ⚠️  Main has organizational learning updates, merging..."

    # Check if .gitattributes is configured
    if [ -f ".gitattributes" ] && grep -q "\.orchestration/.*merge=union" .gitattributes 2>/dev/null; then
        echo "  ℹ️  Using git attributes union merge strategy"

        # Strategy: Merge main's .orchestration/ using git attributes
        # The union strategy will combine both versions automatically
        git merge origin/main --no-commit --no-ff -- .orchestration/ 2>/dev/null || {
            echo "  ℹ️  Manual merge required, fetching main's .orchestration/"

            # Backup our current .orchestration/ additions
            mkdir -p /tmp/orchestration-backup-$ISSUE_NUMBER 2>/dev/null || true
            if [ -f ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml" ]; then
                cp ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml" \
                   "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" 2>/dev/null || true
            fi

            # Fetch main's .orchestration/ contents
            git checkout origin/main -- .orchestration/ 2>/dev/null || true

            # Re-add our session archive (our changes take precedence for our session)
            if [ -f "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" ]; then
                cp "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" \
                   ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml"
                echo "  ✅ Preserved issue #$ISSUE_NUMBER session archive"
            fi

            # Clean up temporary backup
            rm -rf "/tmp/orchestration-backup-$ISSUE_NUMBER" 2>/dev/null || true
        }
    else
        echo "  ⚠️  .gitattributes not configured, using manual merge"

        # Backup our session
        mkdir -p /tmp/orchestration-backup-$ISSUE_NUMBER 2>/dev/null || true
        if [ -f ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml" ]; then
            cp ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml" \
               "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" 2>/dev/null || true
        fi

        # Accept main's version
        git checkout origin/main -- .orchestration/ 2>/dev/null || true

        # Restore our session
        if [ -f "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" ]; then
            cp "/tmp/orchestration-backup-$ISSUE_NUMBER/session.xml" \
               ".orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml"
            echo "  ✅ Preserved issue #$ISSUE_NUMBER session archive"
        fi

        rm -rf "/tmp/orchestration-backup-$ISSUE_NUMBER" 2>/dev/null || true
    fi

    echo "  ✅ Organizational learning synced and merged"
fi

# 7. Commit organizational learning
echo "💾 Committing organizational learning..."
git add .orchestration/
git add pr-summary.md
git add ../../CHANGELOG.md
git commit -m "feat: extract organizational learning from issue #$ISSUE_NUMBER

- Archive session log to .orchestration/archived-sessions/
- Extract error patterns to organizational knowledge base
- Update compaction history
- Update ARCHITECTURAL-CHANGELOG.md (if architectural changes)
- Update CHANGELOG.md with issue details
- Clean up ephemeral .context directory

Organizational learning preserved for future issues.

🤖 Generated with [Claude Code](https://claude.ai/code)

Co-Authored-By: Claude <noreply@anthropic.com>"

echo ""
echo "✅ Issue #$ISSUE_NUMBER compaction complete!"
echo ""
echo "📊 Organizational Assets Updated:"
echo "  - Error patterns: .orchestration/error-patterns.xml"
echo "  - Archived session: .orchestration/archived-sessions/issue-$ISSUE_NUMBER-session.xml"
echo "  - Compaction history: .orchestration/compaction-history.xml"
echo "  - CHANGELOG.md: ../../CHANGELOG.md"
echo ""
echo "📋 Next Steps:"
echo "  - Review pr-summary.md for PR description"
echo "  - Create PR: gh pr create --title \"feat: implement issue #$ISSUE_NUMBER\" --body-file pr-summary.md"
echo "  - After PR merge: cleanup worktree"

# 8. Trigger post-compaction strategic review hook
if [ -x ~/.claude/hooks/post-compaction.sh ]; then
    echo ""
    echo "🔍 Triggering strategic review..."
    ~/.claude/hooks/post-compaction.sh
fi