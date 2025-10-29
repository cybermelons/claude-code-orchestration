# Claude Agent SDK Python Documentation

## Key Characteristics
- Provides two primary interaction methods: `query()` and `ClaudeSDKClient`
- Supports async programming with Python
- Enables AI-powered code and task automation

## Interaction Methods Comparison

### 1. `query()`
- **Creates a new session** for each interaction
- **Best for**: "one-off questions" and "independent tasks"
- **Simpler, stateless approach**

### 2. `ClaudeSDKClient`
- **Maintains conversation context** across multiple exchanges
- **Supports**: "continuous conversations"
- **Provides more advanced features**:
  * Interrupting tasks
  * Custom tool creation
  * Hook-based behavior modification

## Key Features

- **Custom tool definition** with `@tool` decorator
- **Configurable agent options**
- **Streaming input/output support**
- **Extensive error handling**
- **Flexible permission controls**

## Example Tool Creation

```python
@tool("calculate", "Perform calculations", {"expression": str})
async def calculate(args):
    result = eval(args["expression"])
    return {"content": [{"type": "text", "text": f"Result: {result}"}]}
```

## Summary

The SDK emphasizes flexibility, allowing developers to create sophisticated AI-powered workflows with fine-grained control.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/python
- Retrieved: 2025-09-30