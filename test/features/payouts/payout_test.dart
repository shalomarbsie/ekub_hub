import 'dart:async';
import 'dart:math';

import 'package:ekub_hub/core/demo/demo_ids.dart';
import 'package:ekub_hub/features/auth/presentation/providers/session_provider.dart';
import 'package:ekub_hub/features/contributions/presentation/contribution_providers.dart';
import 'package:ekub_hub/features/equbs/domain/membership.dart';
import 'package:ekub_hub/features/payouts/data/in_memory_payout_repository.dart';
import 'package:ekub_hub/features/payouts/domain/payout_draw.dart';
import 'package:ekub_hub/features/payouts/domain/payout_repository.dart';
import 'package:ekub_hub/features/payouts/presentation/payout_draw_screen.dart';
import 'package:ekub_hub/features/payouts/presentation/payout_providers.dart';
import 'package:ekub_hub/main.dart';
import 'package:ekub_hub/features/payouts/data/rest_payout_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Payout readiness and draw providers', () {
    test('loads seeded Family winner history and Merchant live readiness', () {
      final container = ProviderContainer.test();

      final familyReadiness = container.read(
        payoutReadinessProvider((
          equbId: DemoIds.familyEqubId,
          roundId: DemoIds.familyRoundId,
        )),
      )!;
      expect(familyReadiness.currentRoundDraw?.winnerName, 'Demo Member');
      expect(familyReadiness.pastDraws, hasLength(2));
      expect(familyReadiness.pastDraws.first.draw.periodNumber, 2);
      expect(familyReadiness.pastDraws.last.winnerName, 'Demo Organizer');
      expect(familyReadiness.eligibleMembers, isEmpty);
      expect(familyReadiness.isReadyForDraw, isFalse);

      final merchantReadiness = container.read(
        payoutReadinessProvider((
          equbId: DemoIds.merchantEqubId,
          roundId: DemoIds.merchantRoundId,
        )),
      )!;
      expect(merchantReadiness.totalActiveMembers, 2);
      expect(merchantReadiness.approvedCount, 1);
      expect(merchantReadiness.notSubmittedCount, 1);
      expect(merchantReadiness.isContributionComplete, isFalse);
      expect(merchantReadiness.isReadyForDraw, isFalse);
      expect(merchantReadiness.eligibleMembers, hasLength(1));
      expect(
        merchantReadiness.eligibleMembers.single.membership.id,
        DemoIds.merchantMemberMembershipId,
      );
      expect(merchantReadiness.pastDraws, hasLength(1));
    });

    test(
      'enforces organizer, contribution readiness, and single-draw guards',
      () {
        final container = ProviderContainer.test();
        final session = container.read(sessionProvider.notifier);
        final payouts = container.read(payoutDrawsProvider.notifier);

        expect(
          () => payouts.runDraw(
            equbId: DemoIds.merchantEqubId,
            roundId: DemoIds.merchantRoundId,
          ),
          throwsA(isA<PayoutValidationException>()),
        );

        session.signInAsDemo(DemoIds.memberUserId);
        expect(
          () => payouts.runDraw(
            equbId: DemoIds.merchantEqubId,
            roundId: DemoIds.merchantRoundId,
          ),
          throwsA(isA<PayoutValidationException>()),
        );

        session.signInAsDemo(DemoIds.organizerUserId);
        expect(
          () => payouts.runDraw(
            equbId: DemoIds.merchantEqubId,
            roundId: DemoIds.merchantRoundId,
          ),
          throwsA(isA<PayoutValidationException>()),
        );
      },
    );

    test('flips ready after contribution approval and executes draw once', () {
      final container = ProviderContainer.test();
      final session = container.read(sessionProvider.notifier);
      final contributions = container.read(contributionsProvider.notifier);
      final payouts = container.read(payoutDrawsProvider.notifier);

      session.signInAsDemo(DemoIds.memberUserId);
      final pending = contributions.submitContributionForCurrentUser(
        equbId: DemoIds.merchantEqubId,
        roundId: DemoIds.merchantRoundId,
        declaredAmount: 2000,
      );

      session.signInAsDemo(DemoIds.organizerUserId);
      expect(
        container
            .read(
              payoutReadinessProvider((
                equbId: DemoIds.merchantEqubId,
                roundId: DemoIds.merchantRoundId,
              )),
            )!
            .isReadyForDraw,
        isFalse,
      );

      contributions.approveContribution(
        equbId: DemoIds.merchantEqubId,
        contributionId: pending.id,
      );

      final readyState = container.read(
        payoutReadinessProvider((
          equbId: DemoIds.merchantEqubId,
          roundId: DemoIds.merchantRoundId,
        )),
      )!;
      expect(readyState.isContributionComplete, isTrue);
      expect(readyState.isReadyForDraw, isTrue);

      final result = payouts.runDraw(
        equbId: DemoIds.merchantEqubId,
        roundId: DemoIds.merchantRoundId,
      );
      expect(result.selectedWinnerMemberId, DemoIds.merchantMemberMembershipId);

      final postDraw = container.read(
        payoutReadinessProvider((
          equbId: DemoIds.merchantEqubId,
          roundId: DemoIds.merchantRoundId,
        )),
      )!;
      expect(postDraw.currentRoundDraw?.winnerName, 'Demo Member');
      expect(postDraw.pastDraws, hasLength(2));
      expect(postDraw.eligibleMembers, isEmpty);
      expect(postDraw.isReadyForDraw, isFalse);

      expect(
        () => payouts.runDraw(
          equbId: DemoIds.merchantEqubId,
          roundId: DemoIds.merchantRoundId,
        ),
        throwsA(isA<PayoutValidationException>()),
      );
    });

    test('resets eligible rotation turns once all active members have won', () {
      final repo = InMemoryPayoutRepository(
        random: Random(0),
        initialDraws: [
          PayoutDraw(
            id: 'draw-m-1',
            equbId: DemoIds.merchantEqubId,
            cyclePeriodId: 'round-merchant-01',
            periodNumber: 1,
            eligibleMemberIds: const [
              DemoIds.merchantOrganizerMembershipId,
              DemoIds.merchantMemberMembershipId,
            ],
            selectedWinnerMemberId: DemoIds.merchantOrganizerMembershipId,
            drawnAt: DateTime.utc(2026, 11, 8),
          ),
          PayoutDraw(
            id: 'draw-m-2',
            equbId: DemoIds.merchantEqubId,
            cyclePeriodId: 'round-merchant-02',
            periodNumber: 2,
            eligibleMemberIds: const [DemoIds.merchantMemberMembershipId],
            selectedWinnerMemberId: DemoIds.merchantMemberMembershipId,
            drawnAt: DateTime.utc(2026, 11, 15),
          ),
        ],
      );
      final container = ProviderContainer.test(
        overrides: [payoutRepositoryProvider.overrideWithValue(repo)],
      );

      final readiness = container.read(
        payoutReadinessProvider((
          equbId: DemoIds.merchantEqubId,
          roundId: DemoIds.merchantRoundId,
        )),
      )!;
      expect(readiness.eligibleMembers, hasLength(2));
      expect(readiness.pastDraws, hasLength(2));
    });
  });

  group('PayoutDrawScreen widget tests', () {
    testWidgets(
      'shows member-only wait state on open round and winner history on Family Equb',
      (tester) async {
        final container = ProviderContainer.test();
        container
            .read(sessionProvider.notifier)
            .signInAsDemo(DemoIds.memberUserId);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.merchantEqubId,
                  roundId: DemoIds.merchantRoundId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Waiting for contributions'), findsOneWidget);
        expect(find.text('Run draw'), findsNothing);
        expect(
          find.textContaining('only the group organizer can run the draw'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.familyEqubId,
                  roundId: DemoIds.familyRoundId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Round 2 winner'), findsOneWidget);
        expect(find.text('Past winners (2)'), findsOneWidget);
        expect(find.text('Back to Equb'), findsOneWidget);
      },
    );

    testWidgets(
      'updates live from Waiting -> Ready -> Winner across Contributions and Payouts',
      (tester) async {
        await tester.pumpWidget(const ProviderScope(child: EqubHubApp()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Sign in as Member'));
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Merchant Equb'));
        await _tapVisible(tester, find.text('Contribution Submission'));

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('send-for-review-button')),
        );

        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Sign in as Organizer'));
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Merchant Equb'));
        await _tapVisible(tester, find.text('Payout & Draw'));

        expect(find.text('Waiting for contributions'), findsOneWidget);
        final disabledButton = tester.widget<FilledButton>(
          find.byKey(const ValueKey('run-draw-button')),
        );
        expect(disabledButton.onPressed, isNull);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Contribution Review'));
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('approve-btn-contrib-100')),
        );

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        await _tapVisible(tester, find.text('Payout & Draw'));

        expect(find.text('Ready for draw'), findsOneWidget);
        final enabledButton = tester.widget<FilledButton>(
          find.byKey(const ValueKey('run-draw-button')),
        );
        expect(enabledButton.onPressed, isNotNull);

        await _tapVisible(
          tester,
          find.byKey(const ValueKey('run-draw-button')),
        );

        expect(find.text('Round 3 winner'), findsOneWidget);
        expect(find.text('Past winners (2)'), findsOneWidget);
        expect(find.text('Back to Equb'), findsOneWidget);
      },
    );
  });

  group('PayoutDrawScreen REST mode widget tests', () {
    testWidgets('shows the production configuration error without Retry', (
      tester,
    ) async {
      final container = ProviderContainer.test(
        overrides: [
          useRestPayoutsProvider.overrideWithValue(true),
          payoutAuthTokenGetterProvider.overrideWithValue(() async => 'tok'),
          shelfBaseUrlProvider.overrideWith(
            (ref) => defaultShelfBaseUrl(flavor: 'production', configured: ''),
          ),
        ],
      );
      container
          .read(sessionProvider.notifier)
          .signInAsDemo(DemoIds.organizerUserId);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: PayoutDrawScreen(
                equbId: DemoIds.merchantEqubId,
                roundId: DemoIds.merchantRoundId,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Production payouts require an HTTPS SHELF_BASE_URL.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('payout-retry-button')), findsNothing);
    });
    testWidgets(
      'shows loading, retryable error, recovers on Retry, and executes draw',
      (tester) async {
        final fakeRepo = _FakeRestPayoutRepository();
        final container = ProviderContainer.test(
          overrides: [
            useRestPayoutsProvider.overrideWithValue(true),
            payoutRepositoryProvider.overrideWithValue(fakeRepo),
            payoutAuthTokenGetterProvider.overrideWithValue(() async => 'tok'),
          ],
        );
        container
            .read(sessionProvider.notifier)
            .signInAsDemo(DemoIds.organizerUserId);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.merchantEqubId,
                  roundId: DemoIds.merchantRoundId,
                ),
              ),
            ),
          ),
        );

        // Initial frame shows loading state while REST future is pending.
        expect(find.text('Checking payout readiness...'), findsOneWidget);

        // Complete with a retryable service error.
        fakeRepo.pendingReadiness.completeError(
          const PayoutServiceException('Server offline. Try again.'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payout service unavailable'), findsOneWidget);
        expect(find.text('Server offline. Try again.'), findsOneWidget);

        // Retry succeeds with ready state.
        fakeRepo.nextReadiness = _readyMerchantSnapshot();
        fakeRepo.pendingReadiness = Completer<PayoutReadiness>();
        await tester.tap(find.byKey(const ValueKey('payout-retry-button')));
        await tester.pump();
        fakeRepo.pendingReadiness.complete(fakeRepo.nextReadiness!);
        await tester.pumpAndSettle();

        expect(find.text('Ready for draw'), findsOneWidget);

        // Tap Run draw -> completes and refreshes readiness with winner banner.
        fakeRepo.nextReadiness = _postDrawMerchantSnapshot();
        fakeRepo.pendingReadiness = Completer<PayoutReadiness>()
          ..complete(fakeRepo.nextReadiness!);
        await _tapVisible(
          tester,
          find.byKey(const ValueKey('run-draw-button')),
        );

        expect(find.text('Round 3 winner'), findsOneWidget);
        expect(find.text('Past winners (0)'), findsOneWidget);
        expect(find.text('No past payout draws yet.'), findsOneWidget);
        expect(fakeRepo.executeDrawCalls, 1);
      },
    );

    testWidgets(
      're-fetches fresh readiness when reopening screen after approval',
      (tester) async {
        final fakeRepo = _FakeRestPayoutRepository();
        final container = ProviderContainer.test(
          overrides: [
            useRestPayoutsProvider.overrideWithValue(true),
            payoutRepositoryProvider.overrideWithValue(fakeRepo),
            payoutAuthTokenGetterProvider.overrideWithValue(() async => 'tok'),
          ],
        );
        container
            .read(sessionProvider.notifier)
            .signInAsDemo(DemoIds.organizerUserId);

        // First visit: 0 of 1 approved (waiting).
        fakeRepo.pendingReadiness.complete(_waitingSingleMemberSnapshot());
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.merchantEqubId,
                  roundId: DemoIds.merchantRoundId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Waiting for contributions'), findsOneWidget);
        expect(fakeRepo.fetchReadinessCalls, 1);

        // Navigate away (disposes PayoutDrawScreen and autoDispose providers).
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(home: Scaffold(body: SizedBox())),
          ),
        );
        await tester.pumpAndSettle();

        // Contribution gets approved, then user reopens PayoutDrawScreen.
        fakeRepo.pendingReadiness = Completer<PayoutReadiness>()
          ..complete(_readyMerchantSnapshot());
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.merchantEqubId,
                  roundId: DemoIds.merchantRoundId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakeRepo.fetchReadinessCalls, 2);
        expect(find.text('Ready for draw'), findsOneWidget);
      },
    );

    testWidgets(
      'surfaces clear session-expired message when auth token refresh fails',
      (tester) async {
        final fakeRepo = _FakeRestPayoutRepository();
        final container = ProviderContainer.test(
          overrides: [
            useRestPayoutsProvider.overrideWithValue(true),
            payoutRepositoryProvider.overrideWithValue(fakeRepo),
            payoutAuthTokenGetterProvider.overrideWithValue(
              () async => throw const PayoutValidationException(
                'Your sign-in session expired. Please sign out and sign in again.',
              ),
            ),
          ],
        );
        container
            .read(sessionProvider.notifier)
            .signInAsDemo(DemoIds.organizerUserId);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: Scaffold(
                body: PayoutDrawScreen(
                  equbId: DemoIds.merchantEqubId,
                  roundId: DemoIds.merchantRoundId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Your sign-in session expired. Please sign out and sign in again.',
          ),
          findsOneWidget,
        );
        expect(fakeRepo.fetchReadinessCalls, 0);
      },
    );
  });
}

class _FakeRestPayoutRepository implements PayoutRepository {
  Completer<PayoutReadiness> pendingReadiness = Completer<PayoutReadiness>();
  PayoutReadiness? nextReadiness;
  int fetchReadinessCalls = 0;
  int executeDrawCalls = 0;

  @override
  Future<PayoutReadiness> fetchReadiness({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  }) {
    fetchReadinessCalls++;
    return pendingReadiness.future;
  }

  @override
  Future<PayoutDraw> executeDrawAsync({
    required String equbId,
    required String roundId,
    String? userId,
    String? authToken,
  }) async {
    executeDrawCalls++;
    return PayoutDraw(
      id: roundId,
      equbId: equbId,
      cyclePeriodId: roundId,
      periodNumber: 3,
      eligibleMemberIds: const [DemoIds.merchantMemberMembershipId],
      selectedWinnerMemberId: DemoIds.merchantMemberMembershipId,
      drawnAt: DateTime.utc(2026, 12, 21, 12),
    );
  }

  @override
  Future<List<PayoutHistoryItem>> fetchDrawsForEqub({
    required String equbId,
    String? userId,
    String? authToken,
  }) async => const [];

  @override
  PayoutDraw executeDraw({
    required String equbId,
    required String cyclePeriodId,
    required int periodNumber,
    required List<String> eligibleMemberIds,
  }) => throw UnsupportedError('Not used in REST mode');

  @override
  List<PayoutDraw> getAllDraws() => const [];

  @override
  PayoutDraw? getDrawForRound({
    required String equbId,
    required String cyclePeriodId,
  }) => null;

  @override
  List<PayoutDraw> getDrawsForEqub(String equbId) => const [];
}

PayoutReadiness _waitingSingleMemberSnapshot() {
  return const PayoutReadiness(
    totalActiveMembers: 1,
    approvedCount: 0,
    pendingCount: 0,
    rejectedCount: 0,
    notSubmittedCount: 1,
    isContributionComplete: false,
    eligibleMembers: [
      PayoutMemberInfo(
        membership: Membership(
          id: DemoIds.merchantOrganizerMembershipId,
          equbId: DemoIds.merchantEqubId,
          userId: DemoIds.organizerUserId,
          role: MembershipRole.organizer,
          status: MembershipStatus.active,
        ),
        memberName: 'Demo Organizer',
        hasWonInCycle: false,
      ),
    ],
    pastDraws: [],
  );
}

PayoutReadiness _readyMerchantSnapshot() {
  return const PayoutReadiness(
    totalActiveMembers: 2,
    approvedCount: 2,
    pendingCount: 0,
    rejectedCount: 0,
    notSubmittedCount: 0,
    isContributionComplete: true,
    eligibleMembers: [
      PayoutMemberInfo(
        membership: Membership(
          id: DemoIds.merchantMemberMembershipId,
          equbId: DemoIds.merchantEqubId,
          userId: DemoIds.memberUserId,
          role: MembershipRole.member,
          status: MembershipStatus.active,
        ),
        memberName: 'Demo Member',
        hasWonInCycle: false,
      ),
    ],
    pastDraws: [],
  );
}

PayoutReadiness _postDrawMerchantSnapshot() {
  final draw = PayoutDraw(
    id: DemoIds.merchantRoundId,
    equbId: DemoIds.merchantEqubId,
    cyclePeriodId: DemoIds.merchantRoundId,
    periodNumber: 3,
    eligibleMemberIds: const [DemoIds.merchantMemberMembershipId],
    selectedWinnerMemberId: DemoIds.merchantMemberMembershipId,
    drawnAt: DateTime.utc(2026, 12, 21, 12),
  );
  final item = PayoutHistoryItem(draw: draw, winnerName: 'Demo Member');
  return PayoutReadiness(
    totalActiveMembers: 2,
    approvedCount: 2,
    pendingCount: 0,
    rejectedCount: 0,
    notSubmittedCount: 0,
    isContributionComplete: true,
    eligibleMembers: const [],
    pastDraws: const [],
    currentRoundDraw: item,
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
