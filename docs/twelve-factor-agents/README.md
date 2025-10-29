# 12-Factor Agents: Principles for Building Reliable LLM-Powered Software

**Source**: https://github.com/humanlayer/12-factor-agents
**Author**: Dex
**License**: Apache 2.0 (code), CC BY-SA 4.0 (content)

## Overview

The 12-Factor Agents are design principles for building reliable LLM-powered software, inspired by the 12-Factor App methodology. The core question driving this work:

> "What are the principles we can use to build LLM-powered software that is actually good enough to put in the hands of production customers?"

## Key Philosophy

- Most current "AI Agents" are mostly deterministic code with LLM steps
- Effective agents are more about software engineering than pure language models
- Modular concepts can be incorporated into existing products
- Incremental adoption is encouraged - no need for complete framework rewrites

## The 12 Factors

### 1. Natural Language to Tool Calls
Convert natural language instructions into structured tool calls
- Focus on translating user intent into executable actions
- Bridge the gap between human communication and machine execution

### 2. Own Your Prompts
Take full control of prompt engineering and design
- Don't rely on black-box prompt management
- Understand and control how your AI interprets instructions

### 3. Own Your Context Window
Carefully manage and optimize the context/prompt window
- Strategic information placement within token limits
- Efficient context utilization for better performance

### 4. Tools are Structured Outputs
Treat tools as predictable, structured data interfaces
- Standardize tool interfaces for consistency
- Ensure reliable, parseable outputs from AI operations

### 5. Unify Execution State and Business State
Integrate AI execution seamlessly with core business logic
- Align AI operations with business workflows
- Maintain consistency between AI decisions and business requirements

### 6. Launch/Pause/Resume with Simple APIs
Create flexible, interruptible agent workflows
- Enable workflow control and management
- Support long-running processes with checkpointing

### 7. Contact Humans with Tool Calls
Enable direct human interaction through tool-based communication
- Human-in-the-loop capabilities
- Escalation mechanisms for complex decisions

### 8. Own Your Control Flow
Maintain explicit control over agent decision-making processes
- Predictable execution paths
- Clear understanding of agent behavior

### 9. Compact Errors into Context Window
Efficiently handle and communicate errors within the AI context
- Error recovery strategies
- Learning from failures within context constraints

### 10. Small, Focused Agents
Design narrow, specialized agents for specific tasks
- Single responsibility principle for AI agents
- Composable, modular agent architecture

### 11. Trigger from Anywhere
Allow agents to be initiated through multiple entry points
- Flexible integration capabilities
- Multi-channel agent activation

### 12. Make Your Agent a Stateless Reducer
Design agents as predictable, reproducible state transformations
- Functional programming principles applied to AI
- Deterministic behavior for reliable operations

## Implementation Approach

The author emphasizes a pragmatic approach:

> "The fastest way I've seen for builders to get good AI software in the hands of customers is to take small, modular concepts from agent building, and incorporate them into their existing product."

## Repository Structure

- **content/**: Detailed documentation for each factor
- **packages/**: Implementation examples and code
- **workshops/**: Educational materials and tutorials
- **img/**: Visual aids and diagrams

## Key Takeaways

1. **Production Focus**: These principles prioritize reliability and production readiness over experimental capabilities
2. **Modular Adoption**: Factors can be implemented incrementally without complete system overhauls
3. **Engineering Discipline**: Emphasizes software engineering best practices in AI development
4. **Human Integration**: Recognizes the importance of human oversight and interaction
5. **State Management**: Clear patterns for managing AI execution state and business logic
6. **Error Handling**: Systematic approaches to error management and recovery
7. **Composability**: Building systems from focused, interoperable components

This methodology provides a structured approach to building production-ready AI agents that can be trusted with real business processes and customer interactions.