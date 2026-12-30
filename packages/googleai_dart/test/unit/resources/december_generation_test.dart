import 'dart:convert';

import 'package:googleai_dart/googleai_dart.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

GoogleAIClient _client(GoogleAIConfig config, MockClientHandler handle) {
  final transport = MockClient(handle);
  final client = GoogleAIClient(config: config, httpClient: transport);
  addTearDown(transport.close);
  addTearDown(client.close);
  return client;
}

void main() {
  const request = GenerateContentRequest(
    contents: [
      Content.user([TextPart('sample')]),
    ],
  );
  final vertex = GoogleAIConfig.vertexAI(
    projectId: 'project',
    location: 'eu',
    authProvider: const BearerTokenProvider('oauth'),
  );
  const developer = GoogleAIConfig(authProvider: ApiKeyProvider('dev'));

  test(
    'Vertex computeTokens preserves split UTF-8 bytes and decimal IDs',
    () async {
      final client = _client(vertex, (r) async {
        expect(r.method, 'POST');
        expect(
          r.url.toString(),
          'https://aiplatform.eu.rep.googleapis.com/v1/projects/project/locations/eu/publishers/google/models/gemini:computeTokens',
        );
        expect(r.headers['authorization'], 'Bearer oauth');
        expect(jsonDecode(r.body), request.toJson());
        return http.Response(
          '{"tokensInfo":[{"role":"user","tokenIds":["9007199254740993",2],"tokens":["ww==","qQ=="]}]}',
          200,
        );
      });
      final response = await client.models.computeTokens(
        model: 'gemini',
        contents: request.contents,
      );
      final group = response.tokensInfo!.single;
      expect(group.role, 'user');
      expect(group.tokenIds, ['9007199254740993', '2']);
      expect(group.tokens, [
        [195],
        [169],
      ]);
      expect(
        ComputeTokensResponse.fromJson(
          response.toJson(),
        ).tokensInfo!.single.tokens,
        group.tokens,
      );
      expect(
        () => TokensInfo.fromJson({
          'tokenIds': ['x'],
        }),
        throwsFormatException,
      );
      expect(
        () => TokensInfo.fromJson({
          'tokens': ['!'],
        }),
        throwsFormatException,
      );
      await expectLater(
        client.models.computeTokens(model: 'a/b', contents: []),
        throwsArgumentError,
      );
    },
  );

  test('unsupported routes fail without dispatch', () async {
    var count = 0;
    Future<http.Response> send(http.Request r) async {
      count++;
      return http.Response('{}', 200);
    }

    await expectLater(
      _client(developer, send).models.computeTokens(model: 'm', contents: []),
      throwsUnsupportedError,
    );
    final cached = request.copyWith(cacheControl: RequestCacheControl.off);
    final cloud = _client(vertex, send).models;
    await expectLater(
      cloud.generateContent(model: 'm', request: cached),
      throwsUnsupportedError,
    );
    await expectLater(
      cloud.streamGenerateContent(model: 'm', request: cached).drain<void>(),
      throwsUnsupportedError,
    );
    await expectLater(
      cloud.countTokens(
        model: 'm',
        request: CountTokensRequest(generateContentRequest: cached),
      ),
      throwsUnsupportedError,
    );
    for (final scope in [(null, null), ('p', null), (null, 'eu')]) {
      final models = _client(
        GoogleAIConfig(
          apiMode: ApiMode.vertexAI,
          apiVersion: ApiVersion.v1,
          baseUrl: 'https://aiplatform.googleapis.com',
          projectId: scope.$1,
          location: scope.$2,
          authProvider: const ApiKeyProvider(
            'cloud-key',
            placement: AuthPlacement.header,
          ),
        ),
        send,
      ).models;
      await expectLater(
        models.generateContent(model: 'm', request: request),
        throwsUnsupportedError,
      );
      await expectLater(
        models
            .streamGenerateContent(model: 'm', request: request)
            .drain<void>(),
        throwsUnsupportedError,
      );
      await expectLater(
        models.countTokens(
          model: 'm',
          request: const CountTokensRequest(contents: []),
        ),
        throwsUnsupportedError,
      );
    }
    expect(count, 0);
  });

  test('Developer v1 keeps JPEG and accepts the cache write opt-out', () async {
    final stable = _client(developer.copyWith(apiVersion: ApiVersion.v1), (
      r,
    ) async {
      expect(r.url.path, '/v1/models/m:generateContent');
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      expect(data['cacheControl'], {'mode': 'OFF'});
      final contents = data['contents'] as List<dynamic>;
      final content = contents.single as Map<String, dynamic>;
      const video = {
        'inlineData': {'mimeType': 'video/mp4', 'data': 'AA=='},
        'mediaProcessing': 'AUTO',
      };
      expect(content['parts'], [
        video,
        {
          'functionResponse': {
            'name': 'clip',
            'response': <String, dynamic>{},
            'parts': [video],
          },
        },
      ]);
      expect(data['generationConfig'], {
        'responseFormat': {
          'image': {'mimeType': 'IMAGE_JPEG'},
        },
      });
      return http.Response('{}', 200);
    });
    await stable.models.generateContent(
      model: 'm',
      request: const GenerateContentRequest(
        contents: [
          Content.user([
            InlineDataPart(
              Blob(mimeType: 'video/mp4', data: 'AA=='),
              mediaProcessing: MediaProcessing.auto,
            ),
            FunctionResponsePart(
              FunctionResponse(
                name: 'clip',
                response: {},
                parts: [
                  FunctionResponseInlinePart(
                    inlineData: FunctionResponseBlob(
                      mimeType: 'video/mp4',
                      data: 'AA==',
                    ),
                    mediaProcessing: MediaProcessing.auto,
                  ),
                ],
              ),
            ),
          ]),
        ],
        cacheControl: RequestCacheControl.off,
        generationConfig: GenerationConfig(
          responseFormat: ResponseFormatConfig(
            image: ImageResponseFormat(
              mimeType: ImageResponseFormatMimeType.imageJpeg,
            ),
          ),
        ),
      ),
    );
  });

  for (final stream in [false, true]) {
    test('Developer cache and media wire with stream=$stream', () async {
      const payload = {
        'inlineData': {'mimeType': 'image/png', 'data': 'AA=='},
        'imageMetadata': {'referenceType': 'MASK', 'future': 1},
        'thoughtSignature': 'AQI=',
      };
      final part = Part.fromJson(payload) as InlineDataPart;
      expect(part.imageMetadata!.referenceType, ImageReferenceType.mask);
      expect(part.copyWith().toJson(), payload);
      expect(
        part.copyWith(imageMetadata: null).toJson(),
        isNot(contains('imageMetadata')),
      );
      final body = request.copyWith(
        contents: [
          Content.user([
            const FileDataPart(
              FileData(fileUri: 'files/source', mimeType: 'image/png'),
              imageMetadata: ImageMetadata(
                referenceType: ImageReferenceType.baseImage,
              ),
            ),
            part,
          ]),
        ],
        cacheControl: RequestCacheControl.off,
        generationConfig: const GenerationConfig(
          imageConfig: ImageConfig(background: ImageBackground.transparent),
          responseFormat: ResponseFormatConfig(
            image: ImageResponseFormat(
              mimeType: ImageResponseFormatMimeType.imagePng,
            ),
          ),
        ),
      );
      expect(
        GenerateContentRequest.fromJson(
          body.toJson(),
        ).copyWith(cacheControl: null).toJson(),
        isNot(contains('cacheControl')),
      );
      final client = _client(developer, (r) async {
        expect(
          r.url.path,
          '/v1beta/models/m:${stream ? "streamGenerateContent" : "generateContent"}',
        );
        expect(r.url.queryParameters['alt'], stream ? 'sse' : null);
        expect(r.method, 'POST');
        final data = jsonDecode(r.body) as Map<String, dynamic>;
        expect(data['cacheControl'], {'mode': 'OFF'});
        expect(data['generationConfig'], {
          'imageConfig': {'background': 'TRANSPARENT'},
          'responseFormat': {
            'image': {'mimeType': 'IMAGE_PNG'},
          },
        });
        expect(data['contents'], [
          {
            'role': 'user',
            'parts': [
              {
                'fileData': {
                  'fileUri': 'files/source',
                  'mimeType': 'image/png',
                },
                'imageMetadata': {'referenceType': 'BASE_IMAGE'},
              },
              payload,
            ],
          },
        ]);
        final result = jsonEncode({
          'candidates': [
            {
              'content': {
                'role': 'model',
                'parts': [payload],
              },
            },
          ],
        });
        return http.Response(
          stream ? 'data: $result\n\n' : result,
          200,
          headers: {
            'content-type': stream ? 'text/event-stream' : 'application/json',
          },
        );
      });
      final response = stream
          ? await client.models
                .streamGenerateContent(model: 'm', request: body)
                .single
          : await client.models.generateContent(model: 'm', request: body);
      expect(
        response.candidates!.single.content!.parts.single.toJson(),
        payload,
      );
    });
  }

  test(
    'structured declarations preserve constraints and JSON Schema references',
    () {
      const wire = <String, dynamic>{
        'name': 'inspect',
        'description': 'inspect a file',
        'parametersJsonSchema': {
          r'$ref': r'#/$defs/input',
          r'$defs': {
            'input': {'type': 'object'},
          },
        },
        'response': {
          'type': 'OBJECT',
          'propertyOrdering': ['x'],
          'properties': {
            'x': {
              'anyOf': [
                {'type': 'NULL'},
                {'type': 'NUMBER', 'minimum': 0, 'maximum': 3},
              ],
              'example': 1,
              'default': 2,
            },
          },
          'minProperties': '1',
          'maxProperties': '3',
        },
      };
      final fn = FunctionDeclaration.fromJson(wire);
      expect(
        fn.response!.properties!['x']!.anyOf!.first.type,
        SchemaType.nullType,
      );
      expect(fn.copyWith().toJson(), wire);
      expect(fn.response!.copyWith(maximum: 1).maximum, 1.0);
      expect(
        fn.response!.copyWith(maximum: 1.5).copyWith(maximum: null).maximum,
        isNull,
      );
      expect(
        () => fn.copyWith(parameters: const Schema()).toJson(),
        throwsArgumentError,
      );
      expect(
        () => fn.copyWith(responseJsonSchema: <String, dynamic>{}).toJson(),
        throwsArgumentError,
      );
      expect(
        () => RequestCacheControl.fromJson({'mode': 'on'}),
        throwsFormatException,
      );
      expect(MediaProcessing.auto.toJson(), 'AUTO');
    },
  );
  test('response metadata survives copies and explicit clears', () {
    const transcript = {
      'languageCode': 'es',
      'words': [
        {'word': 'hola', 'languageCode': 'es', 'future': true},
      ],
    };
    final audio = AudioTranscription.fromJson(transcript);
    expect(audio.words!.single.languageCode, 'es');
    expect(audio.copyWith().toJson(), transcript);
    expect(audio.words!.single.copyWith(languageCode: null).toJson(), {
      'word': 'hola',
      'future': true,
    });
    expect(
      audio.copyWith(languageCode: null).toJson(),
      isNot(contains('languageCode')),
    );
    const score = {
      'logProbabilitySum': -2,
      'chosenCandidates': [
        {'token': 'hi', 'tokenId': 4},
      ],
    };
    expect(LogprobsResult.fromJson(score).copyWith().toJson(), score);
    const doc = {
      'customMetadata': [
        {'key': 'author', 'stringValue': 'A'},
      ],
    };
    expect(Document.fromJson(doc).copyWith().toJson(), doc);
    const tuning = {
      'tuningTask': {
        'snapshots': [
          {'step': 1},
        ],
      },
      'readerProjectNumbers': ['11'],
      'tunedModelSource': {'baseModel': 'm'},
      'hyperparameters': {'learningRateMultiplier': 2},
    };
    expect(TunedModel.fromJson(tuning).copyWith().toJson(), tuning);
    expect(TuningTask.fromJson({'snapshots': 3}).toJson(), {'snapshots': 3});
  });

  test('inline batch upscales a source image', () async {
    final client = _client(developer, (r) async {
      expect(r.url.path, '/v1beta/models/m:batchGenerateContent');
      expect(r.method, 'POST');
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      expect(data, {
        'batch': {
          'model': 'models/m',
          'inputConfig': {
            'requests': {
              'requests': [
                {
                  'request': {
                    'contents': [
                      {
                        'role': 'user',
                        'parts': [
                          {
                            'fileData': {
                              'fileUri': 'files/source',
                              'mimeType': 'image/png',
                            },
                          },
                        ],
                      },
                    ],
                    'generationConfig': {
                      'imageConfig': {'task': 'UPSCALE', 'imageSize': '2K'},
                    },
                  },
                },
              ],
            },
          },
        },
      });
      return http.Response('{"name":"batches/1"}', 200);
    });
    final batch = await client.models.batchGenerateContent(
      model: 'm',
      batch: const GenerateContentBatch(
        inputConfig: InputConfig(
          requests: InlinedRequests(
            requests: [
              InlinedRequest(
                request: GenerateContentRequest(
                  contents: [
                    Content.user([
                      FileDataPart(
                        FileData(
                          fileUri: 'files/source',
                          mimeType: 'image/png',
                        ),
                      ),
                    ]),
                  ],
                  generationConfig: GenerationConfig(
                    imageConfig: ImageConfig(
                      task: ImageTask.upscale,
                      imageSize: '2K',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(batch.name, 'batches/1');
  });
  test(
    'tuning creation projects legacy aliases and patch omits immutable data',
    () async {
      final requests = <http.Request>[];
      final client = _client(developer, (r) async {
        requests.add(r);
        return http.Response('{"name":"tunedModels/a"}', 200);
      });
      final stored = TunedModel.fromJson({
        'name': 'tunedModels/a',
        'displayName': 'example',
        'tunedModelSource': {
          'tunedModel': 'tunedModels/b',
          'baseModel': 'models/source',
        },
        'tuningTask': {
          'trainingData': {
            'examples': {'examples': <Object>[]},
          },
          'snapshots': [
            {'step': 3},
          ],
          'hyperparameters': {'learningRateMultiplier': 2},
        },
      });
      final op = await client.tunedModels.create(tunedModel: stored);
      expect(op.name, 'tunedModels/a');
      expect(requests.single.url.path, '/v1beta/tunedModels');
      expect(requests.single.method, 'POST');
      expect(jsonDecode(requests.single.body), {
        'displayName': 'example',
        'tunedModelSource': {'tunedModel': 'tunedModels/b'},
        'tuningTask': {
          'trainingData': {
            'examples': {'examples': <Object>[]},
          },
          'hyperparameters': {'learningRateMultiplier': 2},
        },
      });
      await client.tunedModels.patch(name: 'tunedModels/a', tunedModel: stored);
      expect(requests.last.method, 'PATCH');
      expect(requests.last.url.path, '/v1beta/tunedModels/a');
      expect(jsonDecode(requests.last.body), {'displayName': 'example'});
      expect(stored.tuningTask!.snapshotMetrics!.single['step'], 3);
      await client.tunedModels.create(
        tunedModel: const TunedModel(
          baseModel: 'models/base',
          tuningData: Dataset(),
          hyperparameters: Hyperparameters(learningRate: 0.1),
        ),
      );
      expect(jsonDecode(requests.last.body), {
        'baseModel': 'models/base',
        'tuningTask': {
          'trainingData': <String, dynamic>{},
          'hyperparameters': {'learningRate': 0.1},
        },
      });
      await expectLater(
        client.tunedModels.create(tunedModel: stored.copyWith(baseModel: 'x')),
        throwsArgumentError,
      );
      await expectLater(
        client.tunedModels.create(
          tunedModel: const TunedModel(
            tuningData: Dataset(),
            hyperparameters: Hyperparameters(
              learningRate: 1,
              learningRateMultiplier: 2,
            ),
          ),
        ),
        throwsArgumentError,
      );
      await expectLater(
        client.tunedModels.create(tunedModel: const TunedModel()),
        throwsArgumentError,
      );
      expect(requests, hasLength(3));
    },
  );
}
