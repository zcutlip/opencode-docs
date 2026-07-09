# Providers Errata

This document covers providers and config options present in the OpenCode source that are not described in the official docs, plus corrections to existing provider documentation. The discovery JSON identifies 10 source-level providers, but the official docs cover many more via the `/connect` credential system and npm-based custom providers — several source-level providers have undocumented config surfaces.

---

## Undocumented Provider: `google` (Google AI / Gemini API)

The source exports a `google` provider at `packages/llm/src/providers/google.ts` that uses the **Google Generative AI (Gemini) API**. This is different from the "Google Vertex AI" provider documented in the official docs.

**Provider ID:** `google`
**Auth env var:** `GOOGLE_GENERATIVE_AI_API_KEY`
**Protocol:** Gemini (`packages/llm/src/protocols/gemini`)
**Config:** Supports `baseURL`, `apiKey`, and standard route defaults

Configure it in `opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "google": {
      "options": {
        "baseURL": "https://generativelanguage.googleapis.com/v1beta"
      }
    }
  }
}
```

**Key difference from Vertex AI:**
- Google (Gemini) uses a simple API key (`GOOGLE_GENERATIVE_AI_API_KEY`) sent as `x-goog-api-key` header
- Google Vertex AI uses GCP service accounts, OAuth, `GOOGLE_CLOUD_PROJECT` and `VERTEX_LOCATION` environment variables
- These are entirely separate auth flows and provider packages

(source: packages/llm/src/providers/google.ts:7, packages/llm/src/providers/google.ts:11, packages/llm/src/providers/google.ts:16)

(searched: providers.md, config.md - "Google AI", "Gemini", "GOOGLE_GENERATIVE_AI_API_KEY" not found in any)

---

## Undocumented Provider Config: `azure` Options

The source-level `azure` provider at `packages/llm/src/providers/azure.ts` has an extensive configuration surface that is not described in the official docs. The docs cover Azure OpenAI and Azure Cognitive Services through the `/connect` command, but the provider's direct config options are undocumented.

**Provider ID:** `azure`
**Auth env var:** `AZURE_OPENAI_API_KEY`
**Protocol:** OpenAI Responses + OpenAI Chat (dual route)

**Available config options:**

| Option | Type | Description |
|--------|------|-------------|
| `resourceName` | `string` | Azure OpenAI resource name (builds URL `https://{resourceName}.openai.azure.com/openai/v1`) |
| `baseURL` | `string` | Full custom URL (takes precedence over `resourceName`) |
| `apiVersion` | `string` | API version string, sent as `api-version` query parameter |
| `useCompletionUrls` | `boolean` | Use legacy `/chat/completions` endpoint instead of `/responses` |
| `queryParams` | `Record<string, string>` | Additional query parameters appended to every request |
| `apiKey` | `string` | API key sent as `api-key` header |
| `providerOptions` | `OpenAIProviderOptionsInput` | OpenAI-specific options (reasoning, service tier, etc.) |

**Behavior notes:**
- The provider defaults to the Responses API (`/v1/responses`). Set `useCompletionUrls: true` to use the Chat Completions API (`/v1/chat/completions`) instead.
- If both `resourceName` and `baseURL` are omitted, the provider will fail — at least one is required.
- Auth strips the standard `authorization` header and uses `api-key` header instead.

**Example config:**

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "azure": {
      "options": {
        "resourceName": "my-resource",
        "apiVersion": "2025-01-01-preview",
        "useCompletionUrls": false
      }
    }
  }
}
```

(source: packages/llm/src/providers/azure.ts:9, packages/llm/src/providers/azure.ts:14, packages/llm/src/providers/azure.ts:19, packages/llm/src/providers/azure.ts:20, packages/llm/src/providers/azure.ts:21, packages/llm/src/providers/azure.ts:22, packages/llm/src/providers/azure.ts:26, packages/llm/src/providers/azure.ts:69, packages/llm/src/providers/azure.ts:79)

(searched: providers.md, config.md - "resourceName", "AZURE_OPENAI_API_KEY", "api-version" not found in any)

---

## Undocumented Provider Config: OpenAI `queryParams` and `providerOptions`

The OpenAI provider source defines two config options that are not mentioned in the official docs for the `openai` provider section.

**`queryParams`** — Additional query parameters appended to every API request:

```json
{
  "provider": {
    "openai": {
      "options": {
        "queryParams": {
          "orgId": "org-abc123"
        }
      }
    }
  }
}
```

**`providerOptions`** — OpenAI-specific options including reasoning, service tier, and response includes. This is the `OpenAIProviderOptionsInput` type:

```json
{
  "provider": {
    "openai": {
      "options": {
        "providerOptions": {
          "openai": {
            "reasoningEffort": "high",
            "serviceTier": "default",
            "store": false,
            "include": ["reasoning.encrypted_content"]
          }
        }
      }
    }
  }
}
```

Available sub-options for `providerOptions.openai`:

| Option | Type | Description |
|--------|------|-------------|
| `store` | `boolean` | Whether to store the conversation in OpenAI history |
| `reasoningEffort` | `"none"` \| `"minimal"` \| `"low"` \| `"medium"` \| `"high"` \| `"xhigh"` \| `"max"` | Reasoning effort for reasoning models |
| `reasoningSummary` | `"auto"` | Automatically include reasoning summaries |
| `include` | `array` | Response includable fields (e.g., `reasoning.encrypted_content`) |
| `textVerbosity` | `"low"` \| `"medium"` \| `"high"` | Control text verbosity level |
| `serviceTier` | `"auto"` \| `"default"` | OpenAI service tier |
| `promptCacheKey` | `string` | Prompt caching key |

(source: packages/llm/src/providers/openai.ts:20, packages/llm/src/providers/openai.ts:21, packages/llm/src/providers/openai-options.ts:7-18)

(searched: providers.md, config.md - "queryParams", "providerOptions" not found in any)

---

## Undocumented OpenAI Feature: WebSocket Responses Route

The OpenAI provider registers a WebSocket route for the Responses API that is not documented anywhere:

```typescript
export const routes = [OpenAIResponses.route, OpenAIResponses.webSocketRoute, OpenAIChat.route]
```

(source: packages/llm/src/providers/openai.ts:12, packages/llm/src/providers/openai.ts:39)

The `responsesWebSocket` function is exported from the provider for use with WebSocket-based OpenAI Responses API connections. This is a programmatic API surface not exposed through standard config.

(searched: providers.md, config.md - "WebSocket", "responsesWebSocket" not found in any)

---

## Undocumented Built-in: `openai-compatible` Provider

The source at `packages/llm/src/providers/openai-compatible.ts` defines a built-in `openai-compatible` provider ID. This is the base provider that powers all OpenAI-compatible profiles (Baseten, Cerebras, DeepSeek, etc.) through the `openai-compatible-profile.ts` registry.

The official docs cover creating custom OpenAI-compatible providers using the `@ai-sdk/openai-compatible` **npm package**, but do not document the **built-in** `openai-compatible` provider which uses a `provider` config option to dynamically assign provider IDs:

```json
{
  "provider": {
    "openai-compatible": {
      "options": {
        "provider": "my-custom",
        "baseURL": "https://api.myprovider.com/v1"
      }
    }
  }
}
```

**Config options:**

| Option | Type | Description |
|--------|------|-------------|
| `provider` | `string` (optional) | Dynamic provider ID override (defaults to `"openai-compatible"`) |
| `baseURL` | `string` | API endpoint URL (required) |

**Profile registry** (`openai-compatible-profile.ts`) defines default base URLs for:

| Profile | Provider ID | Default Base URL |
|---------|-------------|-----------------|
| Baseten | `baseten` | `https://inference.baseten.co/v1` |
| Cerebras | `cerebras` | `https://api.cerebras.ai/v1` |
| Deep Infra | `deepinfra` | `https://api.deepinfra.com/v1/openai` |
| DeepSeek | `deepseek` | `https://api.deepseek.com/v1` |
| Fireworks AI | `fireworks` | `https://api.fireworks.ai/inference/v1` |
| Groq | `groq` | `https://api.groq.com/openai/v1` |
| OpenRouter | `openrouter` | `https://openrouter.ai/api/v1` |
| Together AI | `togetherai` | `https://api.together.xyz/v1` |
| xAI | `xai` | `https://api.x.ai/v1` |

**Behavior note:** When a profile-based provider like `baseten` or `groq` is used via the `/connect` command, OpenCode internally instantiates it through `openai-compatible.ts`'s `define()` function, not as its own dedicated provider module. Providers with dedicated modules (`anthropic`, `openai`, `google`, `xai`, `openrouter`, `azure`, `amazon-bedrock`, `github-copilot`, `cloudflare`) have their own custom route configurations — profile-based providers use the generic `OpenAICompatibleChat` protocol.

(source: packages/llm/src/providers/openai-compatible.ts:7, packages/llm/src/providers/openai-compatible.ts:23, packages/llm/src/providers/openai-compatible-profile.ts:7-15)

(searched: providers.md - "openai-compatible" found only as npm package usage, not as a built-in provider ID)

---

## Correction: Provider Architecture in Docs

The official docs at `providers.md` line 4 state OpenCode supports "**75+ LLM providers**" through the AI SDK and Models.dev. This is accurate for the number of providers available through the credential system, but the source code has two distinct provider tiers that are not distinguished in the docs:

1. **First-class providers** (10 source modules in `packages/llm/src/providers/`): `anthropic`, `openai`, `google`, `azure`, `amazon-bedrock`, `xai`, `openrouter`, `github-copilot`, `cloudflare-ai-gateway`/`cloudflare-workers-ai`, `openai-compatible`. These have dedicated route configuration, custom auth handling, and provider-specific options.

2. **Profile-based providers** (defined in `openai-compatible-profile.ts`): Baseten, Cerebras, Deep Infra, DeepSeek, Fireworks AI, Groq, Together AI. These are lightweight `openai-compatible` profiles with just a provider ID and base URL.

3. **NPM-based custom providers** (documented in the "Custom provider" section): Any OpenAI-compatible provider added via the `/connect` "Other" flow with `@ai-sdk/openai-compatible` npm package.

The docs treat all providers as equivalent, but the first-class providers offer configuration options (like `queryParams`, `providerOptions`, `resourceName`, `region`, `headers`) that profile-based and custom providers do not support at the source level.
