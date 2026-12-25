import 'admin_json.dart';
import 'external_storage.dart';

part 'admin_keys.dart';
part 'audit_logs.dart';
part 'certificates.dart';
part 'groups.dart';
part 'hard_limits.dart';
part 'organization_accounts.dart';
part 'organization_webhooks.dart';
part 'project_management.dart';
part 'roles.dart';
part 'usage_results.dart';

/// Frozen JSON preserves optional field presence and future response data.
abstract class _Record extends AdminJsonValue {
  _Record(Map<String, dynamic> json)
    : _json = adminSnapshot(json, 'Admin record');
  final Map<String, dynamic> _json;

  @override
  Map<String, dynamic> toJson() => _json;
}
