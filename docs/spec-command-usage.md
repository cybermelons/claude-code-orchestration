# Spec Command Usage Guide

Comprehensive guide for using the `spec.sh` command with lazy section loading and structured output flags.

**Version**: 2.0 (with Issue #72 enhancements)  
**Last Updated**: 2025-10-18

---

## Table of Contents

1. [Quick Start](#quick-start)
2. [Command Syntax](#command-syntax)
3. [Flag Reference](#flag-reference)
4. [Usage Examples](#usage-examples)
5. [Token Reduction Measurements](#token-reduction-measurements)
6. [LLM Integration](#llm-integration)
7. [Output Formats](#output-formats)
8. [Troubleshooting](#troubleshooting)
9. [Best Practices](#best-practices)

---

## Quick Start

### Basic Usage (Backward Compatible)

```bash
# View full specification (default behavior)
~/.claude/scripts/spec.sh

# Same as above (explicit)
~/.claude/scripts/spec.sh --section=full --format=text
```

### Common Use Cases

```bash
# Quick status check (96.4% token reduction)
~/.claude/scripts/spec.sh --section=status

# Review acceptance criteria (95.2% token reduction)
~/.claude/scripts/spec.sh --section=acceptance

# Check debate status (88.9% token reduction)
~/.claude/scripts/spec.sh --section=debates

# Get XML summary for LLMs (91.8% token reduction)
~/.claude/scripts/spec.sh --format=xml
```

---

## Command Syntax

```bash
spec.sh [--section=<name>] [--format=<type>]
```

**Parameters**:
- `--section` - Optional: Specify which section to extract
- `--format` - Optional: Specify output format

**Default Behavior**:
- No flags = Full spec in markdown format (backward compatible)
- Invalid flags = Warning issued, defaults to `text` format or `full` section

---

## Flag Reference

### --section Flag

Extracts specific sections from the spec file for targeted reading.

| Value | Description | Output Size | Token Reduction | Use Case |
|-------|-------------|-------------|-----------------|----------|
| `status` | Status summary and metrics | ~12 lines | 96.4% | Quick progress check |
| `acceptance` | Acceptance criteria checklist | ~16 lines | 95.2% | Review requirements |
| `debates` | DEBATE markers and resolutions | ~37 lines | 88.9% | Review decisions |
| `full` | Complete specification | ~331 lines | 0% | Human review (default) |

**Syntax**:
```bash
# Equal sign syntax (recommended)
spec.sh --section=status

# Space syntax (also supported)
spec.sh --section status
```

**Validation**:
- Invalid section names fall back to `full` (with warning)
- Case-sensitive: use lowercase (`status`, not `Status`)

### --format Flag

Controls output format for different consumption contexts.

| Value | Description | Output Size | Token Reduction | Use Case |
|-------|-------------|-------------|-----------------|----------|
| `text` | Human-readable markdown | ~331 lines | 0% | Human review (default) |
| `xml` | Structured XML summary | ~27 lines | 91.8% | LLM context loading |

**Syntax**:
```bash
# Equal sign syntax (recommended)
spec.sh --format=xml

# Space syntax (also supported)
spec.sh --format xml
```

**Validation**:
- Invalid format values fall back to `text` (with warning)
- Case-sensitive: use lowercase (`xml`, not `XML`)

---

## Usage Examples

### Example 1: Quick Status Check

**Command**:
```bash
~/.claude/scripts/spec.sh --section=status
```

**Output** (12 lines):
```
Reviewing existing specification for issue #72

=== Current Specification ===
=== Spec Status Summary ===

**Issue**: #72
**Created**: 2025-10-14
**Status**: Draft
**Last Sync**: 2025-10-14T07:07:06Z

=== Completion Metrics ===

Acceptance Criteria: 0/10 completed
Debates: 2/2 resolved

Overall Progress: 0% complete
```

**Token Impact**: 96.4% reduction (331 lines → 12 lines)

---

### Example 2: Review Acceptance Criteria

**Command**:
```bash
~/.claude/scripts/spec.sh --section=acceptance
```

**Output** (16 lines):
```
Reviewing existing specification for issue #72

=== Current Specification ===
## Acceptance Criteria

- [ ] `spec.sh --section=debates` outputs only DEBATE markers section (target: 10-15 lines)
- [ ] `spec.sh --section=acceptance` outputs only acceptance criteria (target: 15-20 lines)
- [ ] `spec.sh --section=status` outputs only status/metrics (target: 5-10 lines)
- [ ] `spec.sh --section=full` outputs complete spec (default behavior preserved)
- [ ] `spec.sh --format=xml` outputs structured XML summary for LLM consumption (target: 20-30 lines)
- [ ] `spec.sh --format=text` outputs full markdown (default)
- [ ] Default behavior unchanged: `spec.sh` with no flags shows full markdown
- [ ] Token reduction measured: 85-90% for common LLM operations
- [ ] All existing `/spec` workflows continue to work
- [ ] Backward compatible with Issue #71 micro-agent architecture
```

**Token Impact**: 95.2% reduction (331 lines → 16 lines)

---

### Example 3: Check Debate Status

**Command**:
```bash
~/.claude/scripts/spec.sh --section=debates
```

**Output** (37 lines, truncated):
```
Reviewing existing specification for issue #72

=== Current Specification ===
## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->

### ✅ DEBATE RESOLVED: Implementation Approach
**Question**: Should we implement lazy loading first or XML format first?
**Options**:
- A) Lazy loading first (--section flag), then XML format
- B) XML format first (--format flag), then lazy loading
- C) Implement both simultaneously

**Decision**: **Option A - Lazy loading first**
**Rationale**:
- Lazy loading provides immediate value for common operations
- Section extraction is simpler than XML generation
[... continues for 37 lines total]
```

**Token Impact**: 88.9% reduction (331 lines → 37 lines)

---

### Example 4: Get XML Summary for LLMs

**Command**:
```bash
~/.claude/scripts/spec.sh --format=xml
```

**Output** (27 lines):
```xml
Reviewing existing specification for issue #72

<?xml version='1.0' encoding='UTF-8'?>
<spec issue="72" status="draft" last_sync="2025-10-14T07:07:06Z">
  <title>Add lazy section loading and structured context for spec command</title>
  <phase>execute</phase>
  <debates count="2" resolved="2">
    <debate id="1" status="resolved">Implementation Approach</debate>
    <debate id="2" status="resolved">Section Extraction Method</debate>
  </debates>
  <acceptance_criteria total="10" completed="0">
    <criterion>`spec.sh --section=debates` outputs only DEBATE markers section (target: 10-15 lines)</criterion>
    <criterion>`spec.sh --section=acceptance` outputs only acceptance criteria (target: 15-20 lines)</criterion>
    <criterion>`spec.sh --section=status` outputs only status/metrics (target: 5-10 lines)</criterion>
    <criterion>`spec.sh --section=full` outputs complete spec (default behavior preserved)</criterion>
    <criterion>`spec.sh --format=xml` outputs structured XML summary for LLM consumption (target: 20-30 lines)</criterion>
    <criterion>`spec.sh --format=text` outputs full markdown (default)</criterion>
    <criterion>Default behavior unchanged: `spec.sh` with no flags shows full markdown</criterion>
    <criterion>Token reduction measured: 85-90% for common LLM operations</criterion>
    <criterion>All existing `/spec` workflows continue to work</criterion>
    <criterion>Backward compatible with Issue #71 micro-agent architecture</criterion>
  </acceptance_criteria>
  <implementation_status>
    <tasks_completed>2</tasks_completed>
    <tasks_total>2</tasks_total>
  </implementation_status>
</spec>
```

**Token Impact**: 91.8% reduction (331 lines → 27 lines)

---

### Example 5: Full Spec (Default)

**Command**:
```bash
~/.claude/scripts/spec.sh
# OR
~/.claude/scripts/spec.sh --section=full
# OR
~/.claude/scripts/spec.sh --format=text
```

**Output**: Full 331-line markdown specification (same as pre-Issue-72 behavior)

**Token Impact**: 0% reduction (backward compatible)

---

## Token Reduction Measurements

### Summary Table

| Flag Combination | Output Lines | Baseline | Reduction | Tokens Saved* |
|-----------------|--------------|----------|-----------|---------------|
| `--section=status` | 12 | 331 | **96.4%** | ~1,276 |
| `--section=acceptance` | 16 | 331 | **95.2%** | ~1,260 |
| `--section=debates` | 37 | 331 | **88.9%** | ~1,176 |
| `--format=xml` | 27 | 331 | **91.8%** | ~1,216 |
| `--section=full` | 331 | 331 | 0% | 0 |
| Default (no flags) | 331 | 331 | 0% | 0 |

\* Assuming ~4 characters per token average

### Real-World Impact

**Scenario**: Agent checks spec status 10 times during implementation

| Metric | Before Issue #72 | After Issue #72 | Savings |
|--------|------------------|-----------------|---------|
| Lines per check | 331 | 12 | 96.4% |
| Total lines | 3,310 | 120 | 96.4% |
| Estimated tokens | ~13,240 | ~480 | ~12,760 tokens |
| Cost reduction* | ~$0.40 | ~$0.01 | ~$0.39 |

\* Based on typical LLM pricing (~$3/M input tokens)

### Combined Optimization Impact

| Phase | Optimization | Reduction |
|-------|--------------|-----------|
| Issue #70 | Template optimization | 67% |
| Issue #71 | Micro-agent decomposition | 35% |
| Issue #72 | Lazy section loading | 88.9-96.4% |
| **Overall** | **Combined effect** | **Up to 96.4%** |

---

## LLM Integration

### Using in Agent Prompts

**Before Issue #72** (inefficient):
```python
# Agent loads full 331-line spec for simple status check
prompt = f"Check spec status: {subprocess.check_output(['spec.sh'])}"
```

**After Issue #72** (optimized):
```python
# Agent loads only 12-line status summary
prompt = f"Check spec status: {subprocess.check_output(['spec.sh', '--section=status'])}"
```

**Token savings**: 96.4% (1,276 tokens saved per query)

### Recommended Usage Patterns

| Agent Operation | Recommended Flag | Token Reduction |
|----------------|------------------|-----------------|
| Check progress | `--section=status` | 96.4% |
| Review requirements | `--section=acceptance` | 95.2% |
| Understand decisions | `--section=debates` | 88.9% |
| Load full context | `--format=xml` | 91.8% |
| Parse structured data | `--format=xml` | 91.8% |
| Human-readable review | `--section=full` or default | 0% (appropriate) |

### XML Format for Structured Parsing

**Example**: Extract debate count from XML

```bash
# Get XML output
xml_output=$(~/.claude/scripts/spec.sh --format=xml)

# Parse with grep/sed
debate_count=$(echo "$xml_output" | grep -oP 'debates count="\K[0-9]+')
resolved_count=$(echo "$xml_output" | grep -oP 'resolved="\K[0-9]+')

echo "Debates: $resolved_count/$debate_count resolved"
```

**Example**: Parse XML with Python

```python
import subprocess
import xml.etree.ElementTree as ET

# Get XML summary
xml_output = subprocess.check_output(['spec.sh', '--format=xml'], text=True)

# Parse XML
root = ET.fromstring(xml_output.split('\n', 2)[2])  # Skip header lines

# Extract structured data
issue_num = root.get('issue')
status = root.get('status')
debates_total = int(root.find('debates').get('count'))
debates_resolved = int(root.find('debates').get('resolved'))
ac_total = int(root.find('acceptance_criteria').get('total'))
ac_completed = int(root.find('acceptance_criteria').get('completed'))

print(f"Issue #{issue_num}: {status}")
print(f"Debates: {debates_resolved}/{debates_total} resolved")
print(f"Acceptance: {ac_completed}/{ac_total} completed")
```

---

## Output Formats

### Text Format (Default)

**Characteristics**:
- Human-readable markdown
- Includes headers and formatting
- Preserves original spec structure
- Best for: Manual review, editing, discussion

**Sample**:
```markdown
Reviewing existing specification for issue #72

=== Current Specification ===
# Implementation Specification: Add lazy section loading...

**Issue**: #72
**Created**: 2025-10-14
**Status**: Draft
[... continues ...]
```

### XML Format

**Characteristics**:
- Machine-readable structured data
- Compact summary (27 lines vs 331)
- Includes metadata and metrics
- Best for: LLM context, automated parsing, data extraction

**Schema**:
```xml
<?xml version='1.0' encoding='UTF-8'?>
<spec issue="N" status="..." last_sync="...">
  <title>...</title>
  <phase>discussion|execute|complete</phase>
  <debates count="N" resolved="N">
    <debate id="N" status="resolved|open">...</debate>
  </debates>
  <acceptance_criteria total="N" completed="N">
    <criterion>...</criterion>
  </acceptance_criteria>
  <implementation_status>
    <tasks_completed>N</tasks_completed>
    <tasks_total>N</tasks_total>
  </implementation_status>
</spec>
```

---

## Troubleshooting

### Problem: Flag not recognized

**Symptoms**:
```bash
$ spec.sh --section=Status
Warning: Invalid section 'Status', defaulting to 'full'
```

**Solution**: Use lowercase section names
```bash
$ spec.sh --section=status  # Correct
```

---

### Problem: No output or error

**Symptoms**:
```bash
$ spec.sh --section=status
Error: Not in an active issue worktree. Run /issue {number} first.
```

**Solution**: Run from an issue worktree directory
```bash
$ cd ~/.claude/worktrees/issue-72-add-lazy-section-loading-and
$ ~/.claude/scripts/spec.sh --section=status
```

---

### Problem: Format flag ignored

**Symptoms**:
```bash
$ spec.sh --format=XML
Warning: Invalid format 'XML', defaulting to 'text'
```

**Solution**: Use lowercase format values
```bash
$ spec.sh --format=xml  # Correct
```

---

### Problem: Section appears empty

**Symptoms**:
```bash
$ spec.sh --section=debates
Reviewing existing specification for issue #72

=== Current Specification ===
## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->
```

**Cause**: Spec has no unresolved debates

**Solution**: This is expected behavior. Section extraction shows headers even when empty.

---

### Problem: Combined flags don't work as expected

**Symptoms**:
```bash
$ spec.sh --section=status --format=xml
# Shows full XML, not just status section in XML
```

**Explanation**: Current implementation prioritizes `--format=xml` over `--section`. When `--format=xml` is used, it generates a complete XML summary regardless of `--section` flag.

**Workaround**: Use flags separately for desired outcome
```bash
# For XML summary:
$ spec.sh --format=xml

# For text status:
$ spec.sh --section=status
```

**Future Enhancement**: Combined flag support planned for Phase 4

---

## Best Practices

### 1. Use Specific Sections for Targeted Queries

**Good**:
```bash
# Check if debates are resolved before finalizing
spec.sh --section=debates | grep -c "DEBATE RESOLVED"
```

**Bad**:
```bash
# Load full spec just to count debates (wastes tokens)
spec.sh | grep -c "DEBATE RESOLVED"
```

**Token Impact**: 88.9% reduction (37 lines vs 331 lines)

---

### 2. Use XML Format for Automated Processing

**Good**:
```python
# Parse structured XML for metrics
xml = subprocess.check_output(['spec.sh', '--format=xml'], text=True)
root = ET.fromstring(xml.split('\n', 2)[2])
ac_completed = int(root.find('acceptance_criteria').get('completed'))
```

**Bad**:
```python
# Parse markdown with fragile regex
text = subprocess.check_output(['spec.sh'], text=True)
ac_completed = re.search(r'Acceptance Criteria: (\d+)/\d+ completed', text).group(1)
```

**Token Impact**: 91.8% reduction (27 lines vs 331 lines)

---

### 3. Default to Full Spec for Human Review

**Good**:
```bash
# Human reviewing spec before finalization
spec.sh  # No flags = full, formatted output
```

**Bad**:
```bash
# Human reading status section (missing context)
spec.sh --section=status  # Too minimal for comprehensive review
```

**Reason**: Full context helps humans make better decisions

---

### 4. Cache Spec Data When Querying Multiple Times

**Good**:
```bash
# Cache XML once, query multiple times
xml_cache=$(spec.sh --format=xml)
debate_count=$(echo "$xml_cache" | grep -oP 'debates count="\K[0-9]+')
ac_total=$(echo "$xml_cache" | grep -oP 'acceptance_criteria total="\K[0-9]+')
```

**Bad**:
```bash
# Load spec multiple times (wasteful)
spec.sh --format=xml | grep -oP 'debates count="\K[0-9]+'
spec.sh --format=xml | grep -oP 'acceptance_criteria total="\K[0-9]+'
```

**Impact**: Reduces redundant parsing and I/O

---

### 5. Validate Section Existence Before Relying on Output

**Good**:
```bash
# Check if debates section has content
debates=$(spec.sh --section=debates)
if echo "$debates" | grep -q "DEBATE RESOLVED"; then
    echo "Found resolved debates"
else
    echo "No debates in spec"
fi
```

**Bad**:
```bash
# Assume debates exist (may fail)
debate_count=$(spec.sh --section=debates | grep -c "DEBATE RESOLVED")
# Fails silently if no debates exist
```

**Reason**: Defensive programming prevents unexpected failures

---

## Related Documentation

- **scripts/agents/README.md** - Micro-agent architecture and design
- **docs/specs/issue-72-add-lazy-section-loading-and.spec.md** - Feature specification
- **docs/test-reports/issue-72-final-test-report.md** - Comprehensive test results
- **Issue #70** - Template optimization (67% reduction)
- **Issue #71** - Micro-agent decomposition (35% reduction)
- **Issue #72** - Lazy section loading (88.9-96.4% reduction)

---

## Changelog

### Version 2.0 (2025-10-18) - Issue #72
- Added `--section` flag (debates, acceptance, status, full)
- Added `--format` flag (text, xml)
- Implemented 88.9-96.4% token reduction for targeted operations
- Maintained full backward compatibility

### Version 1.1 (2025-10-13) - Issue #71
- Decomposed monolithic script into micro-agents
- Achieved 35% token reduction for review operations
- Introduced router pattern for delegation

### Version 1.0 (2025-10-12) - Issue #70
- Template optimization (67% reduction)
- Initial spec.sh implementation

---

**Document Version**: 2.0  
**Last Updated**: 2025-10-18  
**Maintained By**: Issue #72 Implementation Team
