# Command Documentation Standards

Standards and patterns for creating maintainable, user-focused command documentation in the Claude orchestration system.

## Core Principle: Two-File Pattern

**Every command should follow the two-file pattern:**

1. **Command file** (`commands/[name].md`) - User-facing usage and behavior (target: <150 lines)
2. **Script file** (`scripts/[name].sh`) - Implementation logic and execution

This separation ensures:
- Commands remain readable and maintainable
- Implementation complexity doesn't obscure usage
- Scripts can be tested and modified independently
- Documentation stays focused on user needs

## Command File Structure

### Required Frontmatter

```yaml
---
title: /command-name
description: Brief one-line description of command purpose
author: Claude
version: 1.0
category: orchestration|utility|analysis
dependencies: tool1, tool2, path/to/resource
context_required: worktree|none  # Optional
---
```

### Required Sections

1. **Title and Overview** (2-3 lines)
   - Command name as H1
   - Single-sentence purpose statement
   - Brief context about what problem it solves

2. **Usage** 
   - Show all command variations
   - Indicate required vs optional parameters
   - Use clear syntax notation

3. **Behavior**
   - What the command does (not how)
   - Reference the script implementation
   - Keep at user intention level

4. **Expected Output**
   - Show representative output examples
   - Include success and informational messages
   - Help users know what to expect

5. **Examples** (if command has variations)
   - Real-world use cases
   - Show different parameter combinations

6. **See Also** (recommended)
   - Related commands
   - Workflow connections

### Optional Sections (use judiciously)

- **Prerequisites** - If command has strict requirements
- **Error Handling** - If common errors need explanation
- **Detailed Documentation** - Link to deeper reference docs

## Line Limit Guidelines

- **Target: <80 lines** for simple commands (e.g., ace_init, issue-load)
- **Maximum: <150 lines** for complex commands (e.g., ace_plan, ace_research)
- If approaching 150 lines, move content to:
  - Script comments (implementation details)
  - Reference docs (system architecture, troubleshooting)
  - Examples section (consolidate use cases)

## Good Pattern Example: issue-load.md

**Why it's good:**
- 78 lines total - highly focused
- Clear two-step execution flow documented
- Expected behavior after script completes
- Links to related commands
- No implementation details (delegated to script)
- User can understand entire command in <2 minutes

**Key features:**
```markdown
## Behavior
Activates full orchestration for the specified issue:
1. **First**: `/prime_issue_orchestration` - loads behavioral patterns
2. **Then**: `~/.claude/commands/issue-load.sh {number}` - sets up worktree

## Expected Claude Behavior After Script
[Clear expectations for what happens next]
```

## Bad Pattern Example: Old compact-issue.md

**Why it needed improvement:**
- Mixed user guidance with system architecture
- Included detailed implementation specifications
- Error pattern deduplication algorithms in command docs
- 115 lines but felt longer due to density
- Required "Detailed Documentation" escape hatch

**What was fixed:**
- Moved system architecture to `docs/orchestration/compaction-system.md`
- Kept user-facing behavior in command file
- Reduced cognitive load for users
- Implementation details now in script and reference docs

## Agent-Spawning Commands (CRITICAL)

**Special Case**: Commands that spawn agents using the Task tool.

### The Problem

Slash commands are **prompts that expand**, not executables. When Claude reads a command file, it treats the content as instructions to follow, not documentation to reference.

**WRONG** (Issue #92 original mistake):
```markdown
## Agent Invocation

When you invoke `/finish <issue-number>`, use the Task tool:

```python
Task(
    subagent_type="issue-orchestrator",
    description="Complete issue #<NUMBER>",
    prompt="..."
)
```
```

This documents WHAT should happen but doesn't make it happen.

**CORRECT**:
```markdown
## Instructions

You must NOW spawn the issue-orchestrator agent to complete this issue.

Extract the issue number from the command arguments after /finish.

Then immediately use the Task tool with these exact parameters:
- subagent_type: "issue-orchestrator"
- description: "Complete issue #<NUMBER> end-to-end"
- prompt: "You are the issue-orchestrator agent for issue #<NUMBER>..."

Do NOT read this as documentation. Execute it immediately.
```

### Key Principles for Agent-Spawning Commands

1. **Use imperatives, not examples**
   - ❌ "When you invoke this, use Task tool..."
   - ✅ "You must NOW spawn the agent using Task tool..."

2. **Extract arguments from command context**
   - The issue number, flags, or parameters come from how user invoked the command
   - Parse these from the command arguments Claude receives

3. **Provide complete agent prompts inline**
   - Don't reference external templates
   - Include full structured prompt in the command file
   - Agent needs complete context to execute autonomously

4. **Signal execution vs documentation**
   - Start with "EXECUTE IMMEDIATELY" or similar
   - Use present-tense imperatives ("spawn", "invoke", "use")
   - Avoid conditional language ("should", "would", "could")

### Template for Agent-Spawning Commands

```markdown
---
title: /command-name
description: [Brief description]
category: orchestration
---

# /command-name - [Purpose]

[1-2 line overview]

## EXECUTE IMMEDIATELY

You must NOW spawn the [agent-type] agent to [accomplish goal].

**Extract from command arguments:**
- Issue number: Parse from "/command-name <NUMBER>" invocation
- Flags: Check for --flag-name if present

**Then use the Task tool:**

Invoke Task with:
- subagent_type: "[agent-type]"
- description: "[Short description with extracted args]"
- prompt: """
  You are the [agent-type] agent for [context].

  Mission: [What agent should accomplish]

  Context:
  - [Key context item 1]
  - [Key context item 2]

  Workflow:
  [Step-by-step instructions for agent]

  Success Criteria:
  [How agent knows it succeeded]
  """

Do NOT treat this as documentation. Execute the Task tool invocation NOW.

## [Documentation sections below can remain as reference]
```

### Testing Agent-Spawning Commands

**Manual verification:**
1. Invoke command: `/command-name <args>`
2. Verify Claude immediately uses Task tool (not reads documentation)
3. Check agent receives correct context
4. Confirm agent executes as expected

**Common failure mode:**
- Claude reads the command file as reference material
- Starts explaining what would happen
- Never actually spawns the agent
- **Root cause**: Used documentation style instead of imperative style

## Script Implementation Standards

### Script Structure

```bash
#!/bin/bash
# Description: [What this script does]
# Usage: [command] [args]
# Dependencies: [tools required]

set -euo pipefail  # Exit on error, undefined vars, pipe failures

# [Implementation logic]
```

### Script Responsibilities

- **Input validation** - Check arguments and prerequisites
- **Error handling** - Graceful failures with clear messages
- **Progress indicators** - Show user what's happening
- **Output formatting** - Consistent message style
- **Exit codes** - 0 for success, non-zero for failures

### Making Scripts Executable

Always set executable permission:
```bash
chmod +x scripts/[name].sh
```

## Testing Protocol

### Manual Testing Checklist

Before considering a command complete:

1. **Syntax validation**
   ```bash
   # Test command file renders correctly
   cat commands/[name].md
   ```

2. **Script execution**
   ```bash
   # Test with valid inputs
   scripts/[name].sh [valid-args]
   
   # Test with invalid inputs
   scripts/[name].sh [invalid-args]
   ```

3. **Integration testing**
   ```bash
   # Test command from Claude context
   /command-name [args]
   ```

4. **Documentation accuracy**
   - Verify examples actually work
   - Check all file paths are correct
   - Confirm output samples match reality

### Validation Questions

- Can a user understand the command in <2 minutes?
- Is the behavior clear without reading the script?
- Are examples copy-pasteable?
- Does error output guide users to solutions?
- Is the line count under target limits?

## Migration Guide: Command to Two-File Pattern

### Step 1: Identify Separation Points

Read current command file and categorize content:
- **Keep in command**: Usage, behavior, examples, expected output
- **Move to script**: Implementation logic, algorithms, detailed steps
- **Move to docs**: Architecture, system design, troubleshooting

### Step 2: Create Script File

```bash
# Extract any existing script logic
grep -A 999 "```bash" commands/[name].md > scripts/[name].sh

# Add proper script header
# Set executable permission
chmod +x scripts/[name].sh
```

### Step 3: Refactor Command File

Replace implementation sections with:
```markdown
## Behavior

[High-level description of what happens]

```bash
~/.claude/scripts/[name].sh "$@"
```
```

### Step 4: Move Deep Content to Reference Docs

Create `docs/[category]/[name]-reference.md` for:
- System architecture details
- Algorithm explanations
- Performance considerations
- Troubleshooting guides

Link from command file:
```markdown
## Detailed Documentation

**For implementation details and troubleshooting**:
- [System Reference](../docs/[category]/[name]-reference.md)
```

### Step 5: Validate Line Count

```bash
wc -l commands/[name].md
# Should be <80 for simple, <150 for complex
```

If still too long, identify sections to:
- Consolidate examples
- Move to reference docs
- Simplify explanations

## Command Template

Use this as starting point for new commands:

```markdown
---
title: /command-name
description: [One-line description]
author: Claude
version: 1.0
category: [category]
dependencies: [deps]
---

# Command Name

[2-3 line overview of purpose and context]

## Usage

```bash
/command-name [args]
```

**Required**: [parameter descriptions]
**Optional**: [parameter descriptions]

## Behavior

[High-level description of what happens]

```bash
~/.claude/scripts/command-name.sh "$@"
```

## Expected Output

```
[Representative output example]
```

## Examples

```bash
# [Use case 1]
/command-name [example-1]

# [Use case 2]
/command-name [example-2]
```

## See Also

- `/related-command` - [Brief description]
```

## Quality Standards

A well-documented command should:

- **Be immediately understandable** - User knows what it does in <30 seconds
- **Be actionable** - User can execute it without additional research
- **Be maintainable** - Can be updated without rewriting
- **Be consistent** - Follows established patterns
- **Be testable** - Examples can be validated
- **Be focused** - Stays within scope, delegates complexity

## Review Checklist

Before committing command documentation:

- [ ] Frontmatter complete with all required fields
- [ ] Two-file pattern followed (command + script) OR agent-spawning pattern
- [ ] **If agent-spawning command**: Uses imperatives, NOT documentation style
- [ ] **If agent-spawning command**: Tested that it spawns agent immediately
- [ ] Line count under target (<80 simple, <150 complex)
- [ ] Usage section shows all variations
- [ ] Behavior section references script (or agent invocation)
- [ ] Expected output includes examples
- [ ] Related commands linked in See Also
- [ ] Examples are copy-pasteable
- [ ] Script is executable (chmod +x) if applicable
- [ ] Manual testing completed
- [ ] Integration testing passed

## References

- **Good examples**: `commands/issue-load.md`, `commands/ace_init.md`
- **Command catalog**: See `commands/` directory for patterns
- **Script examples**: See `scripts/` directory for implementation patterns
- **Architecture docs**: See `docs/architecture/` for system context
