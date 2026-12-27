# Choose who authenticates the request

Check the [API routes](https://docs.ollama.com/api/introduction),
[authentication](https://docs.ollama.com/api/authentication) and
[Cloud limitations](https://docs.ollama.com/cloud) for the target account.
Changing a name or endpoint can change where private inputs go.

- A local daemon normally accepts local requests without a key. Confirm
  local execution independently. Check aliases, model remote metadata and
  server policy. Do not send a test prompt to discover the boundary.
- A signed-in daemon can forward a cloud model such as `gemma4:cloud`.
  The daemon handles authentication. Inference happens in Cloud.
  On versions exposing `client.whoami()`, the empty POST to `/api/me`
  checks daemon identity. It cannot verify an arbitrary provider key.
  Treat account data and sign-in links as sensitive. Never open a returned
  link automatically.
- Direct Cloud uses the hosted catalog name, for example `gemma4:31b`,
  without the daemon routing suffix. Verify availability and capabilities
  separately. Do not derive a hosted tag by stripping a suffix.

## Trusted server only

Supply the secret from the server's secret store. The caller owns the
returned client. Reuse it for that destination and close it on shutdown.

```dart
import 'package:ollama_dart/ollama_dart.dart';

OllamaClient directCloud(String apiKey) {
  if (apiKey.trim().isEmpty) throw StateError('Missing server credential');
  return OllamaClient.withApiKey(apiKey, baseUrl: 'https://ollama.com');
}
```

Omitting `baseUrl` here defaults to localhost. Never pass a provider key
to a caller-selected host. Use a separate client and a proxy-specific
credential for an authorized private gateway. Restrict its upstream and
operations. Never expose an unrestricted proxy for model management,
blob uploads or arbitrary fetches.

Use the final URL. In the newer transport, Authorization, other recognized
sensitive headers, user information or query parameters disable automatic
redirects. An unfollowed 3xx can surface as `ApiException`. Browser clients
can fail at the transport instead. Do not manually forward credentials.

`client.web.search` and `client.web.fetch` use the configured host.
The hosted `/api/web_search` and `/api/web_fetch` routes require authorized
access. The default local daemon's experimental proxy routes differ.
These tools transmit data externally. Keep them out of local-only flows.
