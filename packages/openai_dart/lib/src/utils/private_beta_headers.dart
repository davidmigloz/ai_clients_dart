import '../client/request_builder.dart';
import 'private_agent_inspection_http.dart';

/// Builds private JSON headers without exposing credential callback failures.
Map<String, String> privateBetaHeaders(
  RequestBuilder builder,
  String feature,
) => privateAgentInspectionExternal(null, () {
  final headers = builder.buildBetaHeaders(betaFeature: feature)
    ..removeWhere(
      (name, _) => const {
        'accept',
        'content-type',
        'openai-beta',
      }.contains(name.toLowerCase()),
    );
  return {
    ...headers,
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    'OpenAI-Beta': feature,
  };
}, redactDiagnostics: true);
