import 'package:connect/features/matching/data/in_memory_matching_repository.dart';
import 'package:connect/features/matching/presentation/match_notification_card.dart';
import 'package:connect/features/matching/presentation/matching_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('displays partner tastes and updates on Run Daily Match', (
      tester,
      ) async {
    final fixedNow = DateTime.utc(2026, 12, 10, 12, 0);
    final controller = MatchingController(
      repository: InMemoryMatchingRepository(clock: () => fixedNow),
      userId: 'demo-user-us',
      clock: () => fixedNow,
    );
    await controller.loadActiveMatch();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: controller,
            builder: (context, _) =>
                MatchNotificationCard(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Yuki'), findsOneWidget);
    expect(
      find.textContaining('Kafka on the Shore', findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text('Run Daily Match'));
    await tester.pumpAndSettle();

    expect(find.text('Lucas'), findsOneWidget);
    expect(
      find.textContaining('Daily matching ran: 1 new match(es) created.'),
      findsOneWidget,
    );

    controller.dispose();
  });
}