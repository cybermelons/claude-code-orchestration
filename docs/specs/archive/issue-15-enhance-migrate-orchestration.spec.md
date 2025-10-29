<!--
This specification serves as the contract between discussion and implementation phases.
All DEBATE markers must be resolved before implementation begins.
Any divergences discovered during implementation should be documented in the Divergences section.
-->

# Issue #15: Local Orchestration Enhancement Specification

## Problem Statement

**Current Challenge:** The orchestration system relies on bash scripts, manual XML parsing, and loose coordination, leading to:

1. **Type-unsafe orchestration** - Bash scripts with no type checking or validation
2. **Fragile state management** - Manual XML parsing prone to errors and drift
3. **Difficult testing** - Shell scripts hard to unit test and validate
4. **Poor IDE support** - No autocomplete, type hints, or refactoring for bash
5. **Limited tooling** - Custom operations scattered across multiple shell scripts

**Root Causes:**
- Bash as primary orchestration language (no type safety)
- Direct XML manipulation instead of structured state management
- Custom tools implemented as separate shell scripts
- No centralized orchestration logic or coordination layer

## Proposed Solution

**Replace bash orchestration scripts with TypeScript CLI** that provides type-safe, testable coordination logic.

### Key Insight: Keep It Simple

You don't need SDK APIs, MCP servers, or background processes. Just **better tooling**:

**What stays the same:**
- ✅ Agent execution via `Task(agent-name:*)`
- ✅ OAuth authentication (no API keys)
- ✅ Slash commands (`~/.claude/commands/*.sh`)
- ✅ Hooks (`~/.claude/hooks/*.sh`)
- ✅ Session XML as source of truth

**What TypeScript CLI adds:**
- Type-safe state management (better than bash/Python XML parsing)
- Testable orchestration logic (unit tests for workflows)
- IDE support and refactoring (autocomplete, go-to-definition)
- Structured tool classes (GitHub, Git, Error Learning)
- Better error handling and validation

## Current vs Proposed Architecture

### Current Architecture
```
GitHub Issue → Bash Scripts → XML Parsing → Manual Coordination
     ↓              ↓              ↓                ↓
  issue-load.sh → compute-state.py → session-log.xml → Task tool spawning
                                                              ↓
                                                    Claude Code agents (markdown)
```

### Proposed TypeScript CLI Orchestration
```
GitHub Issue → Slash Command → TypeScript CLI → Type-Safe Logic
     ↓               ↓               ↓                ↓
  issue-load.sh → validate.sh → cli.js → StateManager.ts + Tool Classes
                                   ↓                ↓
                            Runs & Exits      (No background processes)
                                   ↓
                            Shows Results
```

**Key Difference:** TypeScript CLI provides better tooling for same workflows, doesn't change them.

## Detailed Architecture Components

### 1. Type-Safe State Management

**Current: Bash + Python XML Parsing**
```bash
# Fragile, no type safety
state=$(python3 ~/.claude/scripts/compute-state.py)
issue_num=$(echo "$state" | jq -r '.issue_number')
```

**Proposed: TypeScript State Manager**
```typescript
// Type-safe, testable
interface SessionState {
  issue_number: number;
  current_phase: 'discussion' | 'execute' | 'validate' | 'compact' | 'complete';
  spec_status: 'none' | 'draft' | 'finalized';
  task_queue: Task[];
  blocking_actions: string[];
}

class SessionStateManager {
  async loadState(sessionPath: string): Promise<SessionState> {
    const xml = await fs.readFile(sessionPath, 'utf-8');
    return parseSessionXML(xml); // Typed parsing
  }

  async updateState(sessionPath: string, updates: Partial<SessionState>): Promise<void> {
    // Type-safe updates
  }
}
```

### 2. Custom Tools as Local TypeScript Classes

**Current: Scattered Shell Scripts**
```bash
# ~/.claude/scripts/github-ops.sh
gh issue view $1 --json title,body
```

**Proposed: Typed Tool Classes**
```typescript
class GitHubTool {
  async getIssue(issueNumber: number): Promise<GitHubIssue> {
    // Wraps gh CLI with types
    const { stdout } = await exec(`gh issue view ${issueNumber} --json ...`);
    return JSON.parse(stdout); // Type-checked
  }

  async createPR(options: PROptions): Promise<PullRequest> {
    // Type-safe PR creation
  }
}

class GitWorkflowTool {
  async createWorktree(issue: number): Promise<Worktree> {
    // Type-safe worktree management
  }

  async commitChanges(opts: CommitOptions): Promise<string> {
    // Conventional commits with type checking
  }
}
```

### 3. TypeScript CLI for Slash Commands

**Slash commands call TypeScript CLI** for better coordination logic:

```bash
# ~/.claude/commands/validate.sh
#!/bin/bash
node ~/.claude/orchestration-sdk/cli.js validate "$@"
```

```bash
# ~/.claude/commands/decompose.sh
#!/bin/bash
node ~/.claude/orchestration-sdk/cli.js decompose "$@"
```

```bash
# ~/.claude/commands/state.sh
#!/bin/bash
node ~/.claude/orchestration-sdk/cli.js state "$@"
```

### 4. CLI Command Implementation

TypeScript can be invoked from slash commands:

```typescript
// orchestration-sdk/cli.ts
#!/usr/bin/env node

import { program } from 'commander';
import { StateManager } from './state/manager.js';
import { GitHubTool } from './tools/github.js';

program
  .command('validate')
  .action(async () => {
    const state = await StateManager.load();
    // Coordinate validation workflow
  });

program
  .command('decompose')
  .action(async () => {
    const state = await StateManager.load();
    // Prepare task decomposition
  });

program.parse();
```

Called from existing bash slash commands:
```bash
# ~/.claude/commands/validate.sh
#!/bin/bash
node ~/.claude/orchestration-sdk/cli.js validate
```

## Implementation Strategy

### What Gets Built

1. **TypeScript State Management** (`orchestration-sdk/state/`)
   - Session state interfaces
   - XML parser with types
   - State update helpers
   - Validation logic

2. **Custom Tool Classes** (`orchestration-sdk/tools/`)
   - GitHub integration (wraps `gh` CLI)
   - Git workflow (wraps git commands)
   - Error pattern learning (JSONL database)
   - All run locally, no API calls

3. **CLI Utilities** (`orchestration-sdk/cli.ts`)
   - Slash command entry point
   - State management commands
   - Tool invocation wrappers
   - Workflow coordination

4. **Test Suite** (`orchestration-sdk/tests/`)
   - Unit tests for state management
   - Integration tests for tools
   - Validation tests for types
   - CLI command tests

### What Stays the Same

1. ✅ **Agents** - Still `~/.claude/agents/*.md` (no changes)
2. ✅ **Claude Code Terminal** - Still your main interface
3. ✅ **OAuth Auth** - No API keys needed
4. ✅ **Task Tool** - Still spawn agents via `Task(agent:prompt)`
5. ✅ **Existing Slash Commands** - Can call TypeScript helpers
6. ✅ **Session XML** - Still source of truth (TypeScript just reads it better)

## Technical Implementation Details

### State Management

**Interface Definitions:**
```typescript
// orchestration-sdk/types/session.ts
export interface SessionState {
  issue: number;
  worktree: string;
  phases: {
    discussion: PhaseStatus;
    execute: PhaseStatus;
    validate: PhaseStatus;
    compact: PhaseStatus;
    complete: PhaseStatus;
  };
  spec: {
    status: 'none' | 'draft' | 'finalized';
    path: string;
    last_sync: string;
    debates_resolved: boolean;
  };
  tasks: Task[];
  locks: FileLock[];
  errors: ErrorRecord[];
  checkpoints: Checkpoints;
}

export interface PhaseStatus {
  status: 'none' | 'pending' | 'in_progress' | 'completed';
  start: string;
  end: string;
}

export interface Task {
  id: string;
  type: string;
  status: 'pending' | 'in_progress' | 'completed' | 'failed';
  description: string;
  assigned_to?: string;
}
```

**XML Parser:**
```typescript
// orchestration-sdk/state/xml-parser.ts
import * as xml2js from 'xml2js';

export class SessionXMLParser {
  async parse(xmlPath: string): Promise<SessionState> {
    const content = await fs.readFile(xmlPath, 'utf-8');
    const parsed = await xml2js.parseStringPromise(content);

    // Type-safe conversion
    return {
      issue: parseInt(parsed.session.$.issue),
      worktree: parsed.session.$.worktree,
      phases: this.parsePhases(parsed.session.phases[0]),
      spec: this.parseSpec(parsed.session.spec[0]),
      tasks: this.parseTasks(parsed.session.tasks[0]),
      // ...
    };
  }

  async write(xmlPath: string, state: SessionState): Promise<void> {
    // Convert back to XML format
  }
}
```

### Custom Tools Implementation

**GitHub Tool:**
```typescript
// orchestration-sdk/tools/github.ts
import { exec } from 'child_process';
import { promisify } from 'util';

const execAsync = promisify(exec);

export class GitHubTool {
  async getIssue(issueNum: number): Promise<GitHubIssue> {
    const cmd = `gh issue view ${issueNum} --json number,title,body,state`;
    const { stdout } = await execAsync(cmd);
    return JSON.parse(stdout);
  }

  async updateIssueState(issueNum: number, state: 'open' | 'close'): Promise<void> {
    await execAsync(`gh issue ${state} ${issueNum}`);
  }

  async createPR(opts: PROptions): Promise<PullRequest> {
    const { title, body, base, head } = opts;
    const cmd = `gh pr create --title "${title}" --body "${body}" --base ${base} --head ${head} --json number,url`;
    const { stdout } = await execAsync(cmd);
    return JSON.parse(stdout);
  }
}
```

**Git Workflow Tool:**
```typescript
// orchestration-sdk/tools/git-workflow.ts
export class GitWorkflowTool {
  async createWorktree(issueNum: number): Promise<Worktree> {
    const branchName = `issue-${issueNum}`;
    const worktreePath = `worktrees/${branchName}`;

    await execAsync(`git worktree add -b ${branchName} ${worktreePath} main`);

    return {
      path: worktreePath,
      branch: branchName,
      issue: issueNum
    };
  }

  async commit(opts: CommitOptions): Promise<string> {
    const { message, files, cwd } = opts;

    // Stage files
    await execAsync(`git add ${files.join(' ')}`, { cwd });

    // Commit with conventional format
    const fullMessage = `${message}\n\n🤖 Generated with Claude Code`;
    await execAsync(`git commit -m "${fullMessage}"`, { cwd });

    // Get commit hash
    const { stdout } = await execAsync('git rev-parse HEAD', { cwd });
    return stdout.trim();
  }
}
```

### CLI Architecture

```typescript
// orchestration-sdk/cli.ts
#!/usr/bin/env node

import { Command } from 'commander';
import { SessionStateManager } from './state/manager.js';
import { GitHubTool } from './tools/github.js';

const program = new Command();

program
  .name('orchestration-cli')
  .description('Local orchestration CLI for Claude Code')
  .version('1.0.0');

program
  .command('state')
  .description('Show current orchestration state')
  .action(async () => {
    const manager = new SessionStateManager();
    const state = await manager.loadState('.context/session-log.xml');
    console.log(JSON.stringify(state, null, 2));
  });

program
  .command('validate')
  .description('Validate implementation against spec')
  .action(async () => {
    const manager = new SessionStateManager();
    const state = await manager.loadState('.context/session-log.xml');

    console.log(`Validating issue #${state.issue}...`);
    console.log(`Spec: ${state.spec.path}`);
    console.log(`Status: ${state.spec.status}`);

    // Prepare validation context for agent
    // (You would then manually run: Task(spec-sync-validator:...))
  });

program.parse();
```

**Bash slash commands call TypeScript:**
```bash
# ~/.claude/commands/state.sh
#!/bin/bash
node ~/.claude/orchestration-sdk/cli.js state
```

## Files Affected

### New Files Created

```
~/.claude/orchestration-sdk/
├── package.json                   # Dependencies (xml2js, commander, @types/node)
├── tsconfig.json                  # TypeScript config
├── cli.ts                         # CLI entry point
├── types/
│   ├── session.ts                 # Session state interfaces
│   ├── github.ts                  # GitHub types
│   └── git.ts                     # Git types
├── state/
│   ├── manager.ts                 # State management
│   ├── xml-parser.ts              # XML parsing
│   └── validator.ts               # State validation
├── tools/
│   ├── github.ts                  # GitHub integration
│   ├── git-workflow.ts            # Git operations
│   └── error-learning.ts          # Error patterns
└── tests/
    ├── state.test.ts              # State management tests
    ├── tools.test.ts              # Tool tests
    └── integration.test.ts        # End-to-end tests
```

### Files Modified

```
~/.claude/commands/*.sh            # Call TypeScript CLI
```

### Files Unchanged

```
~/.claude/agents/*.md              # Agents stay as markdown
~/.claude/hooks/*.sh               # Hooks unchanged
.context/session-log.xml           # Still source of truth
```

## Acceptance Criteria

### Phase 1: Type-Safe State Management
- [x] Session state TypeScript interfaces defined
- [x] XML parser with type validation
- [x] State manager class with load/update methods
- [x] Unit tests for state operations
- [x] Integration with existing session-log.xml format

### Phase 2: Custom Tool Implementation
- [x] GitHub tool class (wraps gh CLI)
- [x] Git workflow tool class (wraps git)
- [x] Error pattern learning tool
- [x] Unit tests for each tool

### Phase 3: CLI Integration
- [x] CLI with state, validate, decompose commands
- [ ] Slash commands updated to call TypeScript CLI
- [ ] End-to-end integration tests
- [x] Documentation for CLI usage

### Success Criteria

**Zero External Dependencies:**
- [x] No API keys required
- [x] No external SDK API calls
- [x] Works with Claude Code Terminal OAuth only
- [x] All tools run locally

**Type Safety:**
- [x] All state operations type-checked
- [x] Tool interfaces fully typed
- [x] IDE autocomplete works throughout
- [x] No `any` types in production code

**Backward Compatibility:**
- [x] Agents still work as markdown
- [x] Existing session-log.xml format preserved
- [x] Existing slash commands still functional
- [x] No breaking changes to workflows

**Testing:**
- [ ] 80%+ code coverage
- [x] Unit tests for state management
- [x] Integration tests for tools
- [x] CLI tested with slash commands

## Risk Assessment

### Low Risk
- ✅ No external API dependencies
- ✅ No agent replacement (they stay as markdown)
- ✅ Backward compatible (TypeScript is additive)
- ✅ Testable locally without Claude Code running

### Mitigation Strategies
- TypeScript builds incrementally alongside bash
- CLI can be disabled if issues arise (just don't call it from slash commands)
- Rollback = revert bash scripts to not call TypeScript
- Session XML remains source of truth

## Success Metrics

### Developer Experience
- Type-safe operations (0 runtime type errors)
- IDE support (autocomplete, go-to-definition)
- Testable logic (80%+ coverage)
- Better error messages

### Operational
- Faster state parsing (TypeScript vs Python)
- More reliable XML operations
- Easier debugging (stack traces vs bash)
- Better tooling ecosystem

## Implementation Timeline

### Week 1: Foundation
- [x] TypeScript project setup
- [x] State interface definitions
- [x] XML parser implementation
- [x] Unit tests for state

### Week 2: Custom Tools
- [x] GitHub tool class
- [x] Git workflow tool class
- [x] Error learning tool class

### Week 3: CLI Integration
- [ ] CLI commands (state, validate, decompose)
- [ ] Slash command integration
- [ ] End-to-end validation
- [ ] CLI testing

### Week 4: Documentation & Polish
- [ ] API documentation
- [ ] Usage examples
- [ ] Migration guide
- [ ] Best practices

## Post-Implementation Benefits

### Immediate
- Type-safe state operations
- Better IDE support for orchestration logic
- Testable custom tools
- Structured error handling

### Long-term
- Foundation for advanced orchestration patterns
- Easier to add new tools and commands
- Better maintainability than bash
- Extensible architecture for future needs

## Appendix: CLI Usage Examples

**Check orchestration state:**
```bash
$ /state
{
  "issue": 15,
  "current_phase": "execute",
  "spec_status": "finalized",
  "tasks": [...]
}
```

**Validate implementation:**
```bash
$ /validate
Validating issue #15...
Spec: docs/specs/issue-15-enhance-migrate-orchestration.spec.md
Phase: execute

✓ Session state loaded
✓ Spec requirements extracted
→ Ready for validation agent

Run: Task(spec-sync-validator:Validate implementation)
```

**Prepare task decomposition:**
```bash
$ /decompose
Loading spec: docs/specs/iss-15-enhance-migrate-orchestration.spec.md
Issue: #15

✓ Context prepared
→ Ready for task decomposition

Run: Task(task-decomposer:Break down spec into tasks)
```

This specification provides a realistic, achievable path to enhanced orchestration using TypeScript CLI as a LOCAL coordination layer that works seamlessly with Claude Code Terminal's existing capabilities.
