# Claude Agent SDK: Cost Tracking

## Key Cost Tracking Principles

### 1. Token Usage Tracking
- **Monitors input and output tokens** for billing
- **Tracks usage at the message level**
- **Provides detailed cost breakdown** per conversation step

## Usage Reporting Structure

- **"A step is a single request/response pair** between your application and Claude"
- **Tracks multiple token types:**
  * Input tokens
  * Output tokens
  * Cache creation tokens
  * Cache read tokens

## Important Tracking Rules

1. **Same Message ID = Identical Usage**
2. **Charge Only Once Per Conversation Step**
3. **Final Result Message Contains Cumulative Usage**

## Best Practices

- **Use unique message IDs** to prevent double-charging
- **Monitor the result message** for authoritative usage data
- **Implement robust logging**
- **Handle partial usage** in case of conversation failures

## Recommended Tracking Approach

- **Create a cost tracking class**
- **Process messages with unique IDs**
- **Calculate costs using token-based pricing**
- **Aggregate usage data** for billing dashboards

## Usage Fields Reference

- `input_tokens`
- `output_tokens`
- `cache_creation_input_tokens`
- `cache_read_input_tokens`
- `service_tier`
- `total_cost_usd`

The documentation provides a comprehensive TypeScript example demonstrating a complete implementation of a cost tracking system for the Claude Agent SDK.

## Source
- URL: https://docs.claude.com/en/api/agent-sdk/cost-tracking
- Retrieved: 2025-09-30