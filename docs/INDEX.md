# Documentation Collection Index

## Overview
This collection contains documentation about AI agents, context engineering, and related technical resources gathered for utility and reference.

## Contents

### 1. Anthropic Engineering Blog Posts

#### Context Engineering & Agents
- **Effective Context Engineering for AI Agents** (`anthropic-blogs/effective-context-engineering.md`)
  - Strategies for curating and managing context for AI agents
  - URL: https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents

- **Building Agents with the Claude Agent SDK** (`anthropic-blogs/building-agents-claude-sdk.md`)
  - Tools to help developers build powerful agents on top of Claude Code
  - URL: https://www.anthropic.com/engineering/building-agents-with-the-claude-agent-sdk

#### Additional Available Posts (not yet scraped)
- **Writing Effective Tools for Agents — with Agents**
  - URL: https://www.anthropic.com/engineering/writing-tools-for-agents

- **Building Effective Agents**
  - URL: https://www.anthropic.com/engineering/building-effective-agents

- **How We Built Our Multi-Agent Research System**
  - URL: https://www.anthropic.com/engineering/multi-agent-research-system

- **Claude Code: Best Practices for Agentic Coding**
  - URL: https://www.anthropic.com/engineering/claude-code-best-practices

- **The 'Think' Tool: Enabling Claude to Stop and Think**
  - URL: https://www.anthropic.com/engineering/claude-think-tool

#### Technical Infrastructure
- **Desktop Extensions: One-Click MCP Server Installation**
  - URL: https://www.anthropic.com/engineering/desktop-extensions

- **Introducing Contextual Retrieval**
  - URL: https://www.anthropic.com/engineering/contextual-retrieval

#### Evaluation & Benchmarking
- **Raising the Bar on SWE-bench Verified**
  - URL: https://www.anthropic.com/engineering/swe-bench-sonnet

#### Incident Reports
- **A Postmortem of Three Recent Issues**
  - URL: https://www.anthropic.com/engineering/a-postmortem-of-three-recent-issues

### 2. External Resources

#### Manus Engineering
- **Context Engineering for AI Agents: Lessons from Building Manus** (`external/manus-context-engineering.md`)
  - Real-world lessons and patterns from production AI agent development
  - URL: https://manus.im/blog/Context-Engineering-for-AI-Agents-Lessons-from-Building-Manus

### 3. Repositories

#### 12-Factor Agents
- **Repository**: https://github.com/humanlayer/12-factor-agents
- **Local Path**: `12-factor-agents/` (full repository clone)
- **Documentation**: `twelve-factor-agents/README.md` (extracted summary)
- **Status**: ✅ Successfully cloned and indexed
- **Purpose**: Methodology for building production-ready LLM applications
- **Key Content**: 12 principles for reliable LLM-powered software, implementation examples, workshops

## Key Topics Covered

### Context Engineering Principles
1. **KV-Cache Optimization** (Manus)
   - Cache hit rate optimization
   - Stable prompt prefixes
   - Append-only context design

2. **Tool Management** (Manus)
   - Tool masking vs removal
   - Token logit masking
   - Stable tool definitions

3. **Extended Context via File System** (Manus)
   - File system as persistent memory
   - Compression strategies
   - Dynamic read/write capabilities

4. **Attention Manipulation** (Manus)
   - Recitation mechanisms
   - Todo-based focus maintenance
   - Preventing attention drift

### Agent Development Patterns
1. **Core Agent Loop** (Anthropic SDK)
   - Context gathering
   - Action taking
   - Work verification
   - Iteration

2. **Agent Capabilities** (Anthropic SDK)
   - Agentic search
   - Semantic search
   - Subagents for parallel processing
   - Context compaction

3. **Verification Strategies** (Anthropic SDK)
   - Rule definition
   - Visual feedback
   - LLM-as-judge patterns

### 12-Factor Agents Methodology
1. **Production Principles** (12-Factor Agents)
   - Natural language to tool calls
   - Prompt ownership and control
   - Context window management
   - Structured tool outputs

2. **State Management** (12-Factor Agents)
   - Unified execution and business state
   - Launch/pause/resume APIs
   - Stateless reducer patterns

3. **Integration Patterns** (12-Factor Agents)
   - Human-in-the-loop tool calls
   - Control flow ownership
   - Multi-trigger capabilities
   - Error compaction strategies

4. **Architecture Principles** (12-Factor Agents)
   - Small, focused agents
   - Modular, composable design
   - Incremental adoption approach

## Usage Notes
- This collection focuses on practical, production-ready patterns
- Content extracted for utility in building and improving AI agent systems
- Regular updates planned as new resources become available