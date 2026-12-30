import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/screens/home/trip_home_screen.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  testWidgets('empty state shows Add trip action', (tester) async {
    final storage = FakeHomeStorage();
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TripHomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('No trips yet'), findsOneWidget);
    expect(find.text('Add trip'), findsWidgets);
  });

  testWidgets('trips are newest first and show total', (tester) async {
    final older = Trip(
      id: 'older',
      name: 'Older trip',
      origin: 'A',
      destination: 'B',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final newer = Trip(
      id: 'newer',
      name: 'Newer trip',
      origin: 'C',
      destination: 'D',
      startDate: DateTime.utc(2026, 2),
      distanceKm: 20,
    );
    final storage = FakeHomeStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [older, newer], expenses: []),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TripHomeScreen()),
      ),
    );
    await tester.pump();

    expect(
      tester.getTopLeft(find.text('Newer trip')).dy,
      lessThan(tester.getTopLeft(find.text('Older trip')).dy),
    );
    expect(find.text('₹0.00'), findsWidgets);
  });

  testWidgets('error state shows Retry', (tester) async {
    final storage = FakeHomeStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.failure,
        message: 'Read failed.',
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: TripHomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Trips could not be loaded'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('case-insensitive search does not modify saved trips', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Client Visit',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final storage = FakeHomeStorage()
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
        child: const MaterialApp(home: TripHomeScreen()),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'oFfIcE');
    await tester.pump();
    expect(find.text('Client Visit'), findsOneWidget);
    expect(provider.trips, hasLength(1));
    expect(provider.trips.first.id, 'trip-1');

    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pump();
    expect(find.text('No trips found'), findsOneWidget);
    expect(find.text('Clear search'), findsOneWidget);
    expect(provider.trips, hasLength(1));

    await tester.tap(find.text('Clear search'));
    await tester.pump();
    expect(find.text('Client Visit'), findsOneWidget);
    expect(provider.trips, hasLength(1));
  });

  testWidgets('delete confirmation warns expenses are deleted', (tester) async {
    final trip = Trip(
      id: 'trip-1',
      name: 'Road trip',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 5000,
      date: DateTime.utc(2026),
    );
    final storage = FakeHomeStorage()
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
        child: const MaterialApp(home: TripHomeScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Delete trip'));
    await tester.pump();
    expect(find.text('Delete trip?'), findsOneWidget);
    expect(
      find.text(
        'Delete "Road trip"? Its expenses will also be deleted. '
        'This cannot be undone.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(provider.trips, isEmpty);
    expect(provider.expenses, isEmpty);
  });
}

class FakeHomeStorage extends StorageService {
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
