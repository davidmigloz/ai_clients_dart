import 'package:meta/meta.dart';

import '../common/copy_with_sentinel.dart';
import '../common/equality_helpers.dart';
import 'deployment_backend_spec.dart';

/// Partial worker spec update for a managed workflow deployment.
///
/// All fields are optional; only the provided fields are updated.
@immutable
class WorkflowsWorkerSpecUpdate {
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

  /// Legacy worker entrypoint. Configure this in the Dockerfile.
  final String? entrypoint;

  /// Legacy GitHub repository URL. Prefer [repositoryUrl].
  final String? githubUrl;

  /// The Git revision to build.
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

  /// Creates a [WorkflowsWorkerSpecUpdate].
  const WorkflowsWorkerSpecUpdate({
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
    this.entrypoint,
    this.githubUrl,
    this.revision,
    this.workingDir,
  });

  /// Creates a [WorkflowsWorkerSpecUpdate] from JSON.
  factory WorkflowsWorkerSpecUpdate.fromJson(Map<String, dynamic> json) =>
      WorkflowsWorkerSpecUpdate(
        secrets: (json['secrets'] as List?)
            ?.map(
              (e) =>
                  DeploymentSecretBinding.fromJson(e as Map<String, dynamic>),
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
        entrypoint: json['entrypoint'] as String?,
        githubUrl: json['github_url'] as String?,
        revision: json['revision'] as String?,
        workingDir: json['working_dir'] as String?,
      );

  /// Converts to JSON.
  Map<String, dynamic> toJson() {
    final hasRepository = repositoryUrl != null || githubUrl != null;
    if (repositoryUrl != null && githubUrl != null) {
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
      if (githubUrl != null) 'github_url': githubUrl,
      if (revision != null && archiveId == null) 'revision': revision,
    };
  }

  /// Creates a copy with replaced values.
  WorkflowsWorkerSpecUpdate copyWith({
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
    Object? entrypoint = unsetCopyWithValue,
    Object? githubUrl = unsetCopyWithValue,
    Object? revision = unsetCopyWithValue,
    Object? workingDir = unsetCopyWithValue,
  }) {
    return WorkflowsWorkerSpecUpdate(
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
      entrypoint: entrypoint == unsetCopyWithValue
          ? this.entrypoint
          : entrypoint as String?,
      githubUrl: githubUrl == unsetCopyWithValue
          ? this.githubUrl
          : githubUrl as String?,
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
    if (other is! WorkflowsWorkerSpecUpdate) return false;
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
        entrypoint == other.entrypoint &&
        githubUrl == other.githubUrl &&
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
    entrypoint,
    githubUrl,
    revision,
    workingDir,
    repositoryUrl,
    archiveId,
    backendSpec,
    listHash(requestedRoles),
  ]);

  @override
  String toString() =>
      'WorkflowsWorkerSpecUpdate(repositoryUrl: $repositoryUrl, archiveId: $archiveId, backendSpec: $backendSpec, requestedRoles: ${requestedRoles?.length}, '
      'entrypoint: $entrypoint, '
      'githubUrl: $githubUrl, '
      'revision: $revision, '
      'workingDir: $workingDir'
      ')';
}
