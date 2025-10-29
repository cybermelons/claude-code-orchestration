# Phase 1: Hybrid Approach Implementation Guide

> **⚠️ DEPRECATED**: This approach was abandoned after discovering that **Claude Agent SDK cannot be used with Claude Code** when using Claude Max, which authenticates via OAuth without API keys. See [issue-15-enhance-migrate-orchestration.spec.md](./issue-15-enhance-migrate-orchestration.spec.md) for the actual implementation (TypeScript CLI instead of SDK).

## Overview

**Timeline:** Weeks 1-2
**Goal:** Introduce Claude Agent SDK while maintaining shell orchestration as fallback
**Risk Level:** Low (backward compatibility preserved)

**Status:** ABANDONED - SDK requires API key authentication, incompatible with Claude Max OAuth

## Phase 1 Strategy

Implement SDK agents alongside existing shell-based orchestration, allowing gradual transition with zero regression risk.

## Implementation Tasks

### Task 1: SDK Environment Setup

**Objective:** Establish SDK infrastructure within existing orchestration system

**Steps:**
1. **Install Claude Agent SDK dependencies**
   ```bash
   # Add to project dependencies
   npm install @anthropic-ai/claude-sdk
   # or
   pip install claude-sdk
   ```

2. **Create SDK orchestration directory structure**
   ```
   orchestration-sdk/
   ├── agents/           # SDK agent definitions
   ├── tools/            # Custom tool implementations
   ├── sessions/         # Session management utilities
   └── config/           # SDK configuration files
   ```

3. **Configure SDK settings**
   ```typescript
   // orchestration-sdk/config/sdk-config.ts
   export const sdkConfig = {
     settingSources: ['project'],
     permissions: {
       allow: [
         'Read', 'Edit', 'Bash(git:*)', 'Bash(gh:*)',
         'Grep', 'Glob', 'TodoWrite'
       ]
     },
     agents: './agents/',
     tools: './tools/'
   };
   ```

### Task 2: Critical Agent Migration

**Objective:** Convert three core agents to SDK while maintaining shell fallback

#### 2.1 Spec-Sync-Validator Migration

**Current Implementation:**
```markdown
# agents/spec-sync-validator.md
Validates implementation against specification requirements.
```

**SDK Implementation:**
```typescript
// orchestration-sdk/agents/spec-sync-validator.ts
export const specSyncValidator = {
  name: 'spec-sync-validator',
  description: 'Validates implementation against specification requirements with formal schema',
  prompt: `You are a specification validation specialist. Your role is to:

1. Parse specification files for requirements
2. Analyze implementation files for compliance
3. Generate structured validation reports
4. Identify divergences with precise line references
5. Suggest resolution strategies for non-compliance

Output must be valid JSON matching the validation schema.`,
  tools: ['Read', 'Grep', 'Glob'],
  model: 'sonnet',
  permissions: {
    allowedTools: ['Read', 'Grep', 'Glob'],
    allowedFiles: ['docs/specs/*', 'src/**/*', '.context/*']
  },
  outputSchema: {
    type: 'object',
    properties: {
      validationStatus: { enum: ['PASS', 'PARTIAL', 'FAIL'] },
      totalRequirements: { type: 'number' },
      requirementsMet: { type: 'number' },
      requirementsMissing: { type: 'number' },
      requirementsDiverged: { type: 'number' },
      coveragePercentage: { type: 'number' },
      findings: {
        type: 'array',
        items: {
          type: 'object',
          properties: {
            type: { enum: ['missing', 'diverged', 'met'] },
            requirement: { type: 'string' },
            location: { type: 'string' },
            details: { type: 'string' }
          }
        }
      }
    }
  }
};
```

#### 2.2 Task-Decomposer Migration

**SDK Implementation:**
```typescript
// orchestration-sdk/agents/task-decomposer.ts
export const taskDecomposer = {
  name: 'task-decomposer',
  description: 'Breaks down specifications into atomic, dependency-ordered tasks',
  prompt: `You are a task decomposition specialist. Your role is to:

1. Analyze specification requirements thoroughly
2. Break down features into 3-10 atomic tasks
3. Identify task dependencies and ordering
4. Estimate complexity and duration
5. Generate structured task definitions

Each task must be independently executable and testable.`,
  tools: ['Read', 'Grep'],
  model: 'sonnet',
  permissions: {
    allowedTools: ['Read', 'Grep'],
    allowedFiles: ['docs/specs/*', '.context/*']
  },
  outputSchema: {
    type: 'object',
    properties: {
      tasks: {
        type: 'array',
        items: {
          type: 'object',
          properties: {
            id: { type: 'string' },
            description: { type: 'string' },
            dependencies: { type: 'array', items: { type: 'string' } },
            estimatedDuration: { type: 'string' },
            complexity: { enum: ['low', 'medium', 'high'] },
            files: { type: 'array', items: { type: 'string' } },
            acceptanceCriteria: { type: 'array', items: { type: 'string' } }
          }
        }
      },
      totalTasks: { type: 'number' },
      estimatedDuration: { type: 'string' },
      criticalPath: { type: 'array', items: { type: 'string' } }
    }
  }
};
```

#### 2.3 Terminal-Worker-Implementer Migration

**SDK Implementation:**
```typescript
// orchestration-sdk/agents/terminal-worker-implementer.ts
export const terminalWorkerImplementer = {
  name: 'terminal-worker-implementer',
  description: 'Executes concrete code changes with file isolation and session coordination',
  prompt: `You are a focused implementation agent. Your role is to:

1. Execute specific development tasks with precision
2. Maintain file locks during editing operations
3. Follow coding standards and best practices
4. Create atomic commits after each logical unit
5. Report progress and completion status

Work methodically and ensure all changes are properly tested.`,
  tools: ['Read', 'Edit', 'MultiEdit', 'Bash', 'Grep', 'Glob'],
  model: 'sonnet',
  maxConcurrency: 3,
  contextIsolation: true,
  permissions: {
    allowedTools: ['Read', 'Edit', 'MultiEdit', 'Bash', 'Grep', 'Glob'],
    allowedCommands: ['git add', 'git commit', 'npm test', 'npm run lint'],
    fileLocking: true
  },
  sessionConfig: {
    preserveContext: true,
    autoCommit: true,
    conflictResolution: 'manual'
  }
};
```

### Task 3: Custom Tools Implementation

**Objective:** Create type-safe tools for GitHub and git integration

#### 3.1 GitHub Integration Tool

```typescript
// orchestration-sdk/tools/github-integration.ts
import { tool } from '@anthropic-ai/claude-sdk';
import { z } from 'zod';

export const githubOrchestrationTool = tool(
  "update_issue_orchestration_status",
  "Update GitHub issue with current orchestration phase and progress",
  {
    issueNumber: z.number().describe("GitHub issue number"),
    phase: z.enum(['discussion', 'implementation', 'validation', 'compaction']).describe("Current orchestration phase"),
    progress: z.object({
      completed: z.number().describe("Number of completed tasks"),
      total: z.number().describe("Total number of tasks"),
      currentTask: z.string().describe("Description of current task"),
      agent: z.string().optional().describe("Agent handling current task")
    }).describe("Progress information"),
    sessionId: z.string().optional().describe("SDK session ID for tracking")
  },
  async (args) => {
    const progressPercent = Math.round((args.progress.completed / args.progress.total) * 100);

    const statusComment = `## 🤖 Orchestration Status Update

**Phase:** ${args.phase}
**Progress:** ${args.progress.completed}/${args.progress.total} (${progressPercent}%)
**Current Task:** ${args.progress.currentTask}
${args.progress.agent ? `**Assigned Agent:** ${args.progress.agent}` : ''}
${args.sessionId ? `**Session ID:** \`${args.sessionId}\`` : ''}

*Updated automatically by Claude Agent SDK orchestration at ${new Date().toISOString()}*`;

    try {
      const response = await fetch(`https://api.github.com/repos/cybermelons/claude-code-repo/issues/${args.issueNumber}/comments`, {
        method: 'POST',
        headers: {
          'Authorization': `token ${process.env.GITHUB_TOKEN}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ body: statusComment })
      });

      if (!response.ok) {
        throw new Error(`GitHub API error: ${response.statusText}`);
      }

      return {
        content: [{
          type: "text",
          text: `✅ Issue #${args.issueNumber} updated with orchestration status (${progressPercent}% complete)`
        }]
      };
    } catch (error) {
      return {
        content: [{
          type: "text",
          text: `❌ Failed to update issue #${args.issueNumber}: ${error.message}`
        }]
      };
    }
  }
);
```

#### 3.2 Git Workflow Tool

```typescript
// orchestration-sdk/tools/git-workflow.ts
export const gitWorkflowTool = tool(
  "create_issue_worktree",
  "Create isolated worktree for issue orchestration with proper branch setup",
  {
    issueNumber: z.number().describe("GitHub issue number"),
    baseBranch: z.string().default("main").describe("Base branch for worktree"),
    slug: z.string().optional().describe("Optional slug for branch naming")
  },
  async (args) => {
    const branchName = `issue-${args.issueNumber}${args.slug ? `-${args.slug}` : ''}`;
    const worktreePath = `worktrees/${branchName}`;

    try {
      // Create worktree with new branch
      const createResult = await executeCommand(`git worktree add -b ${branchName} ${worktreePath} ${args.baseBranch}`);

      // Initialize SDK session context
      const contextDir = `${worktreePath}/.context`;
      await executeCommand(`mkdir -p ${contextDir}`);

      // Create session log with SDK integration
      const sessionLog = `<?xml version="1.0" encoding="UTF-8"?>
<session issue="${args.issueNumber}" start="${new Date().toISOString()}" sdk-enabled="true">
  <phase name="discussion" status="pending"/>
  <spec status="pending" path="docs/specs/iss-${args.issueNumber}-*.spec.md"/>
  <sdk-config>
    <agents-path>orchestration-sdk/agents/</agents-path>
    <tools-path>orchestration-sdk/tools/</tools-path>
    <session-forking>enabled</session-forking>
  </sdk-config>
</session>`;

      await writeFile(`${contextDir}/session-log.xml`, sessionLog);

      return {
        content: [{
          type: "text",
          text: `✅ Created issue worktree at ${worktreePath} with SDK integration enabled\n\nBranch: ${branchName}\nContext: ${contextDir}\nSDK Config: Ready for agent orchestration`
        }]
      };
    } catch (error) {
      return {
        content: [{
          type: "text",
          text: `❌ Failed to create worktree for issue #${args.issueNumber}: ${error.message}`
        }]
      };
    }
  }
);
```

### Task 4: Error Pattern Learning System

**Objective:** Implement SDK-based error pattern extraction and learning

```typescript
// orchestration-sdk/tools/error-pattern-learning.ts
export const errorPatternLearningTool = tool(
  "extract_error_pattern",
  "Extract and store error patterns for organizational learning",
  {
    context: z.string().describe("Context where the error occurred"),
    failure: z.string().describe("Description of the failure"),
    solution: z.string().describe("How the error was resolved"),
    keywords: z.array(z.string()).describe("Keywords for future pattern matching"),
    severity: z.enum(['low', 'medium', 'high', 'critical']).default('medium'),
    issueNumber: z.number().optional().describe("Related issue number")
  },
  async (args) => {
    const pattern = {
      id: `pattern-${Date.now()}`,
      timestamp: new Date().toISOString(),
      context: args.context,
      failure: args.failure,
      solution: args.solution,
      keywords: args.keywords,
      severity: args.severity,
      issueNumber: args.issueNumber,
      occurrences: 1
    };

    try {
      // Load existing patterns
      const patternsPath = '.orchestration/error-patterns.xml';
      const existingPatterns = await loadErrorPatterns(patternsPath);

      // Check for similar patterns
      const similarPattern = findSimilarPattern(existingPatterns, pattern);

      if (similarPattern) {
        // Update occurrence count
        similarPattern.occurrences++;
        similarPattern.lastSeen = pattern.timestamp;
      } else {
        // Add new pattern
        existingPatterns.push(pattern);
      }

      // Save updated patterns
      await saveErrorPatterns(patternsPath, existingPatterns);

      return {
        content: [{
          type: "text",
          text: `✅ Error pattern extracted and stored\n\nPattern ID: ${pattern.id}\nKeywords: ${args.keywords.join(', ')}\n${similarPattern ? 'Updated existing pattern occurrence count' : 'Created new pattern'}`
        }]
      };
    } catch (error) {
      return {
        content: [{
          type: "text",
          text: `❌ Failed to extract error pattern: ${error.message}`
        }]
      };
    }
  }
);
```

### Task 5: Backward Compatibility Integration

**Objective:** Ensure SDK agents work alongside existing shell orchestration

#### 5.1 Hybrid Orchestration Controller

```typescript
// orchestration-sdk/hybrid-controller.ts
export class HybridOrchestrationController {
  private sdkEnabled: boolean = true;
  private fallbackToShell: boolean = true;

  async executeAgent(agentType: string, task: any) {
    if (this.sdkEnabled) {
      try {
        // Try SDK agent first
        const result = await this.executeSDKAgent(agentType, task);
        if (result.success) {
          return result;
        }
      } catch (error) {
        console.warn(`SDK agent failed, falling back to shell: ${error.message}`);
      }
    }

    if (this.fallbackToShell) {
      // Fallback to existing Task tool
      return await this.executeShellAgent(agentType, task);
    }

    throw new Error('Both SDK and shell orchestration failed');
  }

  private async executeSDKAgent(agentType: string, task: any) {
    const agentConfig = await this.loadSDKAgent(agentType);

    return await query({
      prompt: this.formatTaskForAgent(task, agentConfig),
      options: {
        agents: { [agentType]: agentConfig },
        allowedTools: agentConfig.permissions.allowedTools,
        maxTurns: 5
      }
    });
  }

  private async executeShellAgent(agentType: string, task: any) {
    // Existing Task tool execution
    return await executeTaskTool(agentType, task);
  }
}
```

#### 5.2 Migration Toggle System

```bash
# .claude/scripts/sdk-migration-control.sh
#!/bin/bash

# Migration control flags
SDK_ENABLED=${SDK_ENABLED:-true}
SHELL_FALLBACK=${SHELL_FALLBACK:-true}
MIGRATION_PHASE=${MIGRATION_PHASE:-1}

case $MIGRATION_PHASE in
  1)
    echo "Phase 1: Hybrid mode - SDK with shell fallback"
    export SDK_AGENTS="spec-sync-validator,task-decomposer,terminal-worker-implementer"
    ;;
  2)
    echo "Phase 2: Core migration - SDK primary with limited fallback"
    export SDK_AGENTS="*"
    export SHELL_FALLBACK="false"
    ;;
  3)
    echo "Phase 3: Full SDK - Production deployment"
    export SDK_AGENTS="*"
    export SHELL_FALLBACK="false"
    export ADVANCED_FEATURES="true"
    ;;
esac
```

## Validation and Testing

### Phase 1 Success Criteria

1. **SDK Agent Functionality**
   - [ ] spec-sync-validator produces valid JSON output
   - [ ] task-decomposer generates structured task lists
   - [ ] terminal-worker-implementer executes tasks with proper isolation

2. **Custom Tools Integration**
   - [ ] GitHub tool updates issues with orchestration status
   - [ ] Git workflow tool creates proper worktrees with SDK context
   - [ ] Error pattern learning tool captures and stores patterns

3. **Backward Compatibility**
   - [ ] Existing shell orchestration continues to work
   - [ ] Fallback system activates when SDK agents fail
   - [ ] No regressions in current functionality

4. **Error Handling**
   - [ ] SDK agent failures gracefully fall back to shell
   - [ ] Error patterns are captured from both SDK and shell executions
   - [ ] Logging provides clear indication of execution path (SDK vs shell)

### Testing Protocol

```bash
# Test SDK agent execution
npm run test:sdk-agents

# Test fallback system
npm run test:fallback-system

# Test custom tools
npm run test:custom-tools

# Integration test with real issue
npm run test:integration -- --issue 15 --phase 1
```

## Phase 1 Completion Checklist

- [ ] SDK environment and dependencies installed
- [ ] Three critical agents migrated to SDK format
- [ ] Custom GitHub and git tools implemented
- [ ] Error pattern learning system operational
- [ ] Hybrid orchestration controller deployed
- [ ] Backward compatibility validated
- [ ] All tests passing
- [ ] Documentation updated with SDK patterns
- [ ] Migration toggle system configured
- [ ] Phase 1 success metrics achieved

## Next Steps to Phase 2

Once Phase 1 is complete and validated:

1. **Expand SDK agent coverage** to additional orchestration components
2. **Begin session management migration** from XML to SDK sessions
3. **Implement SDK todo tracking** integration
4. **Prepare for deterministic phase transition** implementation

Phase 1 establishes the foundation for SDK integration while maintaining full backward compatibility, providing a safe platform for the more transformative changes in Phases 2 and 3.