# Claude Agent SDK: Custom Tools

## Custom Tools Overview

Custom tools allow developers to extend Claude Code's capabilities by creating specialized functions that can:
- **Interact with external services**
- **Perform specialized operations**
- **Provide type-safe integrations**

## Key Components

### 1. Tool Creation
- Use `createSdkMcpServer` and `tool` helper functions
- Define type-safe tools with Zod schema validation
- Specify tool name, description, input parameters, and implementation

### 2. Tool Name Format
- Follow pattern: `mcp__{server_name}__{tool_name}`
- Example: `mcp__my-custom-tools__get_weather`

### 3. Integration Patterns
- Pass custom server via `mcpServers` option
- Require streaming input mode
- Control tool usage with `allowedTools` configuration

## Example Tool: Weather Service

```typescript
const customServer = createSdkMcpServer({
  name: "my-custom-tools",
  version: "1.0.0",
  tools: [
    tool(
      "get_weather",
      "Get current weather for a location",
      {
        location: z.string().describe("City name or coordinates"),
        units: z.enum(["celsius", "fahrenheit"]).default("celsius")
      },
      async (args) => {
        const response = await fetch(`https://api.weather.com/v1/current?q=${args.location}&units=${args.units}`);
        const data = await response.json();

        return {
          content: [{
            type: "text",
            text: `Temperature: ${data.temp}°\nConditions: ${data.conditions}`
          }]
        };
      }
    )
  ]
});
```

## Best Practices

- **Use type-safe schema definitions**
- **Handle errors gracefully**
- **Implement comprehensive input validation**
- **Provide clear tool descriptions**

## Recommended Tool Types

- **Database query tools**
- **API gateway tools**
- **Calculation utilities**
- **External service integrations**

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/custom-tools
- Retrieved: 2025-09-30