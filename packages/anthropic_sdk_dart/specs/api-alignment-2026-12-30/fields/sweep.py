"""Generate offline shape probes against the public import. Run from repo root."""

import json
import re
import subprocess
import sys
from pathlib import Path

import evidence
import index

doc, types, rows = index.model()
schemas = doc["components"]["schemas"]
out = Path(sys.argv[1]).resolve()
out.mkdir(exist_ok=True)


def sample(s, mode, stack=(), key=""):
    if "$ref" in s:
        n = s["$ref"].split("/")[-1]
        if n in stack:
            return None
        return sample(schemas[n], mode, stack + (n,), key)
    if key == "trigger" and s.get("description", "").startswith("The response block"):
        return {"trigger": "example"}
    if "const" in s:
        return s["const"]
    if key == "content_unavailable_reason":
        return None if mode != "null" else sample(s["anyOf"][0], mode, stack)
    if key == "status" and "running" in s.get("enum", []) and "completed" in s["enum"]:
        return "completed"
    if "enum" in s:
        return s["enum"][0]
    for k in ("anyOf", "oneOf", "allOf"):
        if k in s:
            if mode == "null" and any(v.get("type") == "null" for v in s[k]):
                return None
            return sample(
                next((v for v in s[k] if v.get("type") != "null"), {}), mode, stack, key
            )
    t = s.get("type")
    if t == "object" or "properties" in s:
        if "properties" not in s:
            a = s.get("additionalProperties")
            return {
                "sample": sample(a, mode, stack) if isinstance(a, dict) else "value"
            }
        return {
            k: sample(v, mode, stack, k)
            for k, v in s["properties"].items()
            if (mode != "min" or k in s.get("required", []))
            and not (k == "is_error" and "status" in s["properties"])
            and not (k == "output_format" and "output_config" in s["properties"])
            and k != "deny_message"
        }
    if t == "array":
        return [sample(s.get("items", {}), mode, stack, key)] * min(
            10, max(1, s.get("minItems", 1))
        )
    if t == "boolean":
        return key != "jwks_polling_disabled" and not (
            key == "has_more" and mode == "null"
        )
    if t in ("integer", "number"):
        return max(1, s.get("minimum", 1))
    if t == "null":
        return None
    if s.get("format") == "date-time" or key.endswith("_at"):
        return "2026-12-01T00:00:00.000Z"
    if s.get("format") == "date" or key in ("date", "starting_on", "ending_before"):
        return "2026-12-01"
    if s.get("format") in ("uri", "url") or key == "url":
        return "https://example.com/example/repo"
    return "value"


actions = {
    c: (family, member)
    for family, member, c in re.findall(
        r"\('([a-z]+)', '([a-z_]+)'\) => (\w+)\._",
        (index.PACKAGE / "lib/src/models/tools/toolset_action.dart").read_text(),
    )
}
source = {}
registry = set()
cases = []
for name in sorted(schemas):
    r = rows[name]
    symbol = r["symbol"]
    if name.endswith(("DataResidencyUpdateParams", "DataResidencyCreateParams")):
        continue
    schema = schemas[name]
    if not schema.get("properties"):
        continue
    file = index.PACKAGE / r["source"]
    if file not in source:
        source[file] = file.read_text()
    parents = {
        "GenerationStopDetails": "StopDetails",
        "DirectToolCaller": "ToolCaller",
        "MCPResultImage": "MCPResultItem",
        "MCPResultInputImage": "MCPResultInputItem",
        "AutoPolicy": "PermissionPolicy",
        "CustomToolDefinition": "ToolDefinition",
    }
    if symbol in parents:
        symbol = parents[symbol]
    elif symbol == "ApiException":
        pass
    elif name.startswith("BetaMemoryTool_20250818_"):
        symbol = "MemoryCommand"
    elif name in ("BetaTextEditor_20241022", "BetaBashTool_20241022"):
        symbol = "ToolDefinition"
    elif symbol in actions:
        registry.add(symbol)
    elif not re.search(
        r"\b" + symbol + r"\.fromJson\(\s*(?:Map|super\.json)", source[file]
    ):
        continue
    if name == "BetaManagedAgentsBedrockSessionActor":
        symbol = "BedrockAuthor"
    registry.add(symbol)
    modes = ["full", "min", "null"]
    if (
        schema["properties"].keys()
        & {"is_error", "deny_message", "output_format"}
        - sample(schema, "full", (name,)).keys()
    ):
        modes.append("alternative")
    if name == "BetaFallbackConfigV2":
        modes.extend(["reset", "partial"])
    for mode in modes:
        data = sample(schema, mode, (name,))
        if mode == "reset":
            data = {
                "model": "fixture",
                "output_config": {"format": None, "effort": None, "task_budget": None},
            }
        elif mode == "partial":
            data = {
                "model": "fixture",
                "output_config": {"format": None, "effort": "low"},
            }
        if mode == "alternative":
            if "output_format" in schema["properties"]:
                data.pop("output_config")
                data["output_format"] = sample(
                    schema["properties"]["output_format"], mode
                )
            elif "is_error" in schema["properties"]:
                data.pop("status")
                data["is_error"] = True
            else:
                data.update(result="deny", deny_message="fixture")
        original = data
        if symbol == "ApiException":
            if name == "BetaExternalStorageFailedCheck":
                data = {"error_code": "fixture", "failed_checks": [data]}
            if "error_code" in data:
                data = {
                    "message": "fixture",
                    "type": "invalid_request_error",
                    "details": data,
                }
            if "error" not in data:
                data = {"type": "error", "request_id": "req_fixture", "error": data}
        if name == "BetaSystemInputMessage" and mode == "min":
            data["output_config"] = {"effort": "low"}
        if name == "UpdateUserProfileRequestBody" and mode == "null":
            data["external_user_details"] = {"country": "US"}
        if symbol == "ToolResultInputBlock" and isinstance(data.get("content"), str):
            data["content"] = [{"type": "text", "text": data["content"]}]
        if symbol != "ApiException":
            original = data
        if (
            symbol in ("AgentToolUseEvent", "AgentToolResultEvent", "UserMessageEvent")
            and "id" not in schema["properties"]
        ):
            data = (
                {
                    "id": "evt",
                    "name": "tool",
                    "processed_at": "2026-12-01T00:00:00.000Z",
                    "input": data,
                }
                if symbol == "AgentToolUseEvent"
                else {
                    "id": "evt",
                    "processed_at": "2026-12-01T00:00:00.000Z",
                    "content": [data],
                    **(
                        {"tool_use_id": "id"}
                        if symbol == "AgentToolResultEvent"
                        else {}
                    ),
                }
            )
        if (
            symbol.endswith(("ToolResultBlock", "ToolResultInputBlock"))
            and "tool_use_id" not in schema["properties"]
            and symbol.startswith(
                (
                    "Bash",
                    "TextEditor",
                    "CodeExecution",
                    "WebSearch",
                    "WebFetch",
                    "ToolSearch",
                )
            )
        ):
            many = (
                symbol.startswith("WebSearch")
                and data.get("type") == "web_search_result"
            )
            data = {"tool_use_id": "tool", "content": [data] if many else data}

        def wrap(parent, key, data=data):
            return {**sample(schemas[parent], "full", (parent,)), key: data}

        base = name.removeprefix("Beta")
        if base in ("ApiKeyUserActor", "ApiKeyServiceAccountActor", "CreatedBy"):
            data = wrap("ApiKey", "created_by" if base == "CreatedBy" else "principal")
        elif base == "AccessTransparency":
            data = wrap("BetaComplianceSettings", "access_transparency")
        elif base.startswith("ClaudeCodeManagedSettings") and base.endswith("Mode"):
            data = wrap("BetaClaudeCodeManagedSettingsConfiguration", "mode")
        elif base.startswith("ClaudeCodeRbacGroupStatus"):
            data = wrap(
                "BetaClaudeCodeRbacGroupManagedSettingsSummary", "rbac_group_status"
            )
        elif base == "ClaudeTagBundleCredentialHeader":
            auth = sample(schemas["BetaClaudeTagBundleCredentialBearerAuth"], "full")
            auth["headers"] = [data]
            data = {
                **sample(schemas["BetaClaudeTagBundleCredential"], "full"),
                "auth": auth,
            }
        elif base in ("InputTokensClearAtLeast", "ToolUsesKeep"):
            data = wrap(
                "BetaClearToolUses20250919",
                "keep" if base == "ToolUsesKeep" else "clear_at_least",
            )
        elif base == "ManagedAgentsBedrockAgentListItemModel":
            data = wrap("BetaManagedAgentsBedrockAgentListItem", "model")
        elif base == "ManagedAgentsBedrockSessionMultiagentCoordinator":
            data = wrap("BetaManagedAgentsBedrockSessionAgent", "multiagent")
        elif base.startswith("RbacRoleSource"):
            data = wrap("RbacRole", "source")
        elif base.startswith("SpendLimitAutoRaiseRevertsTo"):
            data = wrap("SpendLimitAutoRaise", "reverts_to")
        elif base in (
            "WorkspaceRateLimitOrganizationSource",
            "WorkspaceRateLimitWorkspaceSource",
        ):
            data = wrap("WorkspaceRateLimitValue", "source")
        cases.append([name, symbol, mode, data, original])
(out / "cases.json").write_text(json.dumps(cases))
print(len(cases), len(registry), flush=True)
script = out / "probe.dart"


def entry(c):
    if c == "DeletedClaudeTagRecord":
        return "'DeletedClaudeTagRecord': (x)=>sdk.DeletedClaudeTagRecord.fromJson(x,type:x['type'] as String),\n"
    if c == "ApiException":
        return ""
    if c in ("OrganizationCursorPage", "OrganizationPage"):
        return f"'{c}': (x)=>sdk.{c}.fromJson(x,(row)=>jsonEncode(row)),\n"
    if c in actions:
        family, member = actions[c]
        return f"'{c}': (x)=>sdk.ToolsetAction.decode('{family}','{member}',x) as sdk.{c},\n"
    if c in (
        "AnalyticsReportPage",
        "AnalyticsActivityPage",
        "AnalyticsTimeBucket",
        "BedrockPage",
    ):
        return f"'{c}': (x)=>sdk.{c}.fromJson(x,(row)=>row),\n"
    if c == "ComplianceCursorPage":
        return "'ComplianceCursorPage': (x)=>sdk.ComplianceCursorPage.fromJson(x,x['data'].first['type']=='compliance_review_case'?sdk.ComplianceReviewCase.fromJson:sdk.ComplianceReviewNotice.fromJson),\n"
    if c == "BedrockAuthor":
        return "'BedrockAuthor': (x)=>sdk.BedrockActor.memoryAuthor(x),\n"
    return f"'{c}': (x)=>sdk.{c}.fromJson(x),\n"


script.write_text(
    """import 'dart:io';
import 'dart:convert';
import 'package:anthropic_sdk_dart/anthropic_sdk_dart.dart' as sdk;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
final registry = <String,dynamic Function(Map<String,dynamic>)>{
"""
    + "".join(entry(c) for c in sorted(registry))
    + """
};
Future<void> main(List<String> args) async {
 String body='';
 final client=sdk.AnthropicClient(httpClient:MockClient((_) async => http.Response(body,400)));
 try {
 for (final c in jsonDecode(File(args.first).readAsStringSync())) {
   if(c[1]=='ApiException'){
     body=jsonEncode(c[3]);
     try {
       await client.messages.create(sdk.MessageCreateRequest(model:'fixture',maxTokens:1,messages:[sdk.InputMessage.user('hello')]));
       throw StateError('Expected API failure');
     } on sdk.ApiException catch (e) {
       final error=c[3]['error'];
       if(e.errorCode!=error['details']?['error_code'] || e.statusCode!=400){
         throw StateError('Lost status or code for ${c[0]}');
       }
       print(jsonEncode({'wire':{'type':'error','request_id':e.requestId,
         'error':{'message':e.message,'type':e.details.single,'details':e.errorDetails}}}));
     }
     continue;
   }
   final decode=registry[c[1]]!;
   final result=<String,dynamic>{};
   try {
     final model=decode(jsonDecode(jsonEncode(c[3])));
     final clone=decode(jsonDecode(jsonEncode(c[3])));
     result['runtime']=model.runtimeType.toString();
     result['equal']=model==clone && model.hashCode==clone.hashCode;
     dynamic copy;
     try {copy=model.copyWith;} on NoSuchMethodError {}
     if(copy!=null) {
       final other=copy();
       result['copy']=model==other && other.hashCode==model.hashCode &&
          jsonEncode(model.toJson())==jsonEncode(other.toJson());
     }
     result['wire']=jsonDecode(jsonEncode(model is sdk.ToolsetAction ? model.input : model is sdk.OrganizationCursorPage<String> || model is sdk.OrganizationPage<String> ? model.toJson((String row)=>jsonDecode(row) as Map<String,dynamic>) : model.toJson()));
   }catch(e){result['error']=e.toString().split('\\n').first;}
   print(jsonEncode(result));
 }
 } finally {client.close();}
}
"""
)
with (out / "results").open("w") as stream:
    subprocess.run(
        [
            "dart",
            "--packages=.dart_tool/package_config.json",
            str(script),
            str(out / "cases.json"),
        ],
        stdout=stream,
        check=True,
    )
evidence.controls()
print(evidence.verify(out)[1])
