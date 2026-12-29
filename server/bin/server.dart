import 'dart:io';

import 'package:ekub_hub_server/ekub_hub_server.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main(List<String> args) async {
  final env = _loadEnvironment();
  final port = int.tryParse(env['PORT'] ?? '') ?? 8080;
  final host = env['HOST'] ?? '0.0.0.0';
  final projectId = env['FIREBASE_PROJECT_ID'] ?? 'ekub-hub-ab37a';
  final emulatorHost = env['FIRESTORE_EMULATOR_HOST'];
  final webApiKey = (env['FIREBASE_WEB_API_KEY'] ?? '').trim();
  final geminiApiKey = (env['GEMINI_API_KEY'] ?? '').trim();
  final geminiModel = (env['GEMINI_MODEL'] ?? '').trim().isEmpty
      ? 'gemini-2.5-flash-lite'
      : env['GEMINI_MODEL']!.trim();
  final useInMemory = args.contains('--in-memory');

  final EqubDataStore store;
  final TokenVerifier tokenVerifier;
  final String mode;
  final String modeDescription;

  if (useInMemory) {
    store = InMemoryEqubDataStore.seeded();
    tokenVerifier = DevTokenVerifier(allowDevUserHeader: true);
    mode = 'in-memory';
    modeDescription = 'in-memory seeded demo data (dev auth)';
  } else {
    final fsStore = FirestoreRestDataStore(
      projectId: projectId,
      emulatorHost: emulatorHost,
    );
    store = fsStore;
    if (fsStore.isEmulator) {
      tokenVerifier = DevTokenVerifier(allowDevUserHeader: true);
      mode = 'emulator';
      modeDescription =
          'Firestore emulator at $emulatorHost (project: $projectId, dev auth)';
    } else {
      if (webApiKey.isEmpty) {
        stderr.writeln(
          'ERROR: FIREBASE_WEB_API_KEY is required in production mode '
          '(when FIRESTORE_EMULATOR_HOST is not set) to verify Firebase ID tokens.',
        );
        exitCode = 64;
        return;
      }
      tokenVerifier = FirebaseRestTokenVerifier(
        projectId: projectId,
        webApiKey: webApiKey,
      );
      mode = 'production';
      modeDescription =
          'live Firestore (project: $projectId, verified Firebase ID tokens)';
    }
  }

  final service = PayoutService(store);
  final geminiClient = HttpGeminiClient(
    apiKey: geminiApiKey,
    model: geminiModel,
  );
  final aiSummaryService = ServerAiSummaryService(
    store: store,
    geminiClient: geminiClient,
  );

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(
        createPayoutHandler(
          service,
          tokenVerifier: tokenVerifier,
          aiSummaryService: aiSummaryService,
          mode: mode,
        ),
      );

  final server = await shelf_io.serve(handler, host, port);
  stdout.writeln(
    'Ekub Hub Shelf server listening on http://${server.address.host}:${server.port} '
    '($modeDescription, aiConfigured=${geminiClient.isConfigured}, model=$geminiModel)',
  );
}

/// Merges optional local `.env` entries with [Platform.environment].
///
/// Process environment variables (e.g., Render Environment Variables) always
/// take precedence over local `.env` files.
Map<String, String> _loadEnvironment() {
  final merged = <String, String>{};
  final candidates = [File('.env'), File('server/.env')];
  for (final file in candidates) {
    if (!file.existsSync()) {
      continue;
    }
    for (final rawLine in file.readAsLinesSync()) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) {
        continue;
      }
      final idx = line.indexOf('=');
      if (idx <= 0) {
        continue;
      }
      final key = line.substring(0, idx).trim();
      var value = line.substring(idx + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      if (key.isNotEmpty && value.isNotEmpty) {
        merged[key] = value;
      }
    }
    break;
  }
  merged.addAll(Platform.environment);
  return merged;
}
