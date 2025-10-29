# Context Engineering for AI Agents: Lessons from Building Manus

**Source**: https://manus.im/blog/Context-Engineering-for-AI-Agents-Lessons-from-Building-Manus

## Overview
Real-world lessons and patterns from production AI agent development, emphasizing that "context engineering is still an emerging science" based on "repeated rewrites, dead ends, and real-world testing across millions of users."

## Key Principles of Context Engineering

### 1. Design Around KV-Cache
- **Optimize cache hit rates** to reduce latency and cost
- **Keep prompt prefixes stable**
- **Make context append-only**
- **Use deterministic serialization**
- **Mark cache breakpoints explicitly**

### 2. Mask Tools, Don't Remove Them
- **Avoid dynamically adding/removing tools** mid-iteration
- **Use token logit masking** to constrain action spaces
- **Maintain stable tool definitions** in context

### 3. Use File System as Extended Context
- **Treat file system as unlimited, persistent memory**
- **Design compression strategies** that are restorable
- **Allow agents to write/read files dynamically**
- **Preserve critical metadata** even when dropping large content

### 4. Manipulate Attention Through Recitation
- **Create mechanisms like todo.md** to keep objectives in recent context
- **Constantly rewrite task lists** to maintain focus
- **Prevent "lost-in-the-middle" attention drift**

### 5. Preserve Failure Contexts
- **Keep error traces and failed actions** in context
- **Allow models to learn from mistakes**
- **Help agents implicitly update internal beliefs**

### 6. Avoid Repetitive Few-Shot Patterns
- **Introduce controlled randomness** in context
- **Break uniform action-observation pairs**
- **Prevent model from mimicking overly rigid behaviors**

## Implementation Insights

### Cache Optimization
- Stable prompt prefixes maximize cache hits
- Append-only context design prevents cache invalidation
- Deterministic serialization ensures consistent cache keys

### Tool Management
- Dynamic tool removal breaks context stability
- Token logit masking provides controlled action spaces
- Stable tool definitions improve model performance

### Memory Management
- File system serves as unlimited context extension
- Compression must be bidirectional and restorable
- Metadata preservation is crucial for context reconstruction

### Attention Control
- Active recitation keeps objectives salient
- Task list rewriting prevents goal drift
- Context positioning affects model attention patterns

### Learning from Failures
- Error preservation enables implicit learning
- Failure contexts update model beliefs
- Mistake visibility improves future decisions

### Pattern Breaking
- Randomness prevents overfitting to examples
- Varied action-observation patterns improve flexibility
- Rigid behaviors lead to brittle agent performance

## Production Lessons
- Context engineering requires empirical testing
- Real-world usage reveals unexpected patterns
- Iterative refinement based on user interactions
- Scale testing is essential for validation

## Key Takeaways
1. Context engineering is an emerging discipline requiring experimentation
2. Cache optimization significantly impacts performance and cost
3. Stable tool interfaces are more important than dynamic tool sets
4. File systems provide scalable context extension mechanisms
5. Attention manipulation through recitation maintains goal focus
6. Failure preservation enables continuous learning
7. Pattern variation prevents rigid behavioral overfitting