import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dhaila_mar/app.dart';

void main() {
  testWidgets('splash screen hands off to the main menu', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: DhailaMarApp()),
    );

    expect(find.text('THE GAME OF TENS'), findsOneWidget);
    expect(find.text('SHUFFLING THE CARDS'), findsOneWidget);
    expect(find.text('SHUFFLING THE DECK'), findsNothing);
    expect(find.text('4 PLAYERS'), findsNothing);
    expect(find.text('Quick Play'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    expect(find.text('Quick Play'), findsOneWidget);
    expect(find.text('Play with Friends'), findsOneWidget);
    expect(find.text('4'), findsNothing);
    expect(find.text('PLAYERS'), findsNothing);
    expect(find.text('2'), findsNothing);
    expect(find.text('TEAMS'), findsNothing);
    expect(find.text('13'), findsNothing);
    expect(find.text('TRICKS'), findsNothing);
    expect(find.text('PHASE 3'), findsNothing);
    expect(find.text('v1.0.0 · PHASE 3 BUILD'), findsNothing);

    final profileIcon = find.byTooltip('Profile');
    expect(profileIcon, findsOneWidget);
    expect(tester.getRect(profileIcon).right, greaterThan(350));
  });

  testWidgets('Quick Play opens the table and Friends stays gated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: DhailaMarApp()),
    );
    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pumpAndSettle();

    final friends = tester.widget<InkWell>(
      find
          .ancestor(
            of: find.text('Play with Friends'),
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(friends.onTap, isNull);

    await tester.tap(find.text('Quick Play'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('QUICK PLAY'), findsOneWidget);
    expect(find.text('ROUND 1'), findsOneWidget);
  });
}
