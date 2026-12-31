part of 'management.dart';

/// Immutable Admin response for `UsageAudioSpeechesResult`.
final class AdminUsageAudioSpeechesResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageAudioSpeechesResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageAudioSpeechesResult.object',
        adminString,
      )!,
      characters = adminRequired(
        json,
        'characters',
        'AdminUsageAudioSpeechesResult.characters',
        adminInt,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageAudioSpeechesResult.numModelRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null {
    if (object != 'organization.usage.audio_speeches.result') {
      throw const FormatException(
        'Invalid AdminUsageAudioSpeechesResult.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `characters`.
  final int characters;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;
}

/// Immutable Admin response for `UsageAudioTranscriptionsResult`.
final class AdminUsageAudioTranscriptionsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageAudioTranscriptionsResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageAudioTranscriptionsResult.object',
        adminString,
      )!,
      seconds = adminRequired(
        json,
        'seconds',
        'AdminUsageAudioTranscriptionsResult.seconds',
        adminInt,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageAudioTranscriptionsResult.numModelRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null {
    if (object != 'organization.usage.audio_transcriptions.result') {
      throw const FormatException(
        'Invalid AdminUsageAudioTranscriptionsResult.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `seconds`.
  final int seconds;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;
}

/// Immutable Admin response for `UsageCodeInterpreterSessionsResult`.
final class AdminUsageCodeInterpreterSessionsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageCodeInterpreterSessionsResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageCodeInterpreterSessionsResult.object',
        adminString,
      )!,
      numSessions = adminRequired(
        json,
        'num_sessions',
        'AdminUsageCodeInterpreterSessionsResult.numSessions',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null {
    if (object != 'organization.usage.code_interpreter_sessions.result') {
      throw const FormatException(
        'Invalid AdminUsageCodeInterpreterSessionsResult.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `num_sessions`.
  final int numSessions;

  /// Wire field `project_id`.
  final String? projectId;
}

/// Immutable Admin response for `UsageEmbeddingsResult`.
final class AdminUsageEmbeddingsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageEmbeddingsResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageEmbeddingsResult.object',
        adminString,
      )!,
      inputTokens = adminRequired(
        json,
        'input_tokens',
        'AdminUsageEmbeddingsResult.inputTokens',
        adminInt,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageEmbeddingsResult.numModelRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null {
    if (object != 'organization.usage.embeddings.result') {
      throw const FormatException('Invalid AdminUsageEmbeddingsResult.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `input_tokens`.
  final int inputTokens;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;
}

/// Immutable Admin response for `UsageFileSearchCallsResult`.
final class AdminUsageFileSearchCallsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageFileSearchCallsResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageFileSearchCallsResult.object',
        adminString,
      )!,
      numRequests = adminRequired(
        json,
        'num_requests',
        'AdminUsageFileSearchCallsResult.numRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      vectorStoreId = json['vector_store_id'] is String
          ? json['vector_store_id'] as String?
          : null {
    if (object != 'organization.usage.file_searches.result') {
      throw const FormatException(
        'Invalid AdminUsageFileSearchCallsResult.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `num_requests`.
  final int numRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `vector_store_id`.
  final String? vectorStoreId;
}

/// Immutable Admin response for `UsageImagesResult`.
final class AdminUsageImagesResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageImagesResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageImagesResult.object',
        adminString,
      )!,
      images = adminRequired(
        json,
        'images',
        'AdminUsageImagesResult.images',
        adminInt,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageImagesResult.numModelRequests',
        adminInt,
      )!,
      source = json['source'] is String ? json['source'] as String? : null,
      size = json['size'] is String ? json['size'] as String? : null,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null {
    if (object != 'organization.usage.images.result') {
      throw const FormatException('Invalid AdminUsageImagesResult.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `images`.
  final int images;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `source`.
  final String? source;

  /// Wire field `size`.
  final String? size;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;
}

/// Immutable Admin response for `UsageModerationsResult`.
final class AdminUsageModerationsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageModerationsResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageModerationsResult.object',
        adminString,
      )!,
      inputTokens = adminRequired(
        json,
        'input_tokens',
        'AdminUsageModerationsResult.inputTokens',
        adminInt,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageModerationsResult.numModelRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null {
    if (object != 'organization.usage.moderations.result') {
      throw const FormatException('Invalid AdminUsageModerationsResult.object');
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `input_tokens`.
  final int inputTokens;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;
}

/// Immutable Admin response for `UsageVectorStoresResult`.
final class AdminUsageVectorStoresResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageVectorStoresResult.fromJson(super.json)
    : object = adminRequired(
        json,
        'object',
        'AdminUsageVectorStoresResult.object',
        adminString,
      )!,
      usageBytes = adminRequired(
        json,
        'usage_bytes',
        'AdminUsageVectorStoresResult.usageBytes',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null {
    if (object != 'organization.usage.vector_stores.result') {
      throw const FormatException(
        'Invalid AdminUsageVectorStoresResult.object',
      );
    }
  }

  /// Wire field `object`.
  final String object;

  /// Wire field `usage_bytes`.
  final int usageBytes;

  /// Wire field `project_id`.
  final String? projectId;
}

/// Immutable Admin response for `UsageWebSearchCallsResult`.
final class AdminUsageWebSearchCallsResult extends _Record {
  /// Validates the wire fields and snapshots nested data.
  AdminUsageWebSearchCallsResult.fromJson(super.json)
    : apiSource = json['api_source'] is String
          ? json['api_source'] as String?
          : null,
      object = adminRequired(
        json,
        'object',
        'AdminUsageWebSearchCallsResult.object',
        adminString,
      )!,
      numModelRequests = adminRequired(
        json,
        'num_model_requests',
        'AdminUsageWebSearchCallsResult.numModelRequests',
        adminInt,
      )!,
      numRequests = adminRequired(
        json,
        'num_requests',
        'AdminUsageWebSearchCallsResult.numRequests',
        adminInt,
      )!,
      projectId = json['project_id'] is String
          ? json['project_id'] as String?
          : null,
      userId = json['user_id'] is String ? json['user_id'] as String? : null,
      apiKeyId = json['api_key_id'] is String
          ? json['api_key_id'] as String?
          : null,
      model = json['model'] is String ? json['model'] as String? : null,
      contextLevel = json['context_level'] is String
          ? json['context_level'] as String?
          : null {
    if (object != 'organization.usage.web_searches.result') {
      throw const FormatException(
        'Invalid AdminUsageWebSearchCallsResult.object',
      );
    }
  }

  /// Wire field `api_source`.
  final String? apiSource;

  /// Wire field `object`.
  final String object;

  /// Wire field `num_model_requests`.
  final int numModelRequests;

  /// Wire field `num_requests`.
  final int numRequests;

  /// Wire field `project_id`.
  final String? projectId;

  /// Wire field `user_id`.
  final String? userId;

  /// Wire field `api_key_id`.
  final String? apiKeyId;

  /// Wire field `model`.
  final String? model;

  /// Wire field `context_level`.
  final String? contextLevel;
}
