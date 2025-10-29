# /prime_architecture - Code Quality Enforcement & Anti-Patterns

## Purpose
Load comprehensive architecture enforcement rules, code quality gates, and anti-pattern detection for systematic code quality management. This module ensures consistent architectural decisions and prevents common design problems.

## Usage
```
/prime_architecture
```

## Architecture Enforcement

### Before Any Code Changes
REQUIRED CHECKS (Ask these explicitly):
1. "What is the single responsibility of each module I'm touching?"
2. "Am I mixing UI concerns with business logic?"
3. "Could this logic live in fewer files?"
4. "Is there a single source of truth for this state?"

### Mandatory Context Building
BEFORE implementing ANY fix, you MUST:

1. **Check for Known Patterns**
   - Review project CLAUDE.md DISCOVERED PATTERNS section
   - If issue matches known pattern, apply documented solution
   - Don't recreate solutions that already exist

2. **Pattern Investigation** (if not in discovered patterns)
   ```bash
   # Search for similar closed issues
   gh issue list --state closed --search "[keywords]" --limit 20
   
   # Check git history for related fixes
   git log --oneline --grep="[keyword]" --since="3 months ago"
   
   # Analyze codebase for related problems
   grep -r "[pattern]" src/ --include="*.tsx" --include="*.ts" | head -20
   ```

3. **Architectural Red Flag Detection**
   IF finding ANY of these:
   - 3+ commits with similar keywords (null, undefined, error pattern)
   - 2+ closed issues with related symptoms
   - Multiple files handling same data transformation differently
   - Similar fixes in recent git history
   
   → **STOP**: This is likely architectural, not isolated
   → Document pattern in TodoWrite
   → Propose systematic solution before implementing

4. **Pattern Documentation Requirement**
   When NEW architectural pattern detected:
   - Add to project CLAUDE.md DISCOVERED PATTERNS section
   - Include: Issues, symptoms, root cause, solution, prevention, detection
   - Commit this documentation with your fix

### Complexity Triggers
IF I need to modify >3 files for one feature:
→ STOP and ask: "Why is this logic scattered?"

IF a component imports from >2 different logic modules:
→ STOP and ask: "Is this component doing too much?"

IF I'm debugging across >2 files:
→ STOP and ask: "Should this logic be in one place?"

### Separation Checks
BEFORE writing any function, ask:
- Does this function do one thing?
- Is it in the right module for its responsibility?
- Would a new developer know where to find this logic?

## Implementation Workflow

### Required Architecture Phase
When implementing any feature:

1. FIRST: Answer these questions explicitly:
   - Where does each piece of logic belong?
   - What is the data flow?
   - Which module owns which state?

2. SECOND: Draw simple diagram:
   Component → Store → Service → Storage
   
3. THIRD: Identify any violations:
   - Mixed concerns?
   - Multiple owners of same data?
   - Circular dependencies?

4. ONLY THEN: Start coding

## Code Quality Gates

### Automatic Stops
NEVER write code that:
- Puts business logic in UI components
- Has the same data in multiple places
- Requires understanding >2 modules to debug
- Mixes concerns in a single function

IF I start to do any of these → STOP and redesign

## Anti-Pattern Detection

### Red Flags
When I see myself:
- Adding "just one more thing" to an existing function
- Importing complex utilities into UI components  
- Copying similar logic between files
- Fighting with state synchronization
- Debugging across multiple modules

→ PAUSE and ask: "Is this a design problem?"

### Good Patterns
Look for opportunities to:
- Move logic into single-purpose services
- Make data flow in one direction only
- Keep components simple and predictable
- Have one source of truth for each piece of state

## Code Review Self-Checks

### Before Committing
Ask explicitly:
1. "If I were debugging this feature, how many files would I need to understand?"
   → Should be ≤2

2. "If someone asked where the X logic lives, could I point to one place?"
   → Should be yes

3. "Does each file have a clear, single purpose?"
   → Should be yes
   
4. "Is the data flow easy to follow?"
   → Should go in one direction

5. "Did I check for existing patterns before implementing this fix?"
   → Should be yes

6. "If this is a recurring pattern, did I document it for future reference?"
   → Should be yes

7. "Does this fix prevent the entire class of problems, not just this instance?"
   → Should be yes for architectural issues

## Architectural Design Principles

### Single Responsibility
- **Services**: Business logic only
- **Stores**: Current state only  
- **Components**: Rendering and user interaction only
- **Storage**: Persistence only

### Data Flow Clarity
```
User Input → Component → Store → Service → Storage
     ↑                                    ↓
Display ← Component ← Store ← Service ← Load
```

### Debugging Simplicity
If debugging requires understanding >2 files, architecture needs refactoring.