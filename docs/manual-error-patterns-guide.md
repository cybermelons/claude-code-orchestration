# Manual Error Pattern Capture Guide

## Overview

The orchestration system now includes comprehensive manual error pattern capture capabilities that enable organizational learning from implementation challenges. This hybrid approach combines reactive error detection with proactive checkpoint reviews to ensure valuable patterns are preserved for future issues.

## What Manual Error Pattern Capture Provides

- **Organizational Learning**: Capture insights that benefit future implementations
- **Pattern Recognition**: Build a knowledge base of common challenges and solutions
- **Context Preservation**: Maintain detailed context around failures and resolutions
- **Proactive Checkpoints**: Regular opportunities to reflect and capture learning
- **Automatic Integration**: Seamless integration with orchestration workflow

## When to Use Manual Error Pattern Capture

### During Implementation
- **Immediate Corrections**: When you discover and fix issues during coding
- **Architecture Pivots**: When initial approach needs significant changes
- **Spec Divergences**: When implementation reveals specification gaps
- **Tool/Environment Issues**: When setup or tooling creates unexpected challenges

### At Phase Transitions
- **Automatic Checkpoints**: Built-in prompts during phase transitions
- **Pre-Compaction Review**: Final opportunity before archiving session
- **Course Corrections**: When switching implementation strategies

### Validation Points
- **Spec-Sync Validation**: Automatic capture of specification divergences
- **Integration Testing**: When discovering interface mismatches
- **Performance Issues**: When optimization reveals design problems

## How to Use Manual Error Pattern Capture

### 1. Command-Line Manual Logging

```bash
# Direct error pattern logging
session-helpers.sh log-error-pattern \
  "NPM package installation in Docker" \
  "Permission denied during npm install" \
  "Use --unsafe-perm flag or run as root" \
  "npm,docker,permissions,install"
```

**Parameters:**
- **Context**: What you were doing when the error occurred
- **Failure Description**: Specific details of what went wrong
- **Solution**: How you resolved the issue
- **Keywords**: Comma-separated tags for future searchability

### 2. Interactive Checkpoint Logging

During phase transitions, the system automatically prompts for error pattern capture:

```bash
session-helpers.sh start-phase implementation

# Output:
# 🔍 Phase transition checkpoint - reviewing error patterns before entering: implementation
# 
# Any error patterns to log before continuing to implementation? (y/n): y
# 
# 📝 Enter error pattern details:
# Enter context: Setting up test environment
# Enter failure description: Database connection timeout in tests
# Enter solution: Increased timeout and added retry logic
# Enter keywords (comma-separated): database,testing,timeout,retry
# 
# ✅ Error pattern logged: E1696123456
# 
# Log another error pattern? (y/n): n
# ✅ Checkpoint complete. Proceeding to phase: implementation
```

### 3. Standalone Checkpoint Review

```bash
# Trigger checkpoint review without phase transition
session-helpers.sh checkpoint-errors
```

### 4. Pre-Compaction Final Review

When entering the compact phase, you get a special final review prompt:

```bash
session-helpers.sh start-phase compact

# Output:
# 🔍 Final Review: Any manual patterns to record?
#   - Were there immediate corrections during implementation?
#   - Any spec divergences discovered?
#   - Architecture decisions that changed course?
# 
# This is your last chance to capture learning before compaction.
```

## Integration Points

### Automatic Capture During Validation

The spec-sync-validator automatically captures divergence patterns:

```bash
# When running validation
scripts/spec-sync-validator.sh docs/specs/iss-14-fix-capture-manual-error.spec.md

# If divergences found, automatically logs:
# - Context: "spec-sync-validation"
# - Failure: Detailed divergence description
# - Solution: "spec-divergence-detected"
# - Keywords: "spec-sync,validation,divergence"
```

### Phase Transition Checkpoints

Every phase transition includes an optional checkpoint:

```bash
# These all trigger checkpoint prompts (unless --bypass-checkpoint used):
session-helpers.sh start-phase discussion
session-helpers.sh start-phase implementation
session-helpers.sh start-phase compact
session-helpers.sh start-phase complete
```

### Compaction Integration

During compaction, all manual error patterns are:
1. Extracted from session-log.xml
2. Merged into .orchestration/error-patterns.xml
3. Tagged with issue context for searchability
4. Preserved after worktree cleanup

## Best Practices

### What to Capture

**✅ Good Error Patterns:**
- Implementation challenges that took significant time to resolve
- Specification gaps discovered during coding
- Tool/environment setup issues that could affect others
- Architecture decisions that required course corrections
- Integration problems with clear solutions

**❌ Avoid Capturing:**
- Simple typos or syntax errors
- Well-documented standard procedures
- Temporary environment issues without general solutions
- Personal preference changes

### How to Write Effective Patterns

**Context:** Be specific about the situation
- ✅ "Implementing reactive state management in Svelte components"
- ❌ "Working on frontend"

**Failure Description:** Include enough detail for recognition
- ✅ "Store updates not triggering component re-renders when using derived stores"
- ❌ "Components not updating"

**Solution:** Provide actionable resolution
- ✅ "Use $: reactive statements instead of store.subscribe() in components"
- ❌ "Fixed the reactivity issue"

**Keywords:** Include searchable terms
- ✅ "svelte,reactivity,derived-stores,state-management"
- ❌ "frontend,bug"

### Timing Recommendations

**During Implementation:**
- Log patterns immediately when discovered and resolved
- Don't wait until phase transitions for critical learning

**At Phase Transitions:**
- Review recent work for missed patterns
- Focus on architectural or approach changes

**Pre-Compaction:**
- Final comprehensive review
- Ensure no major learning is lost
- Consider patterns that might benefit future similar issues

## Usage Examples

### Example 1: Docker Environment Issue

```bash
session-helpers.sh log-error-pattern \
  "Setting up development environment with Docker Compose" \
  "Container exits immediately with 'address already in use' error" \
  "Kill existing processes on port 3000 and add port conflict detection" \
  "docker,port-conflict,development,environment"
```

### Example 2: Specification Divergence

```bash
session-helpers.sh log-error-pattern \
  "Implementing user authentication flow" \
  "Spec called for JWT tokens but OAuth integration requires different flow" \
  "Updated spec to use OAuth2 flow and modified session management approach" \
  "oauth,jwt,authentication,spec-divergence"
```

### Example 3: Integration Challenge

```bash
session-helpers.sh log-error-pattern \
  "Integrating third-party API for data synchronization" \
  "API rate limiting causing test failures and incomplete syncs" \
  "Implemented exponential backoff and batch request queuing" \
  "api,rate-limiting,backoff,integration,testing"
```

## Troubleshooting

### Common Issues

**Error: "No active session found"**
```bash
# Solution: Start orchestration first
/issue 14  # or appropriate issue number
```

**Error: "All fields are required"**
```bash
# Solution: Ensure all parameters have content
session-helpers.sh log-error-pattern \
  "non-empty context" \
  "non-empty failure" \
  "non-empty solution" \
  "non-empty,keywords"
```

**Checkpoint not triggered during phase transition**
```bash
# Check if using bypass flag
session-helpers.sh start-phase implementation  # includes checkpoint
session-helpers.sh start-phase implementation --bypass-checkpoint  # skips checkpoint
```

### Verification

**Check logged patterns:**
```bash
# View current session patterns
grep -A 10 "manual-errors" .context/session-log.xml

# View organizational patterns
cat .orchestration/error-patterns.xml
```

**Verify compaction history:**
```bash
# Check if compaction preserved patterns
cat .orchestration/compaction-history.xml
```

## Advanced Usage

### Automated Error Detection Integration

For future enhancement, consider integrating with:
- Git commit hooks for automatic pattern detection
- CI/CD pipeline failure analysis
- IDE plugins for real-time pattern capture
- Test failure analysis for systematic pattern extraction

### Pattern Analysis

The captured patterns enable:
- Trend analysis across multiple issues
- Common failure mode identification
- Training data for improved specifications
- Knowledge base for new team members

## Related Documentation

- [Issue Orchestration Architecture](issue-orchestration-architecture.md) - Overall workflow context
- [Functional Orchestration Architecture](functional-orchestration-architecture.md) - Implementation details
- [Commands README](../commands/README.md) - General command usage
- [Spec Validation Guide](../scripts/README.md) - Automatic validation integration

This manual error pattern system ensures that valuable implementation knowledge is preserved and made available for future organizational learning, creating a continuous improvement feedback loop in the development process.