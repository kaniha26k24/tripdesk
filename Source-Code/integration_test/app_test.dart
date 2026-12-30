import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripdesk/main.dart';
import 'package:tripdesk/app.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/providers/trip_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('main user journey', (tester) async {
    await tester.pumpWidget(const TripdeskRoot());
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Add trip'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Office journey',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Origin'),
      'Home',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Destination'),
      'Office',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Distance'),
      '100',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add trip'));
    await tester.pumpAndSettle();
    expect(find.text('Office journey'), findsOneWidget);

    await tester.tap(find.text('Office journey'));
    await tester.pumpAndSettle();
    expect(find.text('Home → Office'), findsOneWidget);

    await _addExpense(tester, category: null, amount: '10');
    await _addExpense(tester, category: 'Fuel', amount: '20');
    await _addExpense(tester, category: 'Parking', amount: '30');
    await _addExpense(tester, category: 'Other', amount: '40');

    expect(find.text('₹100.00'), findsWidgets);
    expect(find.textContaining('toll'), findsOneWidget);
    expect(find.textContaining('fuel'), findsOneWidget);
    expect(find.textContaining('parking'), findsOneWidget);
    expect(find.textContaining('other'), findsOneWidget);

    await tester.tap(find.byTooltip('Trip summary'));
    await tester.pumpAndSettle();
    expect(find.text('₹100.00'), findsWidgets);
    expect(find.text('₹1.00/km'), findsOneWidget);
    expect(find.text('4 expenses'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('₹20.00'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '25.50',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('₹105.50'), findsWidgets);

    await tester.tap(find.byTooltip('Delete expense').first);
    await tester.pump();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('₹95.50'), findsWidgets);

    await tester.tap(find.byTooltip('Edit trip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Updated journey',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Updated journey'), findsOneWidget);

    await tester.tap(find.text('Delete trip and expenses'));
    await tester.pump();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No trips yet'), findsOneWidget);

    final context = tripdeskNavigatorKey.currentContext!;
    final provider = context.read<TripProvider>();
    expect(provider.trips, isEmpty);
    expect(provider.expenses, isEmpty);
  });

  testWidgets('test environment reopen restores saved trip', (tester) async {
    await tester.pumpWidget(const TripdeskRoot());
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FloatingActionButton, 'Add trip'),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Reopen trip',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Origin'),
      'Home',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Destination'),
      'Office',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Distance'),
      '25',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add trip'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const TripdeskRoot());
    await tester.pumpAndSettle();

    expect(find.text('Reopen trip'), findsOneWidget);
  });
}

Future<void> _addExpense(
  WidgetTester tester, {
  required String? category,
  required String amount,
}) async {
  await tester.tap(find.widgetWithText(FloatingActionButton, 'Add expense'));
  await tester.pumpAndSettle();
  if (category != null) {
    await tester.tap(
      find.byType(DropdownButtonFormField<ExpenseCategory>),
    );
    await tester.pump();
    await tester.tap(find.text(category).last);
    await tester.pump();
  }
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Amount'),
    amount,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
  await tester.pumpAndSettle();
}
