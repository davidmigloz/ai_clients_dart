import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import 'deployment_backend_spec.dart';

/// Worker spec input for creating a managed workflow deployment.
@immutable
class DeploymentWorkerSpecInput {
  /// Complete set of workspace secret bindings. An empty list clears them.
  final List<DeploymentSecretBinding>? secrets;

  /// Whether to skip fetching Git submodules.
  final bool? skipSubmodules;

  /// Dockerfile path relative to the build context.
  final String? dockerfilePath;

  /// Build context relative to the repository root.
  final String? buildDirectory;

  /// Workspace secret reference for the image registry.
  final String? registrySecret;

  /// Prebuilt worker image, optionally pinned by digest.
  final String? image;

  /// Legacy GitHub repository URL. Prefer [repositoryUrl].
  final String githubUrl;

  /// Legacy worker entrypoint. Configure this in the Dockerfile.
  final String? entrypoint;

  /// The Git revision to build (default `main`).
  final String? revision;

  /// Legacy working directory. Use the Dockerfile for the working directory.
  final String? workingDir;

  /// Repository URL on GitHub or the Mistral git server.
  final String? repositoryUrl;

  /// The archive ID to build from instead of a repository.
  final String? archiveId;

  /// Backend-specific deployment configuration.
  final DeploymentMistralCloudBackendSpec? backendSpec;

  /// Additional runtime workspace roles. Send an empty list to remove existing extras.
  final List<String>? requestedRoles;

  /// Creates a [DeploymentWorkerSpecInput].
  const DeploymentWorkerSpecInput({
    this.secrets,
    this.skipSubmodules,
    this.dockerfilePath,
    this.buildDirectory,
    this.registrySecret,
    this.image,
    this.repositoryUrl,
    this.archiveId,
    this.backendSpec,
    this.requestedRoles,
    this.githubUrl = '',
    this.entrypoint = 'worker:main',
    String? revision = 'main',
    this.workingDir,
  }) : revision = image != null && revision == 'main' ? null : revision;

  /// Creates a [DeploymentWorkerSpecInput] from JSON.
  factory DeploymentWorkerSpecInput.fromJson(Map<String, dynamic> json) {
    final spec = DeploymentWorkerSpecInput(
      secrets: (json['secrets'] as List?)
          ?.map(
            (e) => DeploymentSecretBinding.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      skipSubmodules: json['skip_submodules'] as bool?,
      dockerfilePath: json['dockerfile_path'] as String?,
      buildDirectory: json['build_directory'] as String?,
      registrySecret: json['registry_secret'] as String?,
      image: json['image'] as String?,
      repositoryUrl: json['repository_url'] as String?,
      archiveId: json['archive_id'] as String?,
      backendSpec: json['backend_spec'] == null
          ? null
          : DeploymentMistralCloudBackendSpec.fromJson(
              json['backend_spec'] as Map<String, dynamic>,
            ),
      requestedRoles: (json['requested_roles'] as List<dynamic>?)
          ?.cast<String>(),
      githubUrl: json['github_url'] as String? ?? '',
      entrypoint: json['entrypoint'] as String? ?? 'worker:main',
      revision: json.containsKey('revision')
          ? json['revision'] as String?
          : 'main',
      workingDir: json['working_dir'] as String?,
    );
    if (spec.githubUrl.isEmpty &&
        spec.repositoryUrl == null &&
        spec.archiveId == null &&
        spec.image == null) {
      throw const FormatException(
        'Expected a deployment repository, archive ID or image',
      );
    }
    return spec;
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    final hasRepository = repositoryUrl != null || githubUrl.isNotEmpty;
    if (!hasRepository && archiveId == null && image == null) {
      throw ArgumentError(
        'Expected a deployment repository, archive ID or image',
      );
    }
    if (repositoryUrl != null && githubUrl.isNotEmpty) {
      throw ArgumentError('Use only repositoryUrl for a GitHub repository');
    }
    if (image != null &&
        (hasRepository ||
            archiveId != null ||
            buildDirectory != null ||
            dockerfilePath != null ||
            backendSpec?.buildDirectory != null ||
            backendSpec?.dockerfilePath != null ||
            revision != null)) {
      throw ArgumentError(
        'An image cannot be combined with a build source or revision.',
      );
    }
    if (registrySecret != null && image == null) {
      throw ArgumentError('A registry secret requires an image.');
    }
    if (skipSubmodules != null && (archiveId != null || image != null)) {
      throw ArgumentError('Only Git sources support submodules.');
    }
    final legacy = backendSpec;
    if (legacy != null &&
        ((legacy.buildDirectory != null &&
                buildDirectory != null &&
                buildDirectory != legacy.buildDirectory) ||
            (legacy.dockerfilePath != null &&
                dockerfilePath != null &&
                dockerfilePath != legacy.dockerfilePath) ||
            (legacy.secrets != null &&
                secrets != null &&
                !listsEqual(legacy.secrets, secrets)))) {
      throw ArgumentError(
        'Overlapping fields must match the legacy backend spec.',
      );
    }
    if (archiveId != null && hasRepository) {
      throw ArgumentError('Use either a repository or a deployment archive');
    }
    if (archiveId != null &&
        (buildDirectory != null || backendSpec?.buildDirectory != null)) {
      throw ArgumentError('The archive is the whole build directory');
    }
    return {
      'secrets': ?secrets?.map((e) => e.toJson()).toList(),
      'skip_submodules': ?skipSubmodules,
      'dockerfile_path': ?dockerfilePath,
      'build_directory': ?buildDirectory,
      'registry_secret': ?registrySecret,
      'image': ?image,
      if (repositoryUrl != null) 'repository_url': repositoryUrl,
      if (archiveId != null) 'archive_id': archiveId,
      if (backendSpec != null) 'backend_spec': backendSpec!.toJson(),
      if (requestedRoles != null) 'requested_roles': requestedRoles,
      if (githubUrl.isNotEmpty) 'github_url': githubUrl,
      if (revision != null && archiveId == null) 'revision': revision,
    };
  }

  /// Creates a copy with replaced values.
  DeploymentWorkerSpecInput copyWith({
    Object? secrets = unsetCopyWithValue,
    Object? skipSubmodules = unsetCopyWithValue,
    Object? dockerfilePath = unsetCopyWithValue,
    Object? buildDirectory = unsetCopyWithValue,
    Object? registrySecret = unsetCopyWithValue,
    Object? image = unsetCopyWithValue,
    Object? repositoryUrl = unsetCopyWithValue,
    Object? archiveId = unsetCopyWithValue,
    Object? backendSpec = unsetCopyWithValue,
    Object? requestedRoles = unsetCopyWithValue,
    String? githubUrl,
    Object? entrypoint = unsetCopyWithValue,
    Object? revision = unsetCopyWithValue,
    Object? workingDir = unsetCopyWithValue,
  }) {
    return DeploymentWorkerSpecInput(
      secrets: secrets == unsetCopyWithValue
          ? this.secrets
          : (secrets as List?)?.cast<DeploymentSecretBinding>(),
      skipSubmodules: skipSubmodules == unsetCopyWithValue
          ? this.skipSubmodules
          : skipSubmodules as bool?,
      dockerfilePath: dockerfilePath == unsetCopyWithValue
          ? this.dockerfilePath
          : dockerfilePath as String?,
      buildDirectory: buildDirectory == unsetCopyWithValue
          ? this.buildDirectory
          : buildDirectory as String?,
      registrySecret: registrySecret == unsetCopyWithValue
          ? this.registrySecret
          : registrySecret as String?,
      image: image == unsetCopyWithValue ? this.image : image as String?,
      repositoryUrl: repositoryUrl == unsetCopyWithValue
          ? this.repositoryUrl
          : repositoryUrl as String?,
      archiveId: archiveId == unsetCopyWithValue
          ? this.archiveId
          : archiveId as String?,
      backendSpec: backendSpec == unsetCopyWithValue
          ? this.backendSpec
          : backendSpec as DeploymentMistralCloudBackendSpec?,
      requestedRoles: requestedRoles == unsetCopyWithValue
          ? this.requestedRoles
          : requestedRoles == null
          ? null
          : List<String>.from(requestedRoles as Iterable<Object?>),
      githubUrl: githubUrl ?? this.githubUrl,
      entrypoint: entrypoint == unsetCopyWithValue
          ? this.entrypoint
          : entrypoint as String?,
      revision: revision == unsetCopyWithValue
          ? this.revision
          : revision as String?,
      workingDir: workingDir == unsetCopyWithValue
          ? this.workingDir
          : workingDir as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DeploymentWorkerSpecInput) return false;
    if (!valuesDeepEqual(secrets, other.secrets)) return false;
    if (!(skipSubmodules == other.skipSubmodules)) return false;
    if (!(dockerfilePath == other.dockerfilePath)) return false;
    if (!(buildDirectory == other.buildDirectory)) return false;
    if (!(registrySecret == other.registrySecret)) return false;
    if (!(image == other.image)) return false;
    if (runtimeType != other.runtimeType) return false;
    return repositoryUrl == other.repositoryUrl &&
        archiveId == other.archiveId &&
        backendSpec == other.backendSpec &&
        listsEqual(requestedRoles, other.requestedRoles) &&
        githubUrl == other.githubUrl &&
        entrypoint == other.entrypoint &&
        revision == other.revision &&
        workingDir == other.workingDir;
  }

  @override
  int get hashCode => Object.hashAll([
    valueDeepHashCode(secrets),
    skipSubmodules,
    dockerfilePath,
    buildDirectory,
    registrySecret,
    image,
    githubUrl,
    entrypoint,
    revision,
    workingDir,
    repositoryUrl,
    archiveId,
    backendSpec,
    listHash(requestedRoles),
  ]);

  @override
  String toString() =>
      'DeploymentWorkerSpecInput(repositoryUrl: $repositoryUrl, archiveId: $archiveId, backendSpec: $backendSpec, requestedRoles: ${requestedRoles?.length}, '
      'githubUrl: $githubUrl, '
      'entrypoint: $entrypoint, '
      'revision: $revision, '
      'workingDir: $workingDir'
      ')';
}
