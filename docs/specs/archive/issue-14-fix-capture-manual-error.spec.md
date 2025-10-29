# Implementation Specification: fix: capture manual error patterns and spec divergences in organizational learning

**Issue**: #14
**Created**: 2025-09-30
**Status**: Draft
**Last Sync**: 2025-09-30T19:27:58Z

## Overview

**Problem:** Critical learning from manual error detection and immediate corrections is lost during compaction.

**Root Cause Analysis:**

**Current Gap:**
The orchestration system only captures errors from failed Task executions, missing valuable learning from:
- Manual corrections during implementation
- Spec-reality divergences discovered during validation
- Pattern inconsistencies caught by human review
- Immediately corrcorrected mistakes

**Example Lost Learning (Issue #12):**
During implementation, there was a critical divergence where the old `.context/spec.md` pattern was initially used instead of the correct `docs/specs/iss-N-*.spec.md` pattern. This was:
- ✅ Detected by human review
- ✅ Corrected immediately  
- ❌ **Never logged as an error**
- ❌ **Lost during compaction**
- ❌ **Not preserved in organizational learning**

**Current Error Detection Logic:**
```bash
# compact-issue.sh only looks for failed tasks
grep 'status="failed"' .context/session-log.xml
```

**Missing Scenarios:**
1. **Manual corrections** during spec/implementation alignment
2. **Validation divergences** that are resolved inline
3. **Pattern inconsistencies** caught during review
4. **Architecture decisions** that diverge from initial spec
5. **Human-detected anti-patterns** corrected immediately

## Implementation Requirements

### 1. Manual Error Pattern Recording
Add session helper for manual error logging:
```bash
~/.claude/scripts/session-helpers.sh log-error-pattern "context" "failure-description" "solution" "keywords"
```

### 2. Spec Divergence Tracking
During validation phase, capture and log any spec divergences:
- Automatic detection during spec-sync validation
- Manual logging during implementation review
- Track both resolved and unresolved divergences

### 3. Enhanced Compaction Logic
Update compaction to extract:
- Failed tasks (current)
- **NEW**: Manual error patterns from session log
- **NEW**: Spec divergences from validation phase
- **NEW**: Architecture decisions that changed course

### 4. Session Log Schema Enhancement
Add support for manual error recording in session-log.xml:
```xml
<manual-errors>
  <error id="E001" ts="2025-09-30T19:05:00Z">
    <context>Implementation specification artifact detection</context>
    <failure>Using old .context/spec.md pattern instead of docs/specs/iss-N-*.spec.md</failure>
    <solution>Always use docs/specs/iss-N-*.spec.md pattern, check actual file locations</solution>
    <keywords>spec, artifact, docs, implementation</keywords>
    <detected-by>human-review</detected-by>
  </error>
</manual-errors>
```

### 5. Validation Phase Integration
Enhance spec-sync-validator to:
- Detect and log pattern inconsistencies
- Record spec divergences automatically
- Suggest manual error pattern creation for human review

### 6. Pre-Compaction Review Gate
Add explicit final sweep step before compaction to ensure no learning is lost:
```bash
# Before ~/.claude/scripts/compact-issue.sh
echo "🔍 Final Review: Any manual patterns to record?"
echo "  - Were there immediate corrections during implementation?"
echo "  - Any spec divergences discovered?"
echo "  - Architecture decisions that changed course?"
echo ""
echo "Record patterns now with:"
echo "  ~/.claude/scripts/session-helpers.sh log-error-pattern ..."
echo ""
read -p "Continue with compaction? (y/N): " confirm
```
Integration at **Validate → Compact** phase transition

## Acceptance Criteria

- [ ] Manual error patterns can be recorded during any orchestration phase
- [ ] Spec divergences are automatically detected and logged during validation
- [ ] Compaction extracts both failed tasks AND manual error patterns
- [ ] Error patterns include human-detected issues and immediate corrections
- [ ] Session log schema supports manual error recording
- [ ] Organizational learning preserves all error patterns regardless of resolution speed
- [ ] Future orchestrations benefit from previously captured manual corrections
- [ ] **Pre-compaction review gate prompts for final manual pattern capture**
- [ ] **Validate → Compact phase transition includes explicit learning review**

## Implementation Priority

**High Priority** - This gap means we're losing our most valuable organizational learning. The patterns humans catch are often:
- The most subtle and important
- The hardest to detect automatically  
- The most valuable for preventing future issues
- The source of institutional knowledge that makes teams effective

## Example Lost Patterns to Recover

From Issue #12:
```xml
<pattern id="spec-path-inconsistency-001">
  <context>Implementation specification artifact detection</context>
  <failure>Using old .context/spec.md pattern instead of docs/specs/iss-N-*.spec.md</failure>
  <solution>Always use docs/specs/iss-N-*.spec.md pattern, check actual file locations</solution>
  <feed-to-future-tasks>spec, artifact, docs, implementation</feed-to-future-tasks>
  <detected-by>human-review</detected-by>
  <resolution-speed>immediate</resolution-speed>
</pattern>
```

**Risk Assessment:** Medium - Requires session log schema changes but isolated to orchestration system

**Success Metric:** Zero valuable learning lost due to immediate error correction

## 12-Factor Agents Compliance Review

**Score: 7.5/10** - Strong foundation with key improvements needed:

### Critical Improvements Required:
1. **Factor 7 (Human Interface)**: Replace shell prompts with structured tool calls
2. **Factor 12 (Stateless Reducer)**: Implement pure function state updates instead of direct XML modification
3. **Factor 11 (External Triggers)**: Add external API for pattern submission beyond active sessions

### Production Recommendations:
- Implement structured human approval tools for pre-compaction review
- Add state validation and rollback mechanisms
- Consider XML schema optimization for large sessions (`<merr>` vs `<manual-errors>`)
- Add pattern frequency analysis for organizational learning enhancement

## Acceptance Criteria

- [ ] Manual error patterns can be recorded during any orchestration phase
- [ ] Spec divergences are automatically detected and logged during validation
- [ ] Compaction extracts both failed tasks AND manual error patterns
- [ ] Error patterns include human-detected issues and immediate corrections
- [ ] Session log schema supports manual error recording
- [ ] Organizational learning preserves all error patterns regardless of resolution speed
- [ ] Future orchestrations benefit from previously captured manual corrections
### 1. Manual Error Pattern Recording
Add session helper for manual error logging:
```bash
~/.claude/scripts/session-helpers.sh log-error-pattern "context" "failure-description" "solution" "keywords"
```

## Implementation Scope

### In Scope
- [ ] Core functionality implementation
- [ ] User interface updates
- [ ] Testing and validation

### Out of Scope
- Performance optimizations (future iteration)
- Advanced features not in acceptance criteria

## Technical Requirements

### Data Model Changes
```typescript
// Define any data structure changes
interface NewInterface {
  // Properties and types
}
```

### API Changes
```typescript
// Define API endpoints or service changes
class NewService {
  // Methods and signatures
}
```

### UI Components
```typescript
// Define component interfaces
interface NewComponentProps {
  // Component props
}
```

## Dependencies

### Internal Dependencies
- [ ] Existing authentication system
- [ ] Current data validation patterns

### External Dependencies
- [ ] Third-party API integrations
- [ ] Browser compatibility requirements

## Implementation Plan

### Phase 1: Foundation
1. Research existing patterns and constraints
2. Design data models and interfaces
3. Create technical architecture

### Phase 2: Core Implementation
1. Implement core business logic
2. Create user interface components
3. Add integration with existing systems

### Phase 3: Integration & Testing
1. Write comprehensive tests
2. Perform integration testing
3. Validate against acceptance criteria

## Validation Criteria

### Unit Testing
- [ ] Test core functionality with valid inputs
- [ ] Test error handling with invalid inputs

### Integration Testing
- [ ] Test end-to-end workflow
- [ ] Test integration with external systems

### User Acceptance Testing
- [ ] User can complete primary workflow
- [ ] Error scenarios handled gracefully

## Risk Assessment

### High Risk
- **Integration Complexity**: Integration with existing systems may have unexpected dependencies
  - *Mitigation*: Early prototype and validation of integration points

### Medium Risk
- **Scope Creep**: Additional requirements may emerge during implementation
  - *Mitigation*: Strict adherence to acceptance criteria and regular stakeholder review

## Documentation Requirements

- [ ] Update API documentation
- [ ] Update user guide
- [ ] Add troubleshooting section
- [ ] Update changelog

## Definition of Done

- [ ] All acceptance criteria implemented
- [ ] Unit tests passing (>90% coverage)
- [ ] Integration tests passing
- [ ] Code review completed
- [ ] Documentation updated
- [ ] No regressions in existing functionality

---

## DEBATE MARKERS

<!-- Use these markers to flag areas needing discussion -->

### ✅ RESOLVED: Implementation Approach
**Question**: How should manual error pattern recording be integrated into the orchestration workflow?
**Options**:
- A) **Reactive Integration**: Add manual logging only when errors are detected, minimal workflow changes
- B) **Proactive Integration**: Build manual error recording into each phase, systematic capture
- C) **Hybrid Approach**: Reactive for immediate errors + proactive checkpoints at phase transitions

**Decision**: **Option C - Hybrid Approach**
- Manual logging available during any phase via `session-helpers.sh log-error-pattern`
- Proactive checkpoints at phase transitions: "Any errors/patterns to log before continuing?"
- Balances immediate capture with systematic coverage

### ✅ RESOLVED: Technical Architecture
**Question**: How should the session-log.xml schema be extended for manual error patterns?
**Options**:
- A) **Separate Section**: Add `<manual-errors>` section parallel to existing `<errors>` for task failures
- B) **Unified Schema**: Extend existing `<errors>` section with `source="manual|task"` attribute
- C) **Event Stream**: Add all manual errors as timestamped events in chronological `<events>` section

**Decision**: **Option A - Separate Section**
- Clean separation of concerns between task failures and manual error patterns
- Maintains existing extraction logic for task errors
- Simple dual-path extraction: failed tasks + manual errors during compaction

---

## Implementation Notes

<!-- Notes and decisions made during implementation -->

## Divergences from Spec

<!-- Track any deviations from original specification during implementation -->

<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->