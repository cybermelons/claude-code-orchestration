#!/bin/bash
# Spec Creation Agent
# Handles specification creation workflow from GitHub issue data

set -e

# Detect script location (works from worktree or ~/.claude)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source spec-sync utilities
source "$SCRIPT_DIR/../lib/spec-sync.sh"

# Verify we're in a worktree with active session
if [ ! -f .context/session-log.xml ]; then
    echo "Error: Not in an active issue worktree. Run /issue {number} first."
    exit 1
fi

# Extract issue number and slug from session log
ISSUE_NUMBER=$(grep -o 'issue="[0-9]*"' .context/session-log.xml | cut -d'"' -f2)
WORKTREE_PATH=$(grep -o 'worktree="[^"]*"' .context/session-log.xml | cut -d'"' -f2)
ISSUE_SLUG=$(basename "$WORKTREE_PATH" | sed "s/issue-$ISSUE_NUMBER-//")

# Create docs/specs directory if it doesn't exist
mkdir -p docs/specs

# Define spec path
SPEC_PATH="docs/specs/issue-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md"

# VALIDATION: Ensure correct path pattern (Issue #97)
if [[ "$SPEC_PATH" != docs/specs/issue-* ]]; then
    echo "❌ ERROR: Spec location validation failed"
    echo ""
    echo "Spec path must follow pattern: docs/specs/issue-{N}-{slug}.spec.md"
    echo "Got: $SPEC_PATH"
    echo ""
    echo "Expected: docs/specs/issue-$ISSUE_NUMBER-$ISSUE_SLUG.spec.md"
    echo ""
    echo "Why this matters:"
    echo "  - Specs must be in docs/specs/ for version control"
    echo "  - They must follow the issue-{N}-{slug} pattern"
    echo "  - Historical documentation depends on this"
    echo ""
    echo "If you see this error, the SPEC_PATH variable was incorrectly set."
    echo "Contact maintainer or file an issue."
    exit 1
fi

echo "Creating new specification for issue #$ISSUE_NUMBER"
echo "Fetching GitHub issue data..."

# Fetch comprehensive issue data
gh issue view $ISSUE_NUMBER --json title,body,labels,assignees,milestone \
    > .context/issue-data.json

# Extract components
ISSUE_TITLE=$(jq -r '.title' .context/issue-data.json)
ISSUE_BODY=$(jq -r '.body' .context/issue-data.json)
LABELS=$(jq -r '.labels[].name' .context/issue-data.json | tr '\n' ',' | sed 's/,$//')

echo "Creating specification from template..."

# Copy template to docs/specs
# NOTE: Template selection logic from Issue #70 should be incorporated here
cp ~/.claude/templates/issue-spec.md "$SPEC_PATH"

# Basic substitutions
sed -i "s/{{ISSUE_NUMBER}}/$ISSUE_NUMBER/g" "$SPEC_PATH"
sed -i "s/{{ISSUE_TITLE}}/$ISSUE_TITLE/g" "$SPEC_PATH"
sed -i "s/{{SPEC_CREATED_DATE}}/$(date -u +"%Y-%m-%d")/g" "$SPEC_PATH"
sed -i "s/{{LAST_SYNC_TIMESTAMP}}/$(date -u +"%Y-%m-%dT%H:%M:%SZ")/g" "$SPEC_PATH"

# Insert issue body and process with Python
python3 -c "
import json, re, sys
with open('.context/issue-data.json') as f:
    data = json.load(f)
with open('$SPEC_PATH') as f:
    content = f.read()

# Clean and insert issue body
body = data['body'] or 'No description provided'
content = content.replace('{{ISSUE_BODY}}', body)

# Extract acceptance criteria patterns
criteria_patterns = [
    r'(?i)acceptance criteria[:\n]*(.*?)(?=\n\n|\n[#]|$)',
    r'(?i)definition of done[:\n]*(.*?)(?=\n\n|\n[#]|$)',
    r'(?i)requirements[:\n]*(.*?)(?=\n\n|\n[#]|$)'
]

criteria = []
for pattern in criteria_patterns:
    match = re.search(pattern, body, re.DOTALL)
    if match:
        criteria.append(match.group(1).strip())

if criteria:
    acceptance_text = '\n'.join(criteria)
else:
    acceptance_text = '- [ ] To be defined during spec discussion'

content = content.replace('{{ACCEPTANCE_CRITERIA}}', acceptance_text)

# Generate suggestions based on title
title = '$ISSUE_TITLE'
words = re.findall(r'\b[A-Z][a-z]+\b', title)

# Generate intelligent defaults
if words:
    interface_name = ''.join(words)
    service_name = words[0] + 'Service' if words else 'NewService'
    component_name = words[0] + 'Component' if words else 'NewComponent'
else:
    interface_name = 'NewInterface'
    service_name = 'NewService'
    component_name = 'NewComponent'

# Apply replacements
replacements = {
    '{{INTERFACE_NAME}}': interface_name,
    '{{SERVICE_NAME}}': service_name,
    '{{COMPONENT_NAME}}': component_name,
    '{{SCOPE_ITEM_1}}': 'Core functionality implementation',
    '{{SCOPE_ITEM_2}}': 'User interface updates',
    '{{SCOPE_ITEM_3}}': 'Testing and validation',
    '{{OUT_OF_SCOPE_1}}': 'Performance optimizations (future iteration)',
    '{{OUT_OF_SCOPE_2}}': 'Advanced features not in acceptance criteria',
    '{{PHASE_1_TASK_1}}': 'Research existing patterns and constraints',
    '{{PHASE_1_TASK_2}}': 'Design data models and interfaces',
    '{{PHASE_1_TASK_3}}': 'Create technical architecture',
    '{{PHASE_2_TASK_1}}': 'Implement core business logic',
    '{{PHASE_2_TASK_2}}': 'Create user interface components',
    '{{PHASE_2_TASK_3}}': 'Add integration with existing systems',
    '{{PHASE_3_TASK_1}}': 'Write comprehensive tests',
    '{{PHASE_3_TASK_2}}': 'Perform integration testing',
    '{{PHASE_3_TASK_3}}': 'Validate against acceptance criteria',
    '{{UNIT_TEST_1}}': 'Test core functionality with valid inputs',
    '{{UNIT_TEST_2}}': 'Test error handling with invalid inputs',
    '{{INTEGRATION_TEST_1}}': 'Test end-to-end workflow',
    '{{INTEGRATION_TEST_2}}': 'Test integration with external systems',
    '{{UAT_SCENARIO_1}}': 'User can complete primary workflow',
    '{{UAT_SCENARIO_2}}': 'Error scenarios handled gracefully',
    '{{RISK_1_NAME}}': 'Integration Complexity',
    '{{RISK_1_DESCRIPTION}}': 'Integration with existing systems may have unexpected dependencies',
    '{{RISK_1_MITIGATION}}': 'Early prototype and validation of integration points',
    '{{RISK_2_NAME}}': 'Scope Creep',
    '{{RISK_2_DESCRIPTION}}': 'Additional requirements may emerge during implementation',
    '{{RISK_2_MITIGATION}}': 'Strict adherence to acceptance criteria and regular stakeholder review',
    '{{DEBATE_TOPIC_1}}': 'Implementation Approach',
    '{{DEBATE_QUESTION_1}}': 'What is the preferred implementation strategy?',
    '{{DEBATE_TOPIC_2}}': 'Technical Architecture',
    '{{DEBATE_QUESTION_2}}': 'Which architectural pattern should we use?',
    '{{INTERNAL_DEPENDENCY_1}}': 'Existing authentication system',
    '{{INTERNAL_DEPENDENCY_2}}': 'Current data validation patterns',
    '{{EXTERNAL_DEPENDENCY_1}}': 'Third-party API integrations',
    '{{EXTERNAL_DEPENDENCY_2}}': 'Browser compatibility requirements'
}

for old, new in replacements.items():
    content = content.replace(old, new)

# Handle option templates
content = re.sub(r'{{OPTION_[ABC]}}', lambda m: f'Option {m.group(0)[-3]}: To be defined', content)

with open('$SPEC_PATH', 'w') as f:
    f.write(content)
"

# Update session log using sync utility
sync_spec_status "$SPEC_PATH" "draft"

# POST-CREATION VALIDATION (Issue #111)
echo "Validating spec location..."

# Check spec created at expected path
if [ ! -f "$SPEC_PATH" ]; then
    echo "❌ ERROR: Spec not created at expected path: $SPEC_PATH"
    exit 1
fi

echo "✅ Validation passed: Spec created in correct location"
echo "✅ Specification created: $SPEC_PATH"
echo "📋 Issue #$ISSUE_NUMBER: $ISSUE_TITLE"
echo ""
echo "=== Next Steps ==="
echo ""
echo "📖 Review specification:"
echo "   cat '$SPEC_PATH'"
echo "   # or"
echo "   ~/.claude/scripts/spec.sh    # Will show review interface"
echo ""
echo "📝 Edit specification:"
echo "   vim '$SPEC_PATH'"
echo "   # Edit sections, resolve DEBATE markers, customize requirements"
echo ""
echo "🔍 Check for DEBATE markers:"
echo "   grep -n '🤔 DEBATE:' '$SPEC_PATH'"
echo ""
echo "✅ Mark as finalized when ready:"
echo "   ~/.claude/scripts/finalize-spec.sh"
echo ""
echo "🚀 Begin implementation:"
echo "   # Once spec is finalized, use orchestrator to start Execute phase"
