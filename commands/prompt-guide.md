# Prompt Engineering Workspace Guide

## When You Need a Prompt, Start Here

This guide contains battle-tested patterns for building excellent prompts. Whether you're creating agent instructions, tool descriptions, or any other type of prompt, these proven techniques will help you get better results faster.

## Quick Start Workflow

**Every time you need to build a prompt:**

1. **Generate baseline** with `Prompt_Generator_[MAKE_A_COPY].ipynb`
2. **Apply proven patterns** from this guide  
3. **Test systematically** with realistic inputs
4. **Iterate using workspace methodology**

## Proven Patterns for Excellent Prompts

### 1. Instruction Specificity Formula
*Source: docs/claude-code-best-practices.md - Anthropic experts*

**The transformation that works:**

| Vague Instruction | Expert-Level Instruction |
|------------------|-------------------------|
| add tests for foo.py | write a new test case for foo.py, covering the edge case where the user is logged out. avoid mocks |
| why does ExecutionFactory have such a weird api? | look through ExecutionFactory's git history and summarize how its api came to be |
| add a calendar widget | look at how existing widgets are implemented on the home page to understand the patterns and specifically how code and interfaces are separated out. HotDogWidget.php is a good example to start with. then, follow the pattern to implement a new CalendarWidget.php component |

**Apply this formula to any instruction:**
```
[Context: what to understand] + [Specific example: concrete reference] + [Approach: how to do it] + [Constraints: what to avoid/prefer]
```

**Why this works:**
- **Context** gives understanding before action
- **Specific examples** provide concrete anchors
- **Approach** guides the process, not just the outcome
- **Constraints** prevent common mistakes

### 2. Agent-Computer Interface (ACI) Optimization
*Source: docs/building-effective-agents.md - Anthropic research*

**For any prompt involving tools or structured output:**

✅ **Use Natural Formats:**
- Markdown for structured text
- Simple XML tags for clear sections
- Conversational flow for interactions

❌ **Avoid Artificial Overhead:**
- Complex JSON with nested escaping
- Precise line counts or character limits
- Heavy formatting requirements

**ACI Design Checklist:**
- [ ] Tool usage is obvious from examples
- [ ] Edge cases are documented
- [ ] Parameter descriptions are clear ("like docstrings for junior developers")
- [ ] Error handling is specified
- [ ] Model has space to "think" before constrained output

### 3. Variable Management Best Practices
*Source: Prompt_Generator_[MAKE_A_COPY].ipynb metaprompt*

**For prompts with variables:**

- **Minimize count**: 2-3 variables maximum
- **Use descriptive names**: `{$USER_PREFERENCES}` not `{$INPUT}`
- **Test grammar**: Ensure sentences work after substitution
- **Document clearly**: Explain what each variable should contain

**Variable placement strategy:**
```
Context and lengthy content → Variables with examples → Instructions for processing
```

### 4. Systematic Testing Approach

**Test every prompt with:**

1. **Realistic inputs** - Use actual data you expect to process
2. **Edge cases** - Empty inputs, very long inputs, unusual formats
3. **Variable substitution** - Check grammar and flow after replacement
4. **Failure mode identification** - Document what doesn't work and why

## Implementation Workflows

### For Simple Prompts (Single-turn, clear scope)
1. **Start with Prompt Generator** for structured baseline
2. **Apply specificity formula** to key instructions
3. **Add concrete examples** from your domain
4. **Test with realistic inputs**

### For Complex Prompts (Multi-step, tools, agents)
1. **Create working plan** (docs/working-plan.md methodology)
   - Document philosophy and approach
   - Break into manageable phases
2. **Track with todos** for granular progress
3. **Apply ACI principles** for tool design
4. **Use systematic testing** at each phase
5. **Iterate based on results**

### For Workspace Improvement
Apply these same patterns to improve the workspace itself:
- Use specificity formula for documentation
- Follow ACI principles for file organization
- Test patterns through real usage
- Document what works and what doesn't

## Real-World Applications

### Building Agent Instructions
**Before (Generic):**
```
You are an AI assistant that helps with coding tasks. Please complete the requested task.
```

**After (Workspace Pattern):**
```
You are a coding specialist that follows the instruction specificity patterns from this workspace. 

For each task, provide:
1. Context about what to understand first (examine existing code, dependencies, patterns)
2. Specific examples (reference actual files like "UserController.php shows the authentication pattern")  
3. Clear approach (step-by-step process, not just final outcome)
4. Relevant constraints ("avoid breaking existing tests", "maintain current API structure")

Use natural formats (markdown, simple sections) and ensure your tool usage is obvious with concrete examples.
```

### Creating Tool Descriptions
**Apply ACI principles:**
```
## file_search_tool

**Purpose**: Searches for files matching patterns in the codebase

**Usage Example**:
file_search_tool(pattern="*.py", directory="src/", exclude=["tests/", "__pycache__/"])

**Edge Cases**:
- Empty results: Returns clear message about no matches
- Invalid patterns: Suggests corrected syntax
- Permission errors: Explains which directories are inaccessible

**Parameters**:
- pattern: Glob pattern for matching (required) - Examples: "*.js", "user_*.py", "**/config.json"
- directory: Search location (optional, defaults to current) - Must be valid path
- exclude: Skip these patterns (optional) - List of glob patterns to ignore
```

## Success Indicators

**You'll know these patterns are working when:**

- **Faster iteration**: Less back-and-forth to get prompts working
- **Consistent results**: Prompts work reliably across different inputs
- **Easier debugging**: Clear where to look when prompts fail
- **Scalable complexity**: Can build sophisticated prompts systematically

## Workspace Self-Improvement

This guide demonstrates its own effectiveness by using the patterns it teaches:

- **Specificity**: Concrete examples from authoritative sources, not abstract advice
- **ACI Design**: Natural format, obvious structure, clear examples
- **Systematic Approach**: Organized workflow from simple to complex applications
- **Real Testing**: Patterns validated through actual workspace development

The workspace improves itself using these same patterns - proof they work for building excellent prompts.

## Meta-Pattern: The Workspace as Prompt

This entire repository is essentially a complex prompt that makes Claude excellent at prompt engineering. The CLAUDE.md file, documentation structure, and examples all work together as a meta-prompt system.

**Why this matters**: If these patterns can create a workspace that improves itself systematically, they can help you build excellent prompts for any purpose.

Use this workspace whenever you need to create or improve prompts. The patterns are proven, the methodology is systematic, and the results compound over time.