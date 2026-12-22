import 'dart:io';

import 'package:ekub_hub_server/ekub_hub_server.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main(List<String> args) async {
  final env = Platform.environment;
  final port = int.tryParse(env['PORT'] ?? '') ?? 8080;
  final host = env['HOST'] ?? '0.0.0.0';
  final projectId = env['FIREBASE_PROJECT_ID'] ?? 'ekub-hub-ab37a';
  final emulatorHost = env['FIRESTORE_EMULATOR_HOST'];
  final useInMemory = args.contains('--in-memory');

  final EqubDataStore store;
  final bool allowDevUserHeader;
  final String modeDescription;

  if (useInMemory) {
    store = InMemoryEqubDataStore.seeded();
    allowDevUserHeader = true;
    modeDescription = 'in-memory seeded demo data';
  } else {
    final fsStore = FirestoreRestDataStore(
      projectId: projectId,
      emulatorHost: emulatorHost,
    );
    store = fsStore;
    allowDevUserHeader = fsStore.isEmulator;
    modeDescription = fsStore.isEmulator
        ? 'Firestore emulator at $emulatorHost (project: $projectId)'
        : 'live Firestore (project: $projectId)';
  }

  final service = PayoutService(store);
  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(
        createPayoutHandler(
          service,
          allowDevUserHeader: allowDevUserHeader,
          expectedProjectId: allowDevUserHeader ? null : projectId,
        ),
      );

  final server = await shelf_io.serve(handler, host, port);
  stdout.writeln(
    'Ekub Hub Shelf server listening on http://${server.address.host}:${server.port} ($modeDescription)',
  );
}
