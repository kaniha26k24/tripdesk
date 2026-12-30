import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/screens/expenses/add_edit_expense_screen.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  testWidgets('valid rupees convert accurately to paise', (tester) async {
    final storage = FakeExpenseStorage()
      ..loadResult = _loadedTrip();
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: ExpenseFormScreen(tripId: 'trip-1'),
        ),
      ),
    );

    await tester.tap(
      find.byType(DropdownButtonFormField<ExpenseCategory>),
    );
    await tester.pump();
    await tester.tap(find.text('Fuel'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '12.34',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
    await tester.pumpAndSettle();

    expect(provider.expenses, hasLength(1));
    expect(provider.expenses.first.category, ExpenseCategory.fuel);
    expect(provider.expenses.first.amountPaise, 1234);
    expect(provider.expenses.first.tripId, 'trip-1');
  });

  testWidgets('rejects blank zero negative nonnumeric and excessive values',
      (tester) async {
    final storage = FakeExpenseStorage()
      ..loadResult = _loadedTrip();
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: ExpenseFormScreen(tripId: 'trip-1'),
        ),
      ),
    );

    final amount = find.widgetWithText(TextFormField, 'Amount');
    await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
    await tester.pump();
    expect(find.text('Enter an amount.'), findsOneWidget);

    for (final value in ['0', '-1', 'abc', '12.345', '10000000.01']) {
      await tester.enterText(amount, value);
      await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
      await tester.pump();
      expect(
        find.textContaining(
          value == '0'
              ? 'greater than zero'
              : value == '10000000.01'
                  ? 'too large'
                  : value == '-1'
                      ? 'up to 2 decimal'
                      : value == 'abc'
                          ? 'up to 2 decimal'
                          : 'up to 2 decimal',
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('editing preserves expense ID and trip ID', (tester) async {
    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.toll,
      amountPaise: 5000,
      date: DateTime.utc(2026),
    );
    final storage = FakeExpenseStorage()
      ..loadResult = _loadedTrip(expenses: [expense]);
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: ExpenseFormScreen(
            tripId: 'trip-1',
            expenseId: 'expense-1',
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '75.25',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();

    expect(provider.expenses.single.id, 'expense-1');
    expect(provider.expenses.single.tripId, 'trip-1');
    expect(provider.expenses.single.amountPaise, 7525);
  });

  testWidgets('repeated save tap is prevented', (tester) async {
    final storage = FakeExpenseStorage()
      ..loadResult = _loadedTrip();
    storage.saveCompleter = Completer<StorageResult<void>>();
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: ExpenseFormScreen(tripId: 'trip-1'),
        ),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '10',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Add expense'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Saving...'));
    await tester.pump();

    expect(storage.saveCalls, 1);
    storage.saveCompleter!.complete(
      const StorageResult(
        status: StorageStatus.success,
        message: 'Saved.',
      ),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('small phone keyboard and large font remain usable',
      (tester) async {
    final storage = FakeExpenseStorage()
      ..loadResult = _loadedTrip();
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 568),
          viewInsets: EdgeInsets.only(bottom: 300),
          textScaler: TextScaler.linear(2),
        ),
        child: ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(
            home: ExpenseFormScreen(tripId: 'trip-1'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Add expense'), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

StorageResult<StoredTripDeskData> _loadedTrip({
  List<Expense> expenses = const [],
}) {
  final trip = Trip(
    id: 'trip-1',
    name: 'Office',
    origin: 'Home',
    destination: 'Office',
    startDate: DateTime.utc(2026),
    distanceKm: 10,
  );
  return StorageResult(
    status: StorageStatus.success,
    message: 'Loaded.',
    data: StoredTripDeskData(trips: [trip], expenses: expenses),
  );
}

class FakeExpenseStorage extends StorageService {
  StorageResult<StoredTripDeskData> loadResult = StorageResult(
    status: StorageStatus.success,
    message: 'Loaded.',
    data: StoredTripDeskData(trips: [], expenses: []),
  );
  StorageResult<void> saveResult = const StorageResult(
    status: StorageStatus.success,
    message: 'Saved.',
  );
  Completer<StorageResult<void>>? saveCompleter;
  int saveCalls = 0;

  @override
  Future<StorageResult<StoredTripDeskData>> loadAll() async => loadResult;

  @override
  Future<StorageResult<void>> saveAll(
    List<Trip> trips,
    List<Expense> expenses,
  ) {
    saveCalls++;
    if (saveCompleter != null) return saveCompleter!.future;
    return Future.value(saveResult);
  }
}
