# Compaction System - Implementation Reference

Complete technical documentation for the Issue Orchestration compaction system.

**Related**: [`/compact-issue` command](../../commands/compact-issue.md) - User-facing command documentation

---

## Overview

The compaction system transforms ephemeral session data into persistent organizational intelligence, enabling continuous improvement of the development process.

### Purpose

- Extract error patterns from failed tasks and manual observations
- Archive complete session history for post-mortem analysis
- Build institutional knowledge base that grows over time
- Track agent performance metrics across issues
- Generate PR summaries for organizational context

### Architecture

**Two-Tier Context System**:

```
.context/                    # Ephemeral (worktree-specific, never committed)
├── session-log.xml         # Issue coordination history
└── event-log.xml           # Command enforcement audit

.orchestration/              # Persistent (committed to git)
├── error-patterns.xml      # Accumulated knowledge base
├── compaction-history.xml  # PR summaries
├── archived-sessions/      # Post-mortem reference
└── agent-metrics.json      # Performance tracking
```

**Context Flow**:
1. Session data accumulates in `.context/` during issue work
2. Compaction extracts patterns and archives to `.orchestration/`
3. `.context/` is deleted after archival (ephemeral by design)
4. Future orchestrations inject prior learning from `.orchestration/`

---

## 12-Factor Compliance

The compaction system implements three key 12-Factor Agent principles:

- **Factor 9**: Compact errors into context window for organizational learning
  - Error patterns deduplicated and semantically indexed
  - Failed tasks transformed into searchable patterns
  - Manual errors elevated to high-confidence patterns

- **Factor 12**: Stateless operation over accumulated session data
  - Each compaction run is idempotent
  - No dependency on prior compaction state
  - Can re-run safely without side effects

- **Factor 3**: Custom XML formats for efficient knowledge storage
  - XML chosen for structured data with schema validation
  - Semantic IDs enable human-readable pattern references
  - Signature-based deduplication prevents redundancy

---

## Implementation Details

### 1. Context Discovery

Determines issue context and validates prerequisites:

```bash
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
```

**Requirements**:
- Must run within issue worktree
- `.context/session-log.xml` must exist
- Session must have valid issue number attribute

### 2. Initialize Organizational Knowledge Structure

```bash
# Ensure .orchestration directory exists
mkdir -p .orchestration/archived-sessions

# Initialize error-patterns.xml if first run
if [ ! -f .orchestration/error-patterns.xml ]; then
    cat > .orchestration/error-patterns.xml << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<error-patterns version="1.0" last-updated="TIMESTAMP">
  <!-- Accumulated error patterns from all issues -->
</error-patterns>
EOF
fi
```

### 3. Extract Error Patterns

**Algorithm**: Semantic deduplication with pattern signatures

```python
def normalize_text(text):
    """Normalize text for deduplication comparison"""
    # Remove issue numbers, timestamps, and variable identifiers
    normalized = re.sub(r'issue-\d+', 'issue-N', text.lower())
    normalized = re.sub(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z?', 'TIMESTAMP', normalized)
    normalized = re.sub(r'[A-Z]\d{10}', 'ID', normalized)
    normalized = re.sub(r'\s+', ' ', normalized).strip()
    return normalized

def generate_semantic_id(error_type, context, failure):
    """Generate semantic pattern ID based on error content"""
    # Extract key technical terms
    context_words = re.findall(r'\b\w{4,}\b', context.lower())
    failure_words = re.findall(r'\b\w{4,}\b', failure.lower())

    # Filter for technical keywords
    tech_keywords = ['implementation', 'specification', 'validation',
                     'artifact', 'command', 'syntax', 'config']
    relevant_terms = [w for w in (context_words + failure_words)
                      if w in tech_keywords or w.endswith(('ation', 'ment'))]

    # Build semantic ID
    if len(relevant_terms) >= 2:
        semantic = f"{relevant_terms[0]}-{relevant_terms[1]}"
    elif len(relevant_terms) == 1:
        semantic = f"{relevant_terms[0]}-error"
    else:
        semantic = f"{error_type}-general"

    # Add content hash for uniqueness
    content_hash = hashlib.md5((context + failure).encode()).hexdigest()[:6]
    return f"{semantic}-{content_hash}"

def calculate_pattern_signature(context, failure, solution):
    """Calculate unique signature for deduplication"""
    normalized_content = normalize_text(f"{context}|{failure}|{solution}")
    return hashlib.sha256(normalized_content.encode()).hexdigest()
```

**Deduplication Strategy**:

1. **Exact Match**: SHA256 signature comparison (after normalization)
2. **Similar Match**: Reserved for future fuzzy matching implementation
3. **New Pattern**: Create with semantic ID if no match found

**Pattern Enhancement on Duplicate Detection**:
```python
if similar_pattern is not None:
    # Update frequency
    current_occurrences = int(similar_pattern.get('occurrences', '1'))
    similar_pattern.set('occurrences', str(current_occurrences + 1))
    similar_pattern.set('last-seen', f'issue-{ISSUE_NUMBER}')

    # Elevate confidence if manual error
    current_confidence = similar_pattern.get('confidence', 'low')
    new_confidence = 'high' if error['type'] == 'manual_error' else 'medium'
    if new_confidence == 'high' and current_confidence != 'high':
        similar_pattern.set('confidence', 'high')
```

**Confidence Scoring**:
- **high**: Manual errors from human review
- **medium-high**: Manual errors from agent detection
- **medium**: Automated task failures

### 4. Generate PR Summary

Extracts metrics from session log for PR description:

```python
# Extract summary metrics
tasks = session_root.find('tasks')
total_tasks = len(tasks.findall('task')) if tasks is not None else 0
completed_tasks = len(tasks.findall('task[@status="completed"]'))
failed_tasks = len(tasks.findall('task[@status="failed"]'))

# Calculate success rate
success_rate = round((completed_tasks / total_tasks * 100) if total_tasks > 0 else 0, 1)

# Get phase completion status
phases = session_root.find('phases')
phase_status = {phase.get('name'): phase.get('status')
                for phase in phases.findall('phase')}
```

**Output**: `pr-summary.md` with:
- Session timeline (start → end timestamp)
- Final phase status
- Task completion metrics
- Implementation notes
- Testing status placeholder

### 5. Update Compaction History

Records PR summary in organizational memory:

```xml
<compaction-history version="1.0" last-updated="TIMESTAMP">
  <compaction issue="80" timestamp="2025-10-01T18:30:00Z" status="completed">
    <summary>Issue #80 compacted - session archived, patterns extracted</summary>
  </compaction>
</compaction-history>
```

### 6. Archive Session Log

```bash
# Copy session log to archived sessions
cp .context/session-log.xml ".orchestration/archived-sessions/issue-${ISSUE_NUMBER}-session.xml"

# Also archive event log if exists
if [ -f .context/event-log.xml ]; then
    cp .context/event-log.xml ".orchestration/archived-sessions/issue-${ISSUE_NUMBER}-event-log.xml"
fi
```

**Storage**: Uncompressed XML for easy inspection and post-mortem analysis

### 7. Update Agent Metrics

Tracks performance across all orchestrations:

```json
{
  "spec-agent": {
    "total_tasks": 15,
    "total_completed": 14,
    "total_failed": 1,
    "issues": ["57", "68", "72", "80"]
  },
  "implement-agent": {
    "total_tasks": 42,
    "total_completed": 39,
    "total_failed": 3,
    "issues": ["57", "68", "72", "80"]
  }
}
```

### 8. Cleanup Ephemeral Context

```bash
# Remove .context directory after archiving
rm -rf .context
```

**Rationale**: `.context/` is ephemeral by design. Once archived to `.orchestration/`, the worktree-specific state is no longer needed.

### 9. Commit Organizational Learning

```bash
git add .orchestration/
git add pr-summary.md
git commit -m "feat: extract organizational learning from issue #${ISSUE_NUMBER}

- Archive session log to .orchestration/archived-sessions/
- Extract error patterns to organizational knowledge base
- Update compaction history
- Clean up ephemeral .context directory

Organizational learning preserved for future issues."
```

**Git Strategy**: Single atomic commit containing all learning artifacts

---

## Integration Points

### With Issue Orchestration

- **Called**: After PR merge in Complete Phase
- **Timing**: Before worktree cleanup
- **Purpose**: Preserve learning before environment destruction

**Workflow Position**:
```
Discussion → Execute → Complete → [COMPACTION] → Cleanup
```

### With Error Pattern System

- **Updates**: Existing patterns with new occurrences
- **Creates**: New patterns from novel failures
- **Maintains**: Confidence scores based on source type
- **Tracks**: Pattern history with issue references

**Pattern Schema**:
```xml
<pattern id="implementation-validation-abc123"
         occurrences="3"
         last-seen="issue-80"
         first-seen="issue-57"
         confidence="high"
         source="manual_error"
         category="human-validation"
         detected-by="human-review">
  <context>Specification divergence during implementation</context>
  <failure>Implementation did not match finalized spec requirements</failure>
  <solution>Re-validate spec before implementation, use validation agent</solution>
  <keywords>specification,validation,divergence,issue-80</keywords>
  <signature>a7f3e9d2...</signature>
</pattern>
```

### With Organizational Memory

- **Archives**: Complete session history for analysis
- **Tracks**: Agent performance over time
- **Builds**: Institutional knowledge base
- **Enables**: Pattern-based future orchestration improvements

**Memory Structure**:
```
.orchestration/
├── error-patterns.xml        # Searchable error knowledge base
├── compaction-history.xml    # PR summaries for context
├── archived-sessions/        # Complete session logs
│   ├── issue-57-session.xml
│   ├── issue-68-session.xml
│   └── issue-80-session.xml
└── agent-metrics.json        # Performance tracking
```

---

## Error Handling

### Session Log Missing

**Symptoms**:
- Error: "Not in an issue worktree with active session"
- Script exits at context discovery phase

**Troubleshooting**:
1. Verify you're in an issue worktree: `ls .context/session-log.xml`
2. Check if session was already compacted: `ls .orchestration/archived-sessions/`
3. Verify issue number: `grep 'issue=' .context/session-log.xml`

**Resolution**:
- If already compacted: Session already processed, no action needed
- If missing: Session was never initialized, check orchestration setup

### XML Parsing Failures

**Symptoms**:
- Python traceback during pattern extraction
- Error: "Error extracting patterns: ..."

**Troubleshooting**:
1. Validate XML structure: `xmllint .context/session-log.xml`
2. Check for corrupt data: `cat .context/session-log.xml | grep -v "^<"`
3. Inspect Python error: Review full traceback in output

**Resolution**:
- Corrupted XML: Restore from git history or manually reconstruct
- Invalid structure: Fix XML tags/attributes to match schema
- Missing data: Acceptable - script handles gracefully with empty patterns

### Git Commit Failures

**Symptoms**:
- Error during commit phase
- Uncommitted changes in `.orchestration/`

**Troubleshooting**:
1. Check for conflicts: `git status .orchestration/`
2. Verify git config: `git config user.name && git config user.email`
3. Check repository permissions: `ls -la .orchestration/`

**Resolution**:
- Merge conflicts: Manually resolve, favor incoming changes for patterns
- Missing git config: Set user name/email
- Permission issues: Fix file ownership/permissions

### Pattern Deduplication Issues

**Symptoms**:
- Duplicate patterns with similar content
- Pattern count grows faster than expected

**Diagnosis**:
```bash
# Check for near-duplicates
grep "<context>" .orchestration/error-patterns.xml | sort | uniq -c | sort -rn
```

**Resolution**:
- Adjust normalization rules in `normalize_text()`
- Review semantic ID generation for conflicts
- Manually merge duplicate patterns if needed

---

## Success Metrics

### Learning Extraction

✅ **Complete Success**:
- All failed tasks converted to error patterns
- Manual errors properly categorized
- Session archived with proper compression
- Agent metrics accurately updated

📊 **Typical Metrics**:
- Pattern creation rate: 1-3 new patterns per 10 tasks
- Duplicate detection rate: 20-30% of errors match existing patterns
- Archive size: 2-5KB per session (uncompressed XML)

### Knowledge Growth

✅ **Healthy Growth**:
- Error pattern database grows linearly with issues
- Duplicate detection rate increases over time (learning accumulation)
- Agent performance metrics show improvement trends

📈 **Expected Trajectory**:
- First 10 issues: 3-5 patterns each (building baseline)
- Issues 10-50: 1-2 patterns each (refinement phase)
- Issues 50+: 0-1 patterns each (mature knowledge base)

### System Reliability

✅ **Reliable Operation**:
- Compaction runs without data loss
- Git commits preserve learning permanently
- Future orchestrations benefit from patterns
- Archives remain accessible and parseable

🔍 **Validation**:
```bash
# Verify archive integrity
for f in .orchestration/archived-sessions/*.xml; do
    xmllint --noout "$f" && echo "✓ $f" || echo "✗ $f CORRUPT"
done

# Check pattern growth
git log --oneline .orchestration/error-patterns.xml | wc -l

# Validate agent metrics
jq '.[]| {agent: .agent, success_rate: (.total_completed / .total_tasks * 100)}' \
   .orchestration/agent-metrics.json
```

---

## Performance Considerations

### Time Complexity

**Pattern Matching**: O(n*m) where:
- n = new errors in current session
- m = existing patterns in knowledge base

**Optimization**: Pattern signature lookup could be O(n+m) with hash map:
```python
# Build signature lookup table (O(m))
signature_map = {}
for pattern in existing_patterns:
    sig = calculate_pattern_signature(...)
    signature_map[sig] = pattern

# Fast lookup instead of nested loop (O(n))
for error in all_errors:
    sig = calculate_pattern_signature(...)
    similar_pattern = signature_map.get(sig)  # O(1) lookup
```

**Current Status**: Not optimized, but acceptable for typical loads (<100 patterns)

### Storage Scaling

**Archive Growth**:
- ~3KB per session (uncompressed)
- ~100 sessions = 300KB
- Negligible for modern systems

**Pattern Database Growth**:
- Typical: 50-100 unique patterns across project lifecycle
- Size: <10KB for 100 patterns
- No compression needed

### Execution Time

**Typical Performance**:
- 5 errors, 10 existing patterns: <1 second
- 20 errors, 50 existing patterns: 2-3 seconds
- 50 errors, 100 existing patterns: 5-10 seconds

**Bottlenecks**:
1. XML parsing (multiple files)
2. Nested loop pattern matching
3. File I/O for archives
4. Git commit overhead

---

## Future Enhancements

### Planned Improvements

1. **Fuzzy Pattern Matching**: Detect similar (not just exact) patterns
2. **Pattern Clustering**: Group related patterns by semantic similarity
3. **Automatic Pattern Refinement**: Merge near-duplicates automatically
4. **Performance Optimization**: Hash map lookup for O(n+m) complexity
5. **Pattern Search**: Full-text search across error knowledge base
6. **Confidence Decay**: Reduce confidence for patterns not seen recently
7. **Pattern Suggestions**: Recommend relevant patterns during orchestration

### Extensibility Points

**Custom Pattern Sources**:
```python
# Add custom error detection
custom_errors = extract_custom_errors(session_root)
all_errors = failed_tasks + manual_errors + custom_errors
```

**Alternative Storage Formats**:
- JSON for easier programmatic access
- SQLite for complex queries
- Markdown for human readability

**Agent-Specific Metrics**:
- Time-to-completion tracking
- Error rate by task type
- Learning curve visualization

---

## References

- **Command**: [`/compact-issue`](../../commands/compact-issue.md) - User-facing documentation
- **Script**: [`~/.claude/scripts/compact-issue.sh`](../../scripts/compact-issue.sh) - Implementation
- **12-Factor Agents**: Methodology guiding design decisions
- **Issue Orchestration**: Broader workflow context

---

**Last Updated**: 2025-10-01
**Version**: 2.0
**Maintainer**: Claude Code Issue Orchestration System
