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

## Undocumented Config: GitHub Copilot `endpoint` and `providerOptions`

The official docs (providers.md lines 1069-1101) cover only the OAuth auth flow for GitHub Copilot. The source provider at `packages/llm/src/providers/github-copilot.ts` defines two additional config options:

**`endpoint`** — Override the API selection between Chat Completions and Responses:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "github-copilot": {
      "options": {
        "baseURL": "https://api.githubcopilot.com",
        "endpoint": "responses"
      }
    }
  }
}
```

Values: `"chat"` | `"responses"`. When omitted, OpenCode auto-selects based on model ID: GPT-5+ models use the Responses API, GPT-5-mini and older GPT models use Chat Completions (`shouldUseResponsesApi` at line 19-25). Setting `endpoint` overrides this auto-detection entirely.

**`providerOptions`** — OpenAI-specific provider options (reasoning, service tier, response includes). Uses the `OpenAIProviderOptionsInput` type with the same sub-options documented in the OpenAI `providerOptions` section above (reasoningEffort, serviceTier, store, include, textVerbosity, etc.).

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "github-copilot": {
      "options": {
        "providerOptions": {
          "openai": {
            "reasoningEffort": "high"
          }
        }
      }
    }
  }
}
```

(source: packages/llm/src/providers/github-copilot.ts:15, packages/llm/src/providers/github-copilot.ts:16, packages/llm/src/providers/github-copilot.ts:19-25, packages/llm/src/providers/github-copilot.ts:27)

(searched: providers.md, config.md - "github-copilot endpoint", "github-copilot providerOptions" not found in any)

---

## Undocumented Config: OpenRouter `providerOptions`

The official docs (providers.md lines 1752-1787) show model-level `provider` ordering options (order, allow_fallbacks) but do not document the provider-level `providerOptions` with OpenRouter-specific fields defined in `OpenRouterOptions`:

**`providerOptions.openrouter`** — OpenRouter-specific request options:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "openrouter": {
      "options": {
        "providerOptions": {
          "openrouter": {
            "usage": true,
            "reasoning": { "best_of": 3 },
            "promptCacheKey": "my-cache-key"
          }
        }
      }
    }
  }
}
```

| Option | Type | Description |
|--------|------|-------------|
| `usage` | `boolean` \| `object` | When `true`, sets `usage: { include: true }`. When an object, passed directly as the `usage` field in the request body |
| `reasoning` | `object` | Controls OpenRouter reasoning features. Passed as-is in the request body |
| `promptCacheKey` | `string` | Sets the `prompt_cache_key` request parameter for prompt caching |

These are injected directly into the OpenRouter request body at the protocol level (see `bodyOptions` function at lines 56-67), alongside the standard OpenAI Chat body fields.

(source: packages/llm/src/providers/openrouter.ts:16-21, packages/llm/src/providers/openrouter.ts:23-25, packages/llm/src/providers/openrouter.ts:29-31, packages/llm/src/providers/openrouter.ts:56-67)

(searched: providers.md, config.md - "openrouter usage", "openrouter reasoning", "promptCacheKey", "prompt_cache_key" not found in any)

---

## Undocumented Config: Amazon Bedrock `apiKey`, `headers`, `credentials`

The official docs (providers.md lines 245-248) list three config options for Amazon Bedrock: `region`, `profile`, and `endpoint`. The source provider's `Config` type defines several undocumented options:

**Available source-level options:**

| Option | Type | Description |
|--------|------|-------------|
| `region` | `string` | AWS region (documented, defaults to `us-east-1`) |
| `baseURL` | `string` | Full endpoint URL (documented as `endpoint` alias) |
| `apiKey` | `string` | Bearer API key — switches auth to `Auth.bearer()` instead of SigV4 signing |
| `headers` | `Record<string, string>` | Custom request headers |
| `credentials` | `BedrockCredentials` | Direct SigV4 credentials with `accessKeyId`, `secretAccessKey`, `region`, and optional `sessionToken` |

**Auth behavior (line 29):** When `apiKey` is set, the provider uses bearer token auth (`Auth.bearer`). When `credentials` is set (with `accessKeyId`/`secretAccessKey`), SigV4 signing is used with `AwsV4Signer`. When neither is set, auth falls back through the chain (bearer token, then AWS credential chain via env vars).

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "amazon-bedrock": {
      "options": {
        "region": "us-west-2",
        "apiKey": "{env:AWS_BEARER_TOKEN_BEDROCK}"
      }
    }
  }
}
```

Or with direct AWS credentials:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "amazon-bedrock": {
      "options": {
        "credentials": {
          "accessKeyId": "{env:AWS_ACCESS_KEY_ID}",
          "secretAccessKey": "{env:AWS_SECRET_ACCESS_KEY}",
          "region": "us-east-1"
        }
      }
    }
  }
}
```

**Correction: `profile` option.** The docs list `profile` as a config option, but the source-level `Config` type does not include it. The AWS SDK profile is resolved through the environment variable `AWS_PROFILE` or the default credential chain, not through the provider options.

(source: packages/llm/src/providers/amazon-bedrock.ts:9-17, packages/llm/src/providers/amazon-bedrock.ts:29, packages/llm/src/protocols/utils/bedrock-auth.ts:13-18)

(searched: providers.md, config.md - "amazon-bedrock apiKey", "amazon-bedrock headers", "amazon-bedrock credentials", "SigV4" not found in any)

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

## Correction: Provider Architecture and xAI Dual-Nature

The official docs at `providers.md` line 4 state OpenCode supports "**75+ LLM providers**" through the AI SDK and Models.dev. This is accurate for the number of providers available through the credential system, but the source code has three distinct provider tiers that are not distinguished in the docs:

1. **First-class providers** (10 source modules in `packages/llm/src/providers/`): `anthropic`, `openai`, `google`, `azure`, `amazon-bedrock`, `xai`, `openrouter`, `github-copilot`, `cloudflare-ai-gateway`/`cloudflare-workers-ai`, `openai-compatible`. These have dedicated route configuration, custom auth handling, and provider-specific options.

2. **Profile-based providers** (defined in `openai-compatible-profile.ts`): Baseten, Cerebras, Deep Infra, DeepSeek, Fireworks AI, Groq, Together AI. These are lightweight `openai-compatible` profiles with just a provider ID and base URL.

3. **NPM-based custom providers** (documented in the "Custom provider" section): Any OpenAI-compatible provider added via the `/connect` "Other" flow with `@ai-sdk/openai-compatible` npm package.

**xAI dual-nature:** xAI appears in both tiers — it has its own dedicated module (`packages/llm/src/providers/xai.ts`) with dual-route support (Responses + Chat Completions, line 15), its own auth handling (`XAI_API_KEY` env var), AND is listed in `openai-compatible-profile.ts` with a default base URL. When configured through the dedicated module (via `opencode.json`), xAI supports route auto-selection. When accessed through the profile, it uses the generic `OpenAICompatibleChat` protocol.

The docs treat all providers as equivalent, but the first-class providers offer configuration options (like `queryParams`, `providerOptions`, `resourceName`, `region`, `headers`, `endpoint`) that profile-based and custom providers do not support at the source level.

(source: packages/llm/src/providers/xai.ts:10-13, packages/llm/src/providers/xai.ts:15, packages/llm/src/providers/openai-compatible-profile.ts:7-15)
