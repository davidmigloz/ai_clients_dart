import 'package:http/http.dart' as http;

/// Recognizes the organization operations routed through the Admin client.
bool isAdminRequest(http.BaseRequest? request) {
  if (request == null) return false;
  final s = request.url.pathSegments;
  bool suffix(List<String?> pattern) {
    if (s.length < pattern.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      if (pattern[i] != null &&
          s[s.length - pattern.length + i] != pattern[i]) {
        return false;
      }
    }
    return true;
  }

  const organization = ['organization'];
  const project = ['organization', 'projects', null];
  for (final scope in [organization, project]) {
    if (suffix([...scope, 'health', 'alert_rules'])) {
      return request.method == 'GET' || request.method == 'POST';
    }
    if (suffix([...scope, 'health', 'alert_rules', null])) {
      return const {'GET', 'POST', 'DELETE'}.contains(request.method);
    }
    if (suffix([...scope, 'health', 'alerts', null])) {
      return request.method == 'GET';
    }
    if (suffix([...scope, 'text_watermarking'])) {
      return request.method == 'GET' || request.method == 'POST';
    }
  }
  if (suffix(organization) ||
      suffix([...organization, 'service_tier_settings']) ||
      suffix([...organization, 'api_key_settings'])) {
    return request.method == 'GET' || request.method == 'POST';
  }
  if (suffix([...organization, 'costs']) ||
      suffix([...organization, 'usage', 'completions'])) {
    return request.method == 'GET';
  }

  if (suffix(const ['organization', 'workload_identity_providers']) ||
      suffix(const [
        'organization',
        'workload_identity_providers',
        null,
        'federation_rules',
      ])) {
    return const {'GET', 'POST'}.contains(request.method);
  }
  if (suffix(const ['organization', 'workload_identity_providers', null]) ||
      suffix(const [
        'organization',
        'workload_identity_providers',
        null,
        'federation_rules',
        null,
      ])) {
    return const {'GET', 'POST', 'DELETE'}.contains(request.method);
  }
  if (suffix(['organization', 'external_keys']) ||
      suffix(['organization', 'external_storage'])) {
    return const {'GET', 'POST'}.contains(request.method);
  }
  if (suffix(['organization', 'external_keys', null]) ||
      suffix(['organization', 'external_storage', null])) {
    return const {'GET', 'DELETE'}.contains(request.method);
  }
  if (suffix(['organization', 'external_keys', null, 'validate']) ||
      suffix(['organization', 'external_storage', null, 'validate'])) {
    return request.method == 'POST';
  }
  if (suffix(['organization', 'projects', null, 'service_tier_settings'])) {
    return const {'GET', 'POST'}.contains(request.method);
  }
  if (suffix(const ['organization', 'spend_alerts']) ||
      suffix(const ['organization', 'projects', null, 'spend_alerts']) ||
      suffix(const ['organization', 'projects', null, 'api_keys'])) {
    return const {'GET', 'POST'}.contains(request.method);
  }
  if (suffix(const ['organization', 'spend_alerts', null]) ||
      suffix(const ['organization', 'projects', null, 'spend_alerts', null]) ||
      suffix(const ['organization', 'projects', null, 'api_keys', null])) {
    return const {'GET', 'POST', 'DELETE'}.contains(request.method);
  }
  if (suffix(const [
    'organization',
    'projects',
    null,
    'service_accounts',
    null,
    'api_keys',
  ])) {
    return request.method == 'POST';
  }
  return request.method == 'GET' &&
      suffix(const ['organization', 'usage', 'decisions']);
}
