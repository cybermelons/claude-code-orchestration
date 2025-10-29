# Specification: ARCHITECTURAL-CHANGELOG.md for Agent Knowledge Transfer

**Issue**: #94
**Title**: Create ARCHITECTURAL-CHANGELOG.md for agent knowledge transfer
**Status**: Draft
**Created**: 2025-10-19

---

## Problem Statement

Agents working on new issues lack knowledge of major architectural changes from previous issues, leading to:
- Use of deprecated patterns/files from previous refactors
- Failure to follow critical patterns discovered in past issues
- Missing major architectural decisions and their rationale

**Current State**:
- `.orchestration/error-patterns.xml` - Tactical mistakes only
- `.orchestration/organizational-learning-{issue}.md` - Deep dive on specific issues
- No centralized "breaking changes / major patterns" index

**Result**: Agents must either:
1. Read ALL 20+ organizational learning files (50K+ tokens - expensive, slow)
2. Miss critical patterns and repeat mistakes
3. Rely on manually updated CLAUDE.md (breaks down at scale)

**12-Factor Agents Context** (Factor #3 - Own Your Context Window):
- Without centralized changelog: 50K+ tokens to find patterns
- With architectural changelog: 5K tokens for curated changes

---

## Proposed Solution

Create hierarchical knowledge system with three tiers:

```
TACTICAL (Per-Issue)
.orchestration/organizational-learning-{issue}.md
→ Deep dive: Specific pattern/solution
         ↓ extract
STRATEGIC (Cross-Issue) ← NEW
.orchestration/ARCHITECTURAL-CHANGELOG.md
→ Curated list of breaking changes & patterns
→ Agent reads this FIRST before starting work
         ↓ distill
PROJECT TRUTH (Always Current)
CLAUDE.md + /docs/architecture/
→ Current architecture state (not history)
```

---

## Implementation Plan

### 1. Template Creation

**Create**: `.orchestration/ARCHITECTURAL-CHANGELOG.md`

**Structure**:
```markdown
# Architectural Changelog
**Purpose**: Major changesets, breaking changes, and critical patterns for agent reference

## [Version/Date]

### Breaking Changes
- **Pattern Migration** (Issue #XXX)
  - ❌ DEPRECATED: `old-pattern`
  - ✅ USE: `new-pattern`
  - **Why**: Rationale
  - **Migration**: How to update

### Critical Patterns Added
- **Pattern Name** (Issue #XXX)
  - Pattern description
  - When to use
  - See: `.orchestration/organizational-learning-XXX.md`

### Architectural Decisions
- **Decision** - Rationale and context
```

**File Location**: `/Users/cybermelon/.claude/.orchestration/ARCHITECTURAL-CHANGELOG.md`

### 2. Workflow Integration

**Modify**: `~/.claude/scripts/compact-issue.sh`

**Add Logic**:
1. Detect "epic" or "breaking" labels on issues
2. Prompt user: "Does this issue introduce breaking changes or critical patterns? (y/n)"
3. If yes, extract changelog entries and append to ARCHITECTURAL-CHANGELOG.md
4. Auto-commit changelog with issue reference

### 3. Agent Prompt Updates

**Update Files**:
- `~/.claude/agents/spec-agent.md`
- `~/.claude/agents/implement-agent.md`
- `~/.claude/agents/issue-orchestrator.md`
- `~/.claude/agents/task-decomposer.md`
- `~/.claude/commands/finish.md`

**Add Section** (to each):
```markdown
## Persistent Memory

Before starting work, load:
1. `.orchestration/ARCHITECTURAL-CHANGELOG.md` - Breaking changes and critical patterns
2. `.orchestration/error-patterns.xml` - Tactical mistakes to avoid
3. Issue-specific context
```

### 4. Migration Script

**Create**: `~/.claude/scripts/migrate-architectural-changelog.sh`

**Purpose**: Mine existing organizational-learning files for historical patterns

**Logic**:
1. Scan all `.orchestration/organizational-learning-*.md` files
2. Extract breaking changes and critical patterns using pattern matching
3. Prompt user to classify each extracted pattern
4. Populate initial ARCHITECTURAL-CHANGELOG.md with validated patterns

### 5. Documentation

**Create**: `/Users/cybermelon/.claude/docs/knowledge-management.md`

**Content**:
- Knowledge hierarchy explanation
- When to use each artifact (tactical vs strategic vs project truth)
- How to mark issues as "breaking" or "epic"
- Examples of good changelog entries
- Agent consumption guide

---

## File Changes Required

### New Files
1. `.orchestration/ARCHITECTURAL-CHANGELOG.md` - Template with examples
2. `scripts/migrate-architectural-changelog.sh` - Migration script
3. `docs/knowledge-management.md` - Documentation

### Modified Files
1. `scripts/compact-issue.sh` - Add changelog extraction logic
2. `agents/spec-agent.md` - Add architectural changelog reference
3. `agents/implement-agent.md` - Add architectural changelog reference
4. `agents/issue-orchestrator.md` - Add architectural changelog reference
5. `agents/task-decomposer.md` - Add architectural changelog reference
6. `commands/finish.md` - Add architectural changelog reference

---

## Acceptance Criteria

- [ ] `.orchestration/ARCHITECTURAL-CHANGELOG.md` template exists with structure and examples
- [ ] `compact-issue.sh` prompts for breaking change classification
- [ ] Breaking changes are auto-appended during issue compaction
- [ ] At least 5 agent prompts updated to reference architectural changelog
- [ ] Documentation explains when to use each knowledge artifact
- [ ] Migration script can extract patterns from existing organizational learning files
- [ ] Token efficiency verified: Agents find breaking changes in <5K tokens vs >50K tokens

---

## Success Metrics

- **Token Efficiency**: 5K tokens vs 50K tokens to find breaking changes
- **Knowledge Transfer**: New agents avoid deprecated patterns immediately
- **Maintenance**: Auto-populated during compaction (minimal manual work)
- **Completeness**: No critical patterns missing from index
- **Adoption**: All new issues check changelog before implementation

---

## Dependencies

- Existing orchestration infrastructure
- `compact-issue.sh` script
- Agent prompt files
- `organizational-learning-*.md` files

---

## Risks and Mitigations

**Risk 1**: Changelog becomes stale if not maintained
- **Mitigation**: Automated extraction during compaction

**Risk 2**: Agents ignore changelog and still read all org learning files
- **Mitigation**: Update agent prompts to prioritize changelog first

**Risk 3**: Migration script extracts too much noise
- **Mitigation**: User validation before adding to changelog

**Risk 4**: Changelog grows too large (defeats token efficiency goal)
- **Mitigation**: Periodic review and archival of obsolete patterns

---

## Open Questions

None at this time.

---

## Related Issues

- Issue #36 - Phase enforcement and orchestration actions
- 12-Factor Agents documentation (Factor #3)

---

## Notes

This specification follows the established pattern from previous issues and aligns with the 12-Factor Agents principle of context window optimization.
