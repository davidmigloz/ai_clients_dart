import '../../copy_with_sentinel.dart';
import 'agent_template.dart';

/// The response from listing templates.
class ListAgentTemplatesResponse {
  /// The templates on this page.
  final List<AgentTemplate>? agentTemplates;

  /// Token for retrieving the next page of results, if any.
  final String? nextPageToken;

  /// Creates a [ListAgentTemplatesResponse].
  const ListAgentTemplatesResponse({this.agentTemplates, this.nextPageToken});

  /// Creates a [ListAgentTemplatesResponse] from JSON.
  factory ListAgentTemplatesResponse.fromJson(Map<String, dynamic> json) =>
      ListAgentTemplatesResponse(
        agentTemplates: (json['agent_templates'] as List<dynamic>?)
            ?.map((e) => AgentTemplate.fromJson(e as Map<String, dynamic>))
            .toList(),
        nextPageToken: json['next_page_token'] as String?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() => {
    if (agentTemplates != null)
      'agent_templates': agentTemplates!.map((e) => e.toJson()).toList(),
    if (nextPageToken != null) 'next_page_token': nextPageToken,
  };

  /// Creates a copy with replaced values.
  ListAgentTemplatesResponse copyWith({
    Object? agentTemplates = unsetCopyWithValue,
    Object? nextPageToken = unsetCopyWithValue,
  }) {
    return ListAgentTemplatesResponse(
      agentTemplates: agentTemplates == unsetCopyWithValue
          ? this.agentTemplates
          : agentTemplates as List<AgentTemplate>?,
      nextPageToken: nextPageToken == unsetCopyWithValue
          ? this.nextPageToken
          : nextPageToken as String?,
    );
  }
}
