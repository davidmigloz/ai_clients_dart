import '../../models/observability/online_scorers.dart';
import '../base_resource.dart';
import 'observability_http.dart';

/// Manage versioned online evaluation scorers.
class ScorersResource extends ResourceBase {
  /// Creates an [ScorersResource].
  ScorersResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Lists built-in LLM judge templates.
  Future<ListScorerTemplatesResponse> listTemplates() => readObservability(
    'GET',
    'scorer-templates',
    ListScorerTemplatesResponse.fromJson,
  );

  /// Returns a scorer template and its variables.
  Future<ScorerTemplate> getTemplate({required String slug}) =>
      readObservability(
        'GET',
        'scorer-templates/${Uri.encodeComponent(slug)}',
        ScorerTemplate.fromJson,
      );

  /// Returns one immutable scorer version.
  Future<ScorerVersion> getVersion({
    required String scorerSlug,
    required int version,
  }) => readObservability(
    'GET',
    'scorers/${Uri.encodeComponent(scorerSlug)}/versions/$version',
    ScorerVersion.fromJson,
  );

  /// Deletes a scorer.
  Future<void> delete({required String scorerSlug}) async {
    await sendObservability(
      'DELETE',
      'scorers/${Uri.encodeComponent(scorerSlug)}',
    );
  }

  /// Lists observability scorers.
  Future<ListScorersResponse> list({
    bool? createdByMe,
    bool? ootb,
    String? q,
    int? pageSize,
    int? page,
  }) => readObservability(
    'GET',
    'scorers',
    ListScorersResponse.fromJson,
    query: {
      if (createdByMe != null) 'created_by_me': createdByMe.toString(),
      if (ootb != null) 'ootb': ootb.toString(),
      'q': ?q,
      if (pageSize != null) 'page_size': pageSize.toString(),
      if (page != null) 'page': page.toString(),
    },
  );

  /// Creates a scorer with its initial configuration.
  Future<Scorer> create({required CreateScorerRequest request}) =>
      readObservability(
        'POST',
        'scorers',
        Scorer.fromJson,
        body: request.toJson(),
      );

  /// Gets a scorer, including its latest version.
  Future<Scorer> get({required String scorerSlug}) => readObservability(
    'GET',
    'scorers/${Uri.encodeComponent(scorerSlug)}',
    Scorer.fromJson,
  );

  /// Updates a scorer. A new configuration creates a version.
  Future<Scorer> update({
    required String scorerSlug,
    required EditScorerRequest request,
  }) => readObservability(
    'PATCH',
    'scorers/${Uri.encodeComponent(scorerSlug)}',
    Scorer.fromJson,
    body: request.toJson(),
  );
}
