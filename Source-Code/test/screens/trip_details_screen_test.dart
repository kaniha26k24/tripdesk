import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/screens/trips/trip_details_screen.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  testWidgets('shows trip summary and only trip expenses', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office trip',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 100,
    );
    final otherTrip = trip.copyWith(id: 'trip-2', name: 'Other trip');
    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 20000,
      date: DateTime.utc(2026),
    );
    final otherExpense = Expense(
      id: 'expense-2',
      tripId: 'trip-2',
      category: ExpenseCategory.toll,
      amountPaise: 99999,
      date: DateTime.utc(2026),
    );
    final storage = FakeDetailsStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(
          trips: [trip, otherTrip],
          expenses: [expense, otherExpense],
        ),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripDetailsScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Office trip'), findsOneWidget);
    expect(find.text('Home → Office'), findsOneWidget);
    expect(find.text('₹200.00'), findsWidgets);
    expect(find.text('₹2.00/km'), findsOneWidget);
    expect(find.textContaining('fuel'), findsOneWidget);
    expect(find.text('toll'), findsNothing);
    expect(find.text('₹999.99'), findsNothing);
  });

  testWidgets('missing trip shows unavailable screen', (tester) async {
    final provider = TripProvider(storage: FakeDetailsStorage());
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripDetailsScreen(tripId: 'missing'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('This trip no longer exists.'), findsOneWidget);
    expect(find.text('Go to Home'), findsOneWidget);
  });

  testWidgets('expense delete updates screen and provider', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office trip',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 100,
    );
    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 20000,
      date: DateTime.utc(2026),
    );
    final storage = FakeDetailsStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: [expense]),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripDetailsScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Delete expense'));
    await tester.pump();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(provider.expenses, isEmpty);
    expect(find.text('No expenses yet.'), findsOneWidget);
    expect(find.text('₹0.00'), findsWidgets);
  });

  testWidgets('expense add and edit update the mounted details screen',
      (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office trip',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 100,
    );
    final storage = FakeDetailsStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [trip], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripDetailsScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 10000,
      date: DateTime.utc(2026),
    );
    await provider.addExpense(expense);
    await tester.pump();
    expect(find.text('₹100.00'), findsWidgets);
    expect(find.textContaining('fuel'), findsOneWidget);

    final updated = expense.copyWith(
      category: ExpenseCategory.parking,
      amountPaise: 15000,
    );
    await provider.updateExpense(updated);
    await tester.pump();
    expect(find.text('₹150.00'), findsWidgets);
    expect(find.textContaining('parking'), findsOneWidget);
    expect(find.textContaining('fuel'), findsNothing);
  });

  testWidgets('category filter changes visible list only', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Office trip',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 100,
    );
    final fuel = Expense(
      id: 'expense-fuel',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 10000,
      date: DateTime.utc(2026),
    );
    final toll = Expense(
      id: 'expense-toll',
      tripId: 'trip-1',
      category: ExpenseCategory.toll,
      amountPaise: 5000,
      date: DateTime.utc(2026),
    );
    final storage = FakeDetailsStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(
          trips: [trip],
          expenses: [fuel, toll],
        ),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(
          home: TripDetailsScreen(tripId: 'trip-1'),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(
      find.widgetWithText(ChoiceChip, 'Fuel'),
    );
    await tester.pump();
    expect(find.textContaining('fuel'), findsOneWidget);
    expect(find.textContaining('toll'), findsNothing);
    expect(provider.expenses, hasLength(2));
    expect(provider.tripTotalPaise('trip-1'), 15000);

    await tester.tap(
      find.widgetWithText(ChoiceChip, 'Parking'),
    );
    await tester.pump();
    expect(find.text('No expenses in this category.'), findsOneWidget);
    expect(provider.expenses, hasLength(2));
    expect(provider.tripTotalPaise('trip-1'), 15000);
  });
}

class FakeDetailsStorage extends StorageService {
  StorageResult<StoredTripDeskData> loadResult = StorageResult(
    status: StorageStatus.success,
    message: 'Loaded.',
    data: StoredTripDeskData(trips: [], expenses: []),
  );

  @override
  Future<StorageResult<StoredTripDeskData>> loadAll() async => loadResult;

  @override
  Future<StorageResult<void>> saveAll(
    List<Trip> trips,
    List<Expense> expenses,
  ) async =>
      const StorageResult(
        status: StorageStatus.success,
        message: 'Saved.',
      );
}
