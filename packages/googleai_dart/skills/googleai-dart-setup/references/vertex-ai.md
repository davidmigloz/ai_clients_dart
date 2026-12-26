# Route a Cloud request

Keep `ApiMode.vertexAI` and `GoogleAIConfig.vertexAI` even when product
names change. Confirm the [Cloud endpoint](https://cloud.google.com/vertex-ai/generative-ai/docs/overview),
region, model, API version, account permissions and data residency together.
A Developer API key does not establish project-scoped OAuth access.

## Supply renewable credentials

Inject your server credential manager. It should reuse valid OAuth access
tokens, refresh before expiry, coalesce refreshes and fail closed. Grant
the workload only required permissions in the target project. The callback
returns the raw access token without a Bearer prefix.

```dart
import 'package:googleai_dart/googleai_dart.dart';

class WorkloadAuth implements AuthProvider {
  WorkloadAuth(this.validToken);
  final Future<String> Function() validToken;

  @override
  Future<AuthCredentials> getCredentials() async {
    final token = await validToken();
    if (token.trim().isEmpty) throw StateError('No workload credential');
    return BearerTokenCredentials(token);
  }
}

GoogleAIClient cloud(String project, String location, WorkloadAuth auth) {
  if (project.trim().isEmpty || location.trim().isEmpty) {
    throw ArgumentError('Supply a project and location');
  }
  return GoogleAIClient(config: GoogleAIConfig.vertexAI(
    projectId: project,
    location: location,
    authProvider: auth,
  ));
}
```

The caller closes the client. `BearerTokenProvider(token)` keeps a fixed
token. It cannot renew it. Buffered transport retries occur after auth,
so don't assume the provider runs again for each attempt.

## Check the outgoing route with a mock

- The factory requires `projectId`, defaults to `us-central1` and `v1`, and
  derives the host. `global` uses `aiplatform.googleapis.com`. A single
  region uses `REGION-aiplatform.googleapis.com`. `us` and `eu` use
  `aiplatform.LOCATION.rep.googleapis.com`. Don't silently change regions.
- Scoped model calls insert `projects/PROJECT/locations/LOCATION/publishers/google`
  before `models/MODEL:generateContent`. Pass the bare model ID for this
  route. Missing or blank scope fails locally in this source.
- Scoped Interactions insert `projects/PROJECT/locations/LOCATION` before
  `interactions`. They omit the publisher. Use `interactionsApiVersion`
  only for a verified override, for example Cloud `v1beta1` where required.
- For an existing supported express route, the general `GoogleAIConfig`
  with `apiMode: ApiMode.vertexAI`, explicit Cloud base URL, version and
  appropriate credentials can leave **both** scope fields null. The builder
  then emits e.g. `/v1/interactions`. A single null is invalid. Empty
  strings are unsafe substitutes. `interactions.list` requires scope.
  URL construction alone cannot prove provider support or authorization.
  Check the [express-mode reference](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/express-mode/api-reference)
  before assuming Interactions works there. Even where Cloud documents
  projectless model calls, this Dart builder requires project and location.
  Never silently switch to Developer.
