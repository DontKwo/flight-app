import 'package:flight_app/calculator/calculator_page.dart';
import 'package:flight_app/data/sectional_chart.dart';
import 'package:flight_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the expired chart cycle and missing hazards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      FlightApp(
        now: () => DateTime.utc(2027, 2, 18, 9, 1),
        loadChart: (AssetBundle _) async => SectionalChart(
          title: 'Seattle test chart',
          effectiveUtc: DateTime.utc(2026, 12, 24, 9, 1),
          expiresUtc: DateTime.utc(2027, 2, 18, 9, 1),
          south: 47.15,
          west: -122.70,
          north: 47.99,
          east: -121.64,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Expired chart'), findsOneWidget);
    expect(find.text('Expires 2027-02-18 09:01 UTC'), findsOneWidget);
    expect(
      find.textContaining('NOTAMs and traffic are unavailable'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Calculator'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Flight calculator'), findsOneWidget);
  });

  testWidgets('opens the bundled region and searches fictional airports', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      FlightApp(
        now: () => DateTime.utc(2027, 2, 18, 9, 1),
        loadChart: (AssetBundle _) async => throw StateError('Chart missing'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Regions & airports'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Central Puget Sound'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fictional airport data'), findsOneWidget);

    final Finder search = find.byType(TextField);
    await tester.enterText(search, '  inlet  demo-01 ');
    await tester.pumpAndSettle();
    expect(find.text('Alder Inlet'), findsOneWidget);
    expect(find.text('Cedar Basin'), findsNothing);
    await tester.tap(find.text('Alder Inlet'));
    await tester.pumpAndSettle();
    expect(find.text('Runway 08/26: 2600 ft, turf'), findsOneWidget);
    expect(find.text('Fuel: unavailable'), findsOneWidget);
    expect(find.text('Frequencies: unavailable'), findsOneWidget);

    await tester.tap(find.text('Back to results'));
    await tester.pumpAndSettle();
    expect(find.text('  inlet  demo-01 '), findsOneWidget);
    await tester.enterText(search, 'KSEA');
    await tester.pumpAndSettle();
    expect(
      find.text('No fictional airports match this search.'),
      findsOneWidget,
    );
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cedar Basin'));
    await tester.pumpAndSettle();
    expect(find.text('Runway data: unavailable'), findsOneWidget);

    await tester.tap(find.text('Back to results'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to regions'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Regional downloads are unavailable.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Sectional chart unavailable.'), findsOneWidget);
  });

  testWidgets(
    'calculates with units and clears a result when an input changes',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: CalculatorPage())),
      );

      final Finder fields = find.byType(TextFormField);
      final List<String> entries = <String>['98', '100', '10', '45'];
      for (final (int index, String entry) in entries.indexed) {
        await tester.ensureVisible(fields.at(index));
        await tester.enterText(fields.at(index), entry);
      }
      final Finder calculate = find.widgetWithText(FilledButton, 'Calculate');
      await tester.ensureVisible(calculate);
      await tester.tap(calculate);
      await tester.pumpAndSettle();
      expect(
        find.text('Cruise plus reserve: 17.3 US gallons.'),
        findsOneWidget,
      );

      await tester.ensureVisible(fields.at(1));
      await tester.enterText(fields.at(1), '0');
      await tester.pumpAndSettle();
      expect(find.textContaining('Cruise plus reserve'), findsNothing);
      await tester.ensureVisible(calculate);
      await tester.tap(calculate);
      await tester.pumpAndSettle();
      expect(
        find.text('Ground speed must be greater than zero.'),
        findsOneWidget,
      );
    },
  );
}
