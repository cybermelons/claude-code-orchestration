# Implementation Specification: Add event deduplication to prevent session-log bloat

**Issue**: #87
**Created**: 2025-10-18
**Status**: Draft
**Last Sync**: 2025-10-18T03:16:00Z

## Overview

**Problem**: Session-log accumulates duplicate SYNC_INITIATED, SYNC_COMPLETE, SYNC_FAILED, and CONFLICT_DETECTED events without deduplication. After 10 failed sync attempts, this creates 2,420 tokens of bloat (90% waste).

**Impact**:
- High token usage during complex merge workflows
- Unbounded state accumulation (violates 12-Factor Factor 3: Config)
- Current: 930-1,050 tokens wasted per 10 sync attempts
- After fix: 120-240 tokens (90% savings)

**Root Cause Analysis** (from Issue #76 token reduction analysis):
```
10 SYNC_INITIATED events × 121 tokens each = 1,210 tokens
10 SYNC_COMPLETE events × 121 tokens each = 1,210 tokens
Total: 2,420 tokens for redundant duplicate events
```

**Solution**:
Implement event deduplication in `scripts/session-helpers.sh` that tracks event fingerprints (type + key attributes) and updates existing events with attempt counters instead of creating duplicates.

**Compact Representation**:
```xml
<!-- Before (10 events = 2,420 tokens) -->
<event id="SYNC_1001" ts="2025-10-18T01:00:00Z">
  <type>SYNC_INITIATED</type>
  <details><base_branch>main</base_branch><method>rebase</method></details>
</event>
<event id="SYNC_1002" ts="2025-10-18T01:01:00Z">
  <type>SYNC_INITIATED</type>
  <details><base_branch>main</base_branch><method>rebase</method></details>
</event>
<!-- ... 8 more duplicates ... -->

<!-- After (1 event = 120-240 tokens) -->
<event id="SYNC_1001" ts="2025-10-18T01:00:00Z" last="2025-10-18T01:09:00Z" attempts="10">
  <type>SYNC_INITIATED</type>
  <details><base_branch>main</base_branch><method>rebase</method></details>
</event>
```

**ROI**: ⭐⭐⭐⭐⭐ VERY HIGH
- Effort: 1 hour
- Savings: 930-1,050 tokens per workflow (90% reduction)
- Priority: CRITICAL (highest ROI from token reduction analysis)

## Acceptance Criteria

### Event Deduplication
- [ ] Duplicate SYNC_INITIATED events consolidated with attempt counter
- [ ] Duplicate SYNC_COMPLETE events consolidated with attempt counter
- [ ] Duplicate SYNC_FAILED events consolidated with attempt counter
- [ ] Duplicate CONFLICT_DETECTED events consolidated with attempt counter
- [ ] Event fingerprint calculated from type + base_branch + method
- [ ] First occurrence timestamp preserved in `ts` attribute
- [ ] Last occurrence timestamp stored in `last` attribute
- [ ] Attempt count tracked in `attempts` attribute

### Token Reduction
- [ ] Session-log bounded to <500 tokens even after 10+ sync attempts
- [ ] 90% token reduction achieved (2,420 → 120-240 tokens)
- [ ] All sync history preserved (just compacted)
- [ ] No information loss from deduplication

### Backward Compatibility
- [ ] Existing session-logs without deduplication still readable
- [ ] Compute-state.py handles both old and new formats
- [ ] Scripts gracefully upgrade old format to new format
- [ ] No breaking changes to session-log schema

### Testing
- [ ] Unit test: Single sync event created normally
- [ ] Unit test: Duplicate sync events deduplicated with counter
- [ ] Unit test: Event fingerprint matches same type+branch+method
- [ ] Unit test: Different events (different fingerprints) not merged
- [ ] Integration test: 10 sync attempts create only 1 event
- [ ] Integration test: Session-log stays under 500 tokens

## Implementation Scope

### In Scope
- [ ] Event fingerprint calculation function
- [ ] Event deduplication logic in `log-sync-event` function
- [ ] Event deduplication logic in `log-conflict-event` function
- [ ] Attribute updates: `ts`, `last`, `attempts`
- [ ] Unit tests for deduplication logic
- [ ] Integration tests for token reduction
- [ ] Documentation updates for new event format

### Out of Scope
- Deduplication of other event types (error patterns, manual errors)
- Historical session-log migration/compaction
- Real-time token usage monitoring
- Automatic session-log archival based on size

## Technical Requirements

### Event Fingerprint Calculation

**Purpose**: Identify duplicate events by type + key attributes

**Algorithm**:
```bash
# For SYNC events (SYNC_INITIATED, SYNC_COMPLETE, SYNC_FAILED):
fingerprint = "${EVENT_TYPE}:${BASE_BRANCH}:${METHOD}"

# For CONFLICT events:
fingerprint = "CONFLICT_DETECTED:${BASE_BRANCH}"
```

**Implementation**: Python function in session-helpers.sh
```python
def calculate_event_fingerprint(event_type, base_branch, method=''):
    """Calculate event fingerprint for deduplication."""
    if event_type in ['SYNC_INITIATED', 'SYNC_COMPLETE', 'SYNC_FAILED']:
        return f"{event_type}:{base_branch}:{method}"
    elif event_type == 'CONFLICT_DETECTED':
        return f"{event_type}:{base_branch}"
    else:
        # Unknown event types get unique fingerprints (no deduplication)
        return f"{event_type}:{uuid.uuid4()}"
```

### Event Deduplication Logic

**Modified `log-sync-event` Function**:
```bash
log-sync-event() {
    EVENT_TYPE="$1"
    BASE_BRANCH="$2"
    METHOD="$3"
    ADDITIONAL_DATA="${4:-}"

    # Check if session log exists
    if [ ! -f .context/session-log.xml ]; then
        return 0
    fi

    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create events section
events = root.find('events')
if events is None:
    events = ET.SubElement(root, 'events')

# Calculate event fingerprint
fingerprint = '$EVENT_TYPE:$BASE_BRANCH:$METHOD'

# Search for existing event with matching fingerprint
existing_event = None
for event in events.findall('event'):
    event_type = event.find('type')
    if event_type is None:
        continue

    details = event.find('details')
    if details is None:
        continue

    base_branch = details.find('base_branch')
    method = details.find('method')

    base_branch_text = base_branch.text if base_branch is not None else ''
    method_text = method.text if method is not None else ''

    event_fingerprint = f\"{event_type.text}:{base_branch_text}:{method_text}\"

    if event_fingerprint == fingerprint:
        existing_event = event
        break

if existing_event is not None:
    # Update existing event
    attempts = int(existing_event.get('attempts', '1'))
    existing_event.set('attempts', str(attempts + 1))
    existing_event.set('last', '$TIMESTAMP')
    print(f'✅ Event deduplicated: $EVENT_TYPE (attempts={attempts + 1})')
else:
    # Create new event
    EVENT_ID = 'SYNC_' + str(int(datetime.now().timestamp()))
    event = ET.SubElement(events, 'event')
    event.set('id', EVENT_ID)
    event.set('ts', '$TIMESTAMP')
    event.set('attempts', '1')

    # Add event type
    event_type = ET.SubElement(event, 'type')
    event_type.text = '$EVENT_TYPE'

    # Add details
    details = ET.SubElement(event, 'details')

    base_branch = ET.SubElement(details, 'base_branch')
    base_branch.text = '$BASE_BRANCH'

    if '$METHOD':
        method = ET.SubElement(details, 'method')
        method.text = '$METHOD'

    if '$ADDITIONAL_DATA':
        additional = ET.SubElement(details, 'additional')
        additional.text = '''$ADDITIONAL_DATA'''

    print(f'✅ Sync event logged: $EVENT_TYPE')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null || echo "⚠️  Warning: Could not write sync event (non-critical)"
}
```

**Modified `log-conflict-event` Function**:
```bash
log-conflict-event() {
    BASE_BRANCH="$1"
    CONFLICTING_FILES="$2"
    RESOLUTION_STATUS="${3:-pending}"

    # Check if session log exists
    if [ ! -f .context/session-log.xml ]; then
        return 0
    fi

    TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

    python3 -c "
import xml.etree.ElementTree as ET
from datetime import datetime

tree = ET.parse('.context/session-log.xml')
root = tree.getroot()

# Find or create events section
events = root.find('events')
if events is None:
    events = ET.SubElement(root, 'events')

# Calculate event fingerprint (conflicts deduplicated per branch)
fingerprint = 'CONFLICT_DETECTED:$BASE_BRANCH'

# Search for existing conflict event with matching fingerprint
existing_event = None
for event in events.findall('event'):
    event_type = event.find('type')
    if event_type is None or event_type.text != 'CONFLICT_DETECTED':
        continue

    details = event.find('details')
    if details is None:
        continue

    base_branch = details.find('base_branch')
    if base_branch is None:
        continue

    event_fingerprint = f\"CONFLICT_DETECTED:{base_branch.text}\"

    if event_fingerprint == fingerprint:
        existing_event = event
        break

if existing_event is not None:
    # Update existing conflict event
    attempts = int(existing_event.get('attempts', '1'))
    existing_event.set('attempts', str(attempts + 1))
    existing_event.set('last', '$TIMESTAMP')

    # Update files list (append new conflicts)
    details = existing_event.find('details')
    files = details.find('files')
    if files is not None:
        existing_files = set(files.text.split())
        new_files = set('$CONFLICTING_FILES'.split())
        all_files = existing_files | new_files
        files.text = ' '.join(sorted(all_files))

    print(f'✅ Conflict event deduplicated (attempts={attempts + 1})')
else:
    # Create new conflict event
    EVENT_ID = 'CONFLICT_' + str(int(datetime.now().timestamp()))
    event = ET.SubElement(events, 'event')
    event.set('id', EVENT_ID)
    event.set('ts', '$TIMESTAMP')
    event.set('attempts', '1')

    # Add event type
    event_type = ET.SubElement(event, 'type')
    event_type.text = 'CONFLICT_DETECTED'

    # Add details
    details = ET.SubElement(event, 'details')

    base_branch = ET.SubElement(details, 'base_branch')
    base_branch.text = '$BASE_BRANCH'

    files = ET.SubElement(details, 'files')
    files.text = '''$CONFLICTING_FILES'''

    resolution = ET.SubElement(details, 'resolution_status')
    resolution.text = '$RESOLUTION_STATUS'

    print(f'✅ Conflict event logged')

tree.write('.context/session-log.xml', xml_declaration=True, encoding='UTF-8')
" 2>/dev/null || echo "⚠️  Warning: Could not write conflict event (non-critical)"
}
```

### Schema Changes

**New Event Attributes**:
```xml
<event id="SYNC_123" ts="2025-10-18T01:00:00Z" last="2025-10-18T01:09:00Z" attempts="10">
  <type>SYNC_INITIATED</type>
  <details>...</details>
</event>
```

**Attribute Definitions**:
- `id`: Unique event identifier (preserved from first occurrence)
- `ts`: Timestamp of first occurrence (ISO 8601 UTC)
- `last`: Timestamp of last occurrence (ISO 8601 UTC) - **NEW**
- `attempts`: Number of times this event occurred - **NEW**

**Backward Compatibility**:
- Events without `last` or `attempts` treated as single occurrence
- `attempts` defaults to 1 if missing
- `last` defaults to `ts` if missing

## Test Plan

### Unit Tests (test-event-deduplication.sh)

**Test 1: First event creates new entry**
```bash
# Given: Empty session-log
# When: log-sync-event SYNC_INITIATED main rebase
# Then: New event created with attempts=1
```

**Test 2: Duplicate event increments counter**
```bash
# Given: Existing SYNC_INITIATED:main:rebase event
# When: log-sync-event SYNC_INITIATED main rebase (called again)
# Then: Event updated with attempts=2, last timestamp updated
```

**Test 3: Different fingerprints create separate events**
```bash
# Given: Existing SYNC_INITIATED:main:rebase event
# When: log-sync-event SYNC_INITIATED main merge (different method)
# Then: New event created (different fingerprint)
```

**Test 4: Conflict events deduplicate per branch**
```bash
# Given: Existing CONFLICT_DETECTED:main event
# When: log-conflict-event main "new_file.txt" pending
# Then: Event updated with attempts=2, files merged
```

### Integration Tests

**Test 5: 10 sync attempts create single event**
```bash
# Simulate 10 failed sync attempts
for i in {1..10}; do
    bash scripts/session-helpers.sh log-sync-event SYNC_INITIATED main rebase
done

# Verify: Only 1 event exists with attempts=10
event_count=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
sync_events = [e for e in events.findall('event')
               if e.find('type').text == 'SYNC_INITIATED']
print(len(sync_events))
")

assert_equals "$event_count" "1" "Expected 1 event, got $event_count"
```

**Test 6: Token count reduced by 90%**
```bash
# Simulate 10 sync attempts with deduplication
for i in {1..10}; do
    bash scripts/session-helpers.sh log-sync-event SYNC_INITIATED main rebase
done

# Measure token count of events section
token_count=$(python3 -c "
import xml.etree.ElementTree as ET
tree = ET.parse('.context/session-log.xml')
events = tree.getroot().find('events')
events_xml = ET.tostring(events, encoding='unicode')
# Rough token estimate: 1 token ≈ 4 characters
print(len(events_xml) // 4)
")

# Verify token count < 500 (vs 2,420 without deduplication)
assert_less_than "$token_count" "500" "Token count $token_count exceeds target"
```

## Documentation Updates

### Files to Update
- [ ] `scripts/session-helpers.sh` - Add deduplication logic
- [ ] `templates/session-log.xml` - Update schema comments
- [ ] `docs/session-log-schema.md` - Document new attributes
- [ ] `README.md` - Add token reduction metrics to achievements

### Session-Log Schema Documentation
```markdown
## Event Deduplication (Issue #87)

Events are automatically deduplicated based on fingerprints:
- SYNC events: fingerprint = `${type}:${base_branch}:${method}`
- CONFLICT events: fingerprint = `CONFLICT_DETECTED:${base_branch}`

Duplicate events update these attributes:
- `attempts`: Incremented counter (default: 1)
- `last`: Timestamp of most recent occurrence
- `ts`: Preserved from first occurrence

This reduces token usage by 90% during complex merge workflows.
```

## Migration Strategy

### Phase 1: Implement Deduplication
1. Add deduplication logic to `log-sync-event`
2. Add deduplication logic to `log-conflict-event`
3. Test with new session-logs

### Phase 2: Backward Compatibility
1. Update `compute-state.py` to handle both formats
2. Add default values for missing `attempts` and `last` attributes
3. Test with existing session-logs

### Phase 3: Validation
1. Run integration tests
2. Measure token reduction in real workflows
3. Verify no information loss

### Phase 4: Documentation
1. Update schema documentation
2. Add examples to README
3. Document migration notes

## Success Metrics

**Primary Goal**: 90% token reduction for sync events
- Before: 2,420 tokens for 10 sync attempts
- After: 120-240 tokens for 10 sync attempts
- Target: <500 tokens even after 10+ attempts

**Secondary Goals**:
- No information loss from deduplication
- Backward compatibility maintained
- Session-log remains human-readable
- Compute-state.py handles both formats

**Validation Criteria**:
- [ ] All acceptance criteria passing
- [ ] Integration tests passing
- [ ] Token reduction achieved (90%+)
- [ ] No breaking changes to existing workflows

## Risk Assessment

**Low Risk**:
- Deduplication logic is additive (doesn't remove existing functionality)
- Backward compatibility maintained through graceful degradation
- Non-critical failure mode (events logged even if deduplication fails)
- Easy rollback (remove deduplication logic, keep old event creation)

**Mitigation**:
- Comprehensive testing before merge
- Gradual rollout (test with new issues first)
- Monitoring token usage post-deployment
- Quick rollback plan if issues detected

## Follow-Up Work (Future Issues)

**Not in Scope for This Issue**:
- Deduplication of error patterns (different schema, different requirements)
- Historical session-log compaction/migration
- Automatic archival based on token limits
- Real-time token usage monitoring dashboard

**Potential Future Enhancements**:
- Issue #88: Apply deduplication to error patterns
- Issue #89: Migrate historical session-logs to new format
- Issue #90: Add token usage monitoring to dashboard
- Issue #91: Implement automatic session-log archival at token threshold
