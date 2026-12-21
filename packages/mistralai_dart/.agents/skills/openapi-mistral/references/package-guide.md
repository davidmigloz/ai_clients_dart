# mistralai_dart OpenAPI Package Guide

## Core Paths

- Package root: `packages/mistralai_dart`
- Skill config: `packages/mistralai_dart/.agents/skills/openapi-mistral/config`
- Canonical specs: `packages/mistralai_dart/specs/`

## API variants and transports

Keep the full upstream method and path, including `#stream`, `#id` and
`#idOrName`, as the inventory key. Send the physical path without the
fragment. Record each variant's method, physical path, API version, stream
flag, request and response media types and variants, auth, public Dart
entry point and offline fixture. Include SDK-only and guide-only transports.

| Surface | Compare independently |
| --- | --- |
| Chat, Agent completions and FIM | JSON and SSE, structured assistant content |
| Conversations | Create, append and restart, each with streaming variants |
| Responses | Stateless subset, verify tools and continuation limits |
| Managed Search and Observability | NDJSON summaries and routes absent from lagging SDKs |
| Voxtral | Multipart transcription, binary audio, SSE and realtime sockets |
| Voice Agents | REST, LiveKit room events, RPCs and signed webhook delivery |
| Connectors | ID versus name addressing and scope-specific credentials |
| Admin | Dedicated client and key across multiple resource files |
| Workflows and deployments | Archives, workers, execution logs and event streams |

## Documentation

Lead Usage with basic Chat and keep feature sections collapsible. Check
current model recommendations, beta and deployment labels, Voice and realtime
platform limits and Admin credential separation. Show migration pairs for
union changes and renamed resource methods. Use injected transports or
extracted fixtures for examples requiring live credentials.

```bash
config_dir=packages/mistralai_dart/.agents/skills/openapi-mistral/config
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir "$config_dir" --checks docs --scope all
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py verify --config-dir "$config_dir" --checks readme --scope all
python3 .agents/shared/api-toolkit/scripts/api_toolkit.py generate-llms-txt --config-dir "$config_dir"
```

Inspect the generated diff, example index and package presentation in the
publication dry run. Verify public names and links against shipped files.
