// ignore_for_file: avoid_print
/// Demonstrates server-side token creation for a Gemini Live client.
library;

import 'package:googleai_dart/googleai_dart.dart';

Future<void> main() async {
  // Keep GOOGLE_GENAI_API_KEY on the server.
  final client = GoogleAIClient.fromEnvironment();
  try {
    final token = await client.authTokens.create(
      authToken: AuthToken(
        expireTime: DateTime.now().add(const Duration(minutes: 30)),
        newSessionExpireTime: DateTime.now().add(const Duration(seconds: 60)),
        // Omission allows one use. Zero allows unlimited uses until expiry.
        uses: 1,
        bidiGenerateContentSetup: const BidiGenerateContentSetup(
          model: 'models/gemini-3.8-live',
        ),
      ),
    );

    final tokenFromServer = token.name;
    if (tokenFromServer == null || tokenFromServer.isEmpty) {
      throw StateError('Missing ephemeral token');
    }
    // Return tokenFromServer over HTTPS only to the authenticated caller.
    // On that device, use a LiveClient configured with NoAuthProvider:
    // final session = await liveClient.connect(
    //   model: 'gemini-3.8-live',
    //   accessToken: tokenFromServer,
    // );
    print('Single-use Live token created.');
  } on Exception {
    print('Could not create a Live token.');
  } finally {
    client.close();
  }
}
