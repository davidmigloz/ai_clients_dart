// ignore_for_file: avoid_print
/// Lists tuning operations and checks their current status.
library;

import 'package:googleai_dart/googleai_dart.dart';

Future<void> main() async {
  final client = GoogleAIClient.fromEnvironment();
  try {
    final models = await client.tunedModels.list(pageSize: 5);
    for (final model in models.tunedModels) {
      final name = model.name;
      if (name == null) continue;
      // The list helper supplies the tunedModels/ prefix.
      final page = await client.tunedModels
          .operations(tunedModel: name.split('/').last)
          .list(pageSize: 10);
      for (final operation in page.operations) {
        final operationName = operation.name;
        if (operationName == null) continue;
        // Keep the entire name, e.g. tunedModels/my-model/operations/abc123.
        // This also works with operation names issued by File Search.
        final status = await client.getOperation(name: operationName);
        if (!status.done) {
          print('$operationName is still running.');
        } else if (status.error != null) {
          print('$operationName failed.');
        } else {
          print('$operationName succeeded.');
        }
      }
    }
  } finally {
    client.close();
  }
}
