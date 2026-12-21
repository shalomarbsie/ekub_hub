import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'firebase_options.dart';

import 'features/auth/presentation/providers/auth_session_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');
  const emulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  if (useFirebaseEmulator) {
    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8081);
  }

  runApp(
    ProviderScope(
      overrides: [firebaseAuthEnabledProvider.overrideWithValue(true)],
      child: const EqubHubApp(),
    ),
  );
}

class EqubHubApp extends StatelessWidget {
  const EqubHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(title: 'Equb Hub', routerConfig: appRouter);
  }
}
