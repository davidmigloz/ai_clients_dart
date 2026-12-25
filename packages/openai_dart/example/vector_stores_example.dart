// ignore_for_file: avoid_print
/// Search a local fixture without a key or network connection.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openai_dart/openai_dart.dart';

Future<void> main() async {
  final transport = MockClient(
    (request) async => http.Response(
      jsonEncode({
        'object': 'vector_store.search_results.page',
        'search_query': ['delivery'],
        'data': [
          {
            'file_id': 'file_1',
            'filename': 'shipping.txt',
            'score': 0.9,
            'attributes': {'language': 'en'},
            'content': [
              {'type': 'text', 'text': 'Orders ship in two working days.'},
            ],
          },
        ],
        'has_more': false,
        'next_page': null,
      }),
      200,
    ),
  );
  final client = OpenAIClient(httpClient: transport);
  try {
    final results = await client.vectorStores.search(
      'vs_example',
      VectorStoreSearchRequest(
        query: 'delivery',
        filters: const ComparisonFilter(
          type: 'eq',
          key: 'language',
          value: 'en',
        ),
      ),
    );
    for (final match in results.data) {
      print('${match.filename} (${match.score})');
      for (final chunk in match.content) {
        print(chunk.text);
      }
    }
  } finally {
    client.close();
    transport.close();
  }
}
