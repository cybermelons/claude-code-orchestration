# Specification: Strip ANSI Codes from Hook Output in Agent Mode

**Issue**: #88
**Priority**: CRITICAL (Priority 2)
**ROI**: ⭐⭐⭐⭐ HIGH (400 token savings / 2 hours effort)
**Status**: Finalized

## 1. Problem Statement

The `hooks/pre-pr-creation.sh` hook outputs 56 echo statements with ANSI color codes. Each color code adds approximately 15 characters of formatting overhead, totaling ~400 tokens. This formatting is valuable for human readability but wasteful when hooks are executed in LLM agent context.

**Current Issues**:
- 400+ tokens of ANSI formatting overhead per hook execution
- Human-readable formatting loaded into LLM context unnecessarily
- Violates 12-Factor App principle of environment-based configuration
- No separation between human and agent output modes

## 2. Solution Design

### 2.1 Environment Variable Design

Introduce `AGENT_MODE` environment variable with binary behavior:

| Mode | AGENT_MODE Value | Behavior |
|------|------------------|----------|
| Human | unset or empty | Full ANSI color codes, emoji, human-friendly formatting |
| Agent | "true" or "1" | Stripped ANSI codes, structured output, minimal tokens |

### 2.2 Implementation Strategy

**Approach**: Conditional color variable assignment based on `AGENT_MODE`

```bash
# At script initialization (after set -euo pipefail)
if [ "${AGENT_MODE:-}" = "true" ] || [ "${AGENT_MODE:-}" = "1" ]; then
    # Agent mode: empty color variables
    GREEN=""
    RED=""
    YELLOW=""
    BLUE=""
    RESET=""
else
    # Human mode: full ANSI codes
    GREEN="\033[0;32m"
    RED="\033[1;31m"
    YELLOW="\033[1;33m"
    BLUE="\033[1;34m"
    RESET="\033[0m"
fi
```

**Rationale**:
- Minimal code changes (modify only color variable initialization)
- All existing echo statements remain unchanged
- Color codes become empty strings in agent mode
- No runtime performance impact
- Preserves human experience by default

### 2.3 File Changes

**Target File**: `hooks/pre-pr-creation.sh`

**Changes Required**:
1. Replace static color variable definitions (lines 15-20) with conditional logic
2. Add comment explaining AGENT_MODE behavior
3. No changes to any echo statements (56 statements remain as-is)

**Before**:
```bash
# Colors for output
GREEN="\033[0;32m"
RED="\033[1;31m"
YELLOW="\033[1;33m"
BLUE="\033[1;34m"
RESET="\033[0m"
```

**After**:
```bash
# Colors for output
# When AGENT_MODE=true, strip ANSI codes to reduce token overhead (~400 tokens saved)
# When unset, use full colors for human readability
if [ "${AGENT_MODE:-}" = "true" ] || [ "${AGENT_MODE:-}" = "1" ]; then
    GREEN=""
    RED=""
    YELLOW=""
    BLUE=""
    RESET=""
else
    GREEN="\033[0;32m"
    RED="\033[1;31m"
    YELLOW="\033[1;33m"
    BLUE="\033[1;34m"
    RESET="\033[0m"
fi
```

## 3. Testing Strategy

### 3.1 Manual Testing

**Test Case 1: Human Mode (Default)**
```bash
cd /path/to/worktree
.context/session-log.xml exists
./hooks/pre-pr-creation.sh
# Expected: Colorful output with emojis
```

**Test Case 2: Agent Mode (AGENT_MODE=true)**
```bash
cd /path/to/worktree
.context/session-log.xml exists
AGENT_MODE=true ./hooks/pre-pr-creation.sh
# Expected: Plain text output, no ANSI codes
```

**Test Case 3: Agent Mode (AGENT_MODE=1)**
```bash
cd /path/to/worktree
.context/session-log.xml exists
AGENT_MODE=1 ./hooks/pre-pr-creation.sh
# Expected: Same as AGENT_MODE=true
```

### 3.2 Validation Criteria

**Success Criteria**:
1. In agent mode: Output contains NO ANSI escape sequences (`\033[`)
2. In human mode: Output contains all original ANSI codes
3. Script exit codes unchanged for all validation scenarios
4. Token count reduction of ~400 tokens in agent mode
5. All 56 echo statements function identically in both modes

**Regression Prevention**:
- Verify all error messages still display correctly
- Confirm validation logic unchanged (only formatting affected)
- Test all code paths (success, warnings, errors)

## 4. Implementation Plan

### Phase 1: Modify Hook Script
1. Open `hooks/pre-pr-creation.sh`
2. Locate color variable definitions (lines 15-20)
3. Replace with conditional AGENT_MODE logic
4. Add explanatory comment

### Phase 2: Testing
1. Test in human mode (default behavior)
2. Test in agent mode (AGENT_MODE=true)
3. Verify token count reduction
4. Confirm all validation paths work

### Phase 3: Documentation
1. Update hook script comments
2. Add AGENT_MODE to environment variable documentation (if exists)

## 5. Acceptance Criteria

- [ ] AGENT_MODE environment variable implemented
- [ ] Human mode (default) preserves all ANSI color codes
- [ ] Agent mode (AGENT_MODE=true) strips all ANSI codes
- [ ] Agent mode (AGENT_MODE=1) strips all ANSI codes
- [ ] All 56 echo statements function in both modes
- [ ] Script exit codes unchanged
- [ ] Token overhead reduced by ~400 tokens in agent mode
- [ ] Manual testing completed for both modes
- [ ] No regression in validation logic

## 6. Success Metrics

**Token Efficiency**:
- Before: ~400 tokens of ANSI overhead per execution
- After: 0 tokens in agent mode, 400 tokens in human mode
- Savings: 100% reduction in agent context

**Implementation Effort**:
- Estimated: 2 hours
- Lines changed: ~10 lines (color variable section)
- Risk: Very low (isolated change, no logic modification)

## 7. Future Considerations

**Potential Extensions** (out of scope for this issue):
- Apply same pattern to other hooks with colored output
- Create shared library function for AGENT_MODE color handling
- Add structured JSON output mode for agent parsing
- Extend to other output formatting (emojis, box drawing)

**Not Included**:
- Modifying any other scripts or hooks
- Changing echo statement structure
- Adding JSON output format
- Removing emoji characters
