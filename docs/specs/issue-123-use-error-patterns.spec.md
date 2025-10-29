# Issue #123: Error Patterns Are Extracted But Never Used By Agents

**Status**: Draft
**Priority**: High
**Type**: Bug - Wasted Extraction Effort
**Created**: 2025-10-23

## Problem Statement

The compaction system extracts error patterns to `.orchestration/error-patterns.xml` with sophisticated signature-based deduplication, but **no agents actually load or use these patterns**. This represents organizational theatre - we pretend patterns prevent repeated mistakes, but they provide zero actual value.

### Evidence

**Only writer**: `scripts/compact-issue.sh:278` - Extracts and writes patterns

**Claims to use it** (but doesn't):
- `agents/issue-orchestrator.md:26` - "Load `.orchestration/error-patterns.xml` - Known failure modes and solutions"
- `agents/implement-agent.md:74` - "Load from `.orchestration/error-patterns.xml` - Known implementation pitfalls"
- `agents/spec-agent.md:97` - "Load from `.orchestration/error-patterns.xml` - Known specification pitfalls"

**Reality**: No code actually loads the file and injects patterns into agent prompts or spawned agent contexts.

### Impact

After 31+ issues, we have 50+ patterns that claim to prevent repeated mistakes but:
- Never appear in agent context windows
- Never influence agent behavior
- Waste extraction effort during compaction
- Create false confidence in organizational learning

## Goals

**Primary Goal**: Make error patterns actionable by integrating them into agent execution flows.

**Success Metrics**:
1. Agents that spawn other agents inject relevant error patterns into prompts
2. Pattern matching filters patterns by relevance (keywords, issue similarity)
3. Patterns appear in agent context and influence behavior
4. Zero wasted extraction effort

## Solution Design

### Architecture: Two-Tier Pattern Loading

**Tier 1: Agent Spawning (High-Level Orchestrators)**
- issue-orchestrator, implement-agent, spec-agent spawn other agents
- Load error-patterns.xml when constructing spawn prompts
- Filter patterns by relevance to spawned agent's task
- Inject top 3-5 patterns into Task() prompt

**Tier 2: Direct Agent Execution (Low-Level Workers)**
- terminal-worker, compact-agent execute tasks directly
- Load error-patterns.xml at startup if relevant to task domain
- Display loaded patterns in working memory section

### Pattern Filtering Strategy

**Filter by**:
1. **Keywords**: Match task description against pattern keywords
2. **Confidence**: Only use high/medium confidence patterns
3. **Recency**: Prefer recently updated patterns
4. **Category**: Match task type (automation, validation, etc.)

**Limit**: Top 3-5 patterns max to avoid context bloat

### Implementation Components

#### Component 1: Pattern Loader Utility

**File**: `scripts/load-error-patterns.sh` or Python utility

**Function**:
```bash
load_error_patterns(task_keywords, max_patterns=5)
  → Returns: List of relevant patterns sorted by relevance
```

**Logic**:
1. Parse `.orchestration/error-patterns.xml`
2. Score patterns by keyword overlap + confidence + recency
3. Return top N patterns formatted for injection

**Output Format**:
```
Known Error Patterns (relevant to this task):
1. [Pattern ID] {context} → {failure} → {solution}
2. [Pattern ID] {context} → {failure} → {solution}
...
```

#### Component 2: Agent Template Updates

**Agents to update**:
- `agents/issue-orchestrator.md` - Update spawning prompts
- `agents/implement-agent.md` - Update spawning prompts
- `agents/spec-agent.md` - Update spawning prompts
- `agents/compact-agent.md` - Load patterns at startup (if relevant)

**Template addition** (for spawning agents):
```python
# Load relevant error patterns for task context
Task(
    subagent_type="terminal-worker-implementer",
    description="Implement feature X",
    prompt=f"""
You are implementing: {task_description}

Known Error Patterns (avoid these):
{load_error_patterns(task_keywords)}

Your task:
...
    """
)
```

**Template addition** (for direct execution agents):
```markdown
### Persistent Memory (Long-term Knowledge)
Load from:
- `.orchestration/ARCHITECTURAL-CHANGELOG.md` - Breaking changes
- `.orchestration/error-patterns.xml` - Known failure modes (CRITICAL: Load and review)
  Format patterns as: [ID] Context → Failure → Solution
  Display in working memory if relevant to current task
```

#### Component 3: Validation Tests

**Test 1: Pattern Loading Works**
- Create test error-patterns.xml with known patterns
- Call load_error_patterns() with matching keywords
- Verify relevant patterns returned

**Test 2: Spawning Injection Works**
- Mock issue-orchestrator spawning implement-agent
- Verify error patterns appear in Task() prompt
- Verify patterns match task keywords

**Test 3: Direct Loading Works**
- Spawn compact-agent with task
- Verify agent loads and displays patterns in working memory
- Verify patterns influence behavior (harder to test)

## Implementation Plan

### Phase 1: Create Pattern Loader Utility
**Tasks**:
1. Create `scripts/load-error-patterns.py` with filtering logic
2. Add keyword scoring algorithm
3. Add confidence/recency weighting
4. Add output formatting for injection
5. Test with current error-patterns.xml

**Acceptance**:
- Utility loads XML successfully
- Returns top N patterns for given keywords
- Output format suitable for prompt injection

### Phase 2: Update Spawning Agents
**Tasks**:
1. Update issue-orchestrator.md spawning templates
2. Update implement-agent.md spawning templates
3. Update spec-agent.md spawning templates
4. Add load_error_patterns() calls before Task() invocations
5. Inject patterns into prompt parameter

**Acceptance**:
- Spawned agents receive error patterns in prompts
- Patterns are relevant to spawned task
- No context window bloat (max 5 patterns)

### Phase 3: Update Direct Execution Agents
**Tasks**:
1. Update compact-agent.md to load patterns at startup
2. Update any other direct-execution agents
3. Add pattern display in working memory sections
4. Test pattern visibility in agent execution

**Acceptance**:
- Agents load and display patterns when spawned
- Patterns appear in working memory context
- Agent behavior shows awareness of patterns (qualitative)

### Phase 4: Validation & Documentation
**Tasks**:
1. Create test suite for pattern loading
2. Test spawning injection in real scenarios
3. Update ARCHITECTURAL-CHANGELOG.md with pattern usage
4. Document pattern injection in agent README
5. Add monitoring for pattern usage effectiveness

**Acceptance**:
- All tests passing
- Documentation updated
- Patterns provably used in agent execution
- Zero wasted extraction effort

## Edge Cases & Considerations

### Edge Case 1: Empty error-patterns.xml
**Scenario**: New repository or no patterns yet
**Handling**: load_error_patterns() returns empty list gracefully, agents proceed normally

### Edge Case 2: No Keyword Matches
**Scenario**: Task keywords don't match any pattern keywords
**Handling**: Return top N patterns by confidence/recency anyway, or return empty (debate)

### Edge Case 3: Context Window Limits
**Scenario**: Large patterns + large prompts → token overflow
**Handling**: Limit to top 3 patterns max, truncate pattern text if needed

### Edge Case 4: Pattern Quality Issues
**Scenario**: Low-quality patterns pollute agent context
**Handling**: Only load high/medium confidence patterns, ignore low confidence

## Rollout Strategy

### Option 1: Incremental Rollout
1. Deploy pattern loader utility
2. Update issue-orchestrator first, test for 5 issues
3. Update implement-agent, test for 5 issues
4. Update spec-agent and others
5. Monitor effectiveness, adjust filtering

### Option 2: Big Bang Rollout
1. Deploy all changes at once
2. Monitor first 3 issues closely
3. Roll back if issues arise
4. Adjust filtering based on feedback

**Recommendation**: Option 1 (Incremental) - safer, allows feedback loop

## Success Validation

### How We Know It Works

**Immediate Validation**:
1. Run agent spawn command → check Task() prompt includes patterns
2. Run compact-agent → check working memory displays patterns
3. Check agent responses reference pattern content

**Long-term Validation**:
1. Monitor if agents avoid errors documented in patterns
2. Track if pattern keywords match actual task keywords (precision)
3. Track if agents reference patterns in decisions (qualitative)
4. Measure reduction in repeated errors (quantitative)

**Metrics to Track**:
- Pattern injection rate: % of spawns that include patterns
- Pattern relevance: % of injected patterns with keyword overlap
- Error reduction: Compare error frequency pre/post pattern usage
- Agent citations: Count of agent responses referencing patterns

## Out of Scope

**Not doing in this issue**:
1. Improving pattern extraction quality (separate issue)
2. Adding pattern categories beyond existing (separate issue)
3. Building ML-based relevance scoring (future enhancement)
4. Pattern versioning/deprecation (future enhancement)
5. User-facing pattern search UI (future enhancement)

## Acceptance Criteria

**Must Have**:
1. ✅ Pattern loader utility exists and works
2. ✅ issue-orchestrator injects patterns when spawning agents
3. ✅ implement-agent injects patterns when spawning agents
4. ✅ spec-agent injects patterns when spawning agents
5. ✅ Patterns appear in spawned agent prompts
6. ✅ Patterns filtered by relevance (max 5 per spawn)
7. ✅ Tests validate pattern loading and injection
8. ✅ Documentation updated in ARCHITECTURAL-CHANGELOG.md

**Should Have**:
1. ⭕ compact-agent loads patterns at startup
2. ⭕ Working memory displays loaded patterns
3. ⭕ Keyword scoring algorithm balances precision/recall

**Nice to Have**:
1. ⭕ Monitoring dashboard for pattern usage
2. ⭕ Pattern effectiveness metrics
3. ⭕ Automatic pattern quality scoring

## Related Issues

- Issue #134: Error patterns not updating (fixed write conditional)
- Issue #82: Organizational learning merge protection
- Issue #94: Architectural changelog (pattern documentation)

## Appendix: Current Error Patterns (Snapshot)

**Total Patterns**: 8 (as of 2025-10-23)

**Examples**:
1. `issue-14-001`: Using old .context/spec.md instead of docs/specs/iss-N-*.spec.md
2. `configuration-validation-b67b3d`: Missing validation for configuration parameters
3. `integration-authentication-1bdba4`: API authentication failed (403)
4. `authentication-environment-fc676b`: Missing environment variable for API key

**Pattern Structure**:
```xml
<pattern id="..." occurrences="N" confidence="high|medium|low">
  <context>When this happens</context>
  <failure>This goes wrong</failure>
  <solution>Do this instead</solution>
  <keywords>comma,separated,keywords</keywords>
  <signature>hash</signature>
</pattern>
```

## Questions for Discussion

None - specification is complete and ready for implementation.
