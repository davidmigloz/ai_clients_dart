import 'dart:convert';

import 'package:http/http.dart' as http;

import '../client/response_stream.dart';
import '../models/request/compact_response_request.dart';
import '../models/request/create_response_request.dart';
import '../models/response/compact_resource.dart';
import '../models/response/response_resource.dart';
import '../models/streaming/streaming_event.dart';
import '../utils/sse_parser.dart';
import 'base_resource.dart';
import 'streaming_resource.dart';

/// Resource for the Responses API.
class ResponsesResource extends ResourceBase with StreamingResource {
  /// Creates a [ResponsesResource].
  ResponsesResource({
    required super.config,
    required super.httpClient,
    required super.interceptorChain,
    required super.requestBuilder,
    super.ensureNotClosed,
  });

  /// Creates a response (non-streaming).
  ///
  /// The optional [abortTrigger] allows canceling the request.
  Future<ResponseResource> create(
    CreateResponseRequest request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();

    // Ensure stream is false
    final requestToSend = (request.stream ?? false)
        ? request.copyWith(stream: false)
        : request;

    final url = requestBuilder.buildUrl('/responses');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(requestToSend.toJson());

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return ResponseResource.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  /// Creates a streaming response.
  ///
  /// Returns a stream of [StreamingEvent] objects.
  /// The optional [abortTrigger] allows canceling the request.
  Stream<StreamingEvent> createStream(
    CreateResponseRequest request, {
    Future<void>? abortTrigger,
  }) => streamRequest(
    (nativeAbort) {
      final requestToSend = request.stream != true
          ? request.copyWith(stream: true)
          : request;
      return http.AbortableRequest(
          'POST',
          requestBuilder.buildUrl('/responses'),
          abortTrigger: nativeAbort,
        )
        ..headers.addAll(requestBuilder.buildHeaders())
        ..body = jsonEncode(requestToSend.toJson());
    },
    (json) {
      final cleaned = json.withoutEventType();
      final header = json.sseEventType;
      final payload = cleaned['type'];
      // A generic SSE envelope carries no discriminator. For equivalent
      // summary names keep the spelling in the provider's JSON payload.
      final eventType =
          payload is String &&
              (header == '' ||
                  header == 'message' ||
                  _sameSummary(header, payload))
          ? payload
          : header ?? payload as String?;
      if (eventType != null) cleaned['type'] = eventType;
      return StreamingEvent.fromJson(cleaned);
    },
    abortTrigger: abortTrigger,
  );

  /// Creates a streaming response with builder pattern.
  ///
  /// Returns a [ResponseStream] that allows registering callbacks
  /// and accessing the final response.
  ///
  /// Example:
  /// ```dart
  /// final runner = client.responses.stream(request)
  ///   ..onTextDelta((delta) => stdout.write(delta));
  ///
  /// final response = await runner.finalResponse;
  /// print('\nFinal: ${response?.outputText}');
  /// ```
  ResponseStream stream(
    CreateResponseRequest request, {
    Future<void>? abortTrigger,
  }) {
    return ResponseStream(createStream(request, abortTrigger: abortTrigger));
  }

  /// Compacts a response.
  ///
  /// Sends [request] to `POST /responses/compact` and returns the compacted
  /// response resource. The optional [abortTrigger] allows canceling the
  /// request.
  Future<CompactResource> compact(
    CompactResponseRequest request, {
    Future<void>? abortTrigger,
  }) async {
    ensureNotClosed?.call();

    final url = requestBuilder.buildUrl('/responses/compact');
    final headers = requestBuilder.buildHeaders();
    final httpRequest = http.Request('POST', url)
      ..headers.addAll(headers)
      ..body = jsonEncode(request.toJson());

    final response = await interceptorChain.execute(
      httpRequest,
      abortTrigger: abortTrigger,
    );
    return CompactResource.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }
}

bool _sameSummary(String? header, String payload) {
  for (final suffix in const ['delta', 'done']) {
    final canonical = 'response.reasoning_summary_text.$suffix';
    final alias = 'response.reasoning_summary.$suffix';
    if ((header == canonical && payload == alias) ||
        (header == alias && payload == canonical)) {
      return true;
    }
  }
  return false;
}
