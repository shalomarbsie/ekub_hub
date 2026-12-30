import 'package:drift/native.dart';
import 'package:ekub_hub/core/demo/demo_ids.dart';
import 'package:ekub_hub/features/auth/presentation/providers/session_provider.dart';
import 'package:ekub_hub/features/equbs/data/local_equb_database.dart';
import 'package:ekub_hub/features/equbs/presentation/equb_screens.dart';
import 'package:ekub_hub/features/equbs/presentation/providers/equb_cache_providers.dart';
import 'package:ekub_hub/features/invitations/presentation/join_equb_screen.dart';
import 'package:ekub_hub/features/payouts/presentation/payout_draw_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const brandSeed = Color(0xFF14533C);
  final lightTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: brandSeed),
    useMaterial3: true,
  );
  final darkTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: brandSeed,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
  );

  Future<void> pumpHarness(
    WidgetTester tester, {
    required Widget child,
    required Size size,
    required ThemeData theme,
    double textScale = 1.0,
    bool signInAsOrganizer = true,
  }) async {
    final db = LocalEqubDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [localEqubDatabaseProvider.overrideWithValue(db)],
        child: _SessionStarter(
          signInAsOrganizer: signInAsOrganizer,
          child: MaterialApp(
            theme: theme,
            builder: (context, widget) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(textScale),
              ),
              child: widget!,
            ),
            home: Scaffold(body: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in [360.0, 900.0]) {
    testWidgets(
      'EqubDetailsScreen has no overflow at ${width.toInt()}px and 2.0x text scale',
      (tester) async {
        await pumpHarness(
          tester,
          size: Size(width, 800),
          theme: lightTheme,
          textScale: 2.0,
          child: const EqubDetailsScreen(equbId: DemoIds.merchantEqubId),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Merchant Equb'), findsOneWidget);
      },
    );

    testWidgets(
      'PayoutDrawScreen has no overflow at ${width.toInt()}px and 2.0x text scale',
      (tester) async {
        await pumpHarness(
          tester,
          size: Size(width, 800),
          theme: lightTheme,
          textScale: 2.0,
          child: const PayoutDrawScreen(
            equbId: DemoIds.merchantEqubId,
            roundId: DemoIds.merchantRoundId,
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Payout & draw'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('run-draw-button')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('run-draw-button')), findsOneWidget);
      },
    );

    testWidgets(
      'JoinEqubScreen has no overflow at ${width.toInt()}px and 2.0x text scale',
      (tester) async {
        await pumpHarness(
          tester,
          size: Size(width, 800),
          theme: lightTheme,
          textScale: 2.0,
          signInAsOrganizer: false,
          child: const JoinEqubScreen(),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('QR Scanner & Join'), findsOneWidget);
      },
    );
  }

  for (final entry in {'light': lightTheme, 'dark': darkTheme}.entries) {
    testWidgets(
      'EqubDetailsScreen meets tap-target, label, and contrast guidelines (${entry.key})',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHarness(
          tester,
          size: const Size(412, 915),
          theme: entry.value,
          child: const EqubDetailsScreen(equbId: DemoIds.merchantEqubId),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );

    testWidgets(
      'PayoutDrawScreen meets tap-target, label, and contrast guidelines (${entry.key})',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHarness(
          tester,
          size: const Size(412, 915),
          theme: entry.value,
          child: const PayoutDrawScreen(
            equbId: DemoIds.merchantEqubId,
            roundId: DemoIds.merchantRoundId,
          ),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );

    testWidgets(
      'JoinEqubScreen meets tap-target, label, and contrast guidelines (${entry.key})',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHarness(
          tester,
          size: const Size(412, 915),
          theme: entry.value,
          signInAsOrganizer: false,
          child: const JoinEqubScreen(),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      },
    );
  }
}

class _SessionStarter extends ConsumerStatefulWidget {
  const _SessionStarter({
    required this.signInAsOrganizer,
    required this.child,
  });

  final bool signInAsOrganizer;
  final Widget child;

  @override
  ConsumerState<_SessionStarter> createState() => _SessionStarterState();
}

class _SessionStarterState extends ConsumerState<_SessionStarter> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref
            .read(sessionProvider.notifier)
            .signInAsDemo(
              widget.signInAsOrganizer
                  ? DemoIds.organizerUserId
                  : DemoIds.prospectUserId,
            );
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

