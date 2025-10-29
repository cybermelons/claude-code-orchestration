# Orchestration Scripts

This directory contains core scripts for issue orchestration workflow management and session state tracking.

## Core Scripts

### session-helpers.sh
Session state management and manual error pattern capture.

**Key Functions:**
- Phase transition management with learning checkpoints
- Manual error pattern logging
- Session status tracking
- Task management

**Manual Error Pattern Integration:**
```bash
# Direct pattern logging
session-helpers.sh log-error-pattern "context" "failure" "solution" "keywords"

# Phase transitions with checkpoints
session-helpers.sh start-phase implementation
# [Automatic checkpoint prompt for pattern capture]

# Standalone checkpoint review
session-helpers.sh checkpoint-errors
```

### spec.sh & finalize-spec.sh
Specification creation and finalization workflow.

**Integration with Error Patterns:**
When spec divergences are detected during validation, automatic error patterns are captured to preserve learning about specification gaps.

### compact-issue.sh
Issue completion and organizational learning extraction.

**Error Pattern Processing:**
- Extracts all manual error patterns from session-log.xml
- Merges patterns into .orchestration/error-patterns.xml
- Archives complete session data
- Preserves learning for future issues

### compute-state.py
Session state computation and validation.

**State Integration:**
Tracks manual error patterns as part of session state to ensure compaction completeness.

## Manual Error Pattern Workflow Integration

### Automatic Capture Points

1. **Phase Transitions**
   ```bash
   session-helpers.sh start-phase [phase]
   # Prompts for pattern review before phase change
   ```

2. **Spec Validation** (when available)
   ```bash
   scripts/spec-sync-validator.sh [spec-file]
   # Auto-captures spec divergence patterns
   ```

3. **Pre-Compaction Review**
   ```bash
   session-helpers.sh start-phase compact
   # Special final review prompt for critical learning
   ```

### Manual Capture Methods

1. **Command-Line Logging**
   ```bash
   session-helpers.sh log-error-pattern \
     "Setting up Docker environment" \
     "Permission denied on port 80" \
     "Use unprivileged port and nginx proxy" \
     "docker,permissions,nginx,port"
   ```

2. **Interactive Checkpoint**
   ```bash
   session-helpers.sh checkpoint-errors
   # Full interactive pattern capture session
   ```

### Data Flow

```
Implementation Issues → Manual Logging → session-log.xml
                     ↓                        ↓
Phase Transitions → Checkpoint Review → <manual-errors>
                     ↓                        ↓
Compaction Process → Pattern Extraction → error-patterns.xml
                     ↓                        ↓
WorkTree Cleanup → Learning Preserved → Organizational Knowledge
```

### Best Practices

**When to Log Patterns:**
- Significant implementation challenges resolved
- Specification gaps discovered during coding
- Architecture decisions that required course corrections
- Tool/environment issues affecting development

**Pattern Quality:**
- **Context**: Specific situation when error occurred
- **Failure**: Detailed description of what went wrong
- **Solution**: Actionable resolution steps
- **Keywords**: Searchable tags for future reference

**Timing Recommendations:**
- Log immediately when patterns are fresh
- Use phase checkpoints for systematic review
- Final review before compaction to catch missed learning

## Related Documentation

- [Manual Error Patterns Guide](../docs/manual-error-patterns-guide.md) - Comprehensive usage guide
- [Issue Orchestration Architecture](../docs/issue-orchestration-architecture.md) - Workflow integration
- [Commands README](../commands/README.md) - Command reference

## Usage Examples

See the [Manual Error Patterns Guide](../docs/manual-error-patterns-guide.md) for detailed examples and advanced usage patterns.