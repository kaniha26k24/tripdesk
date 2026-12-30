import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/screens/trips/add_edit_trip_screen.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  testWidgets('required fields and positive distance validation', (
    tester,
  ) async {
    final provider = TripProvider(storage: FakeTripStorage());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AddEditTripScreen()),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Add trip'));
    await tester.pump();
    expect(find.text('Enter a trip name.'), findsOneWidget);
    expect(find.text('Enter an origin.'), findsOneWidget);
    expect(find.text('Enter a destination.'), findsOneWidget);
    expect(find.text('Enter a distance greater than zero.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      '  Road trip  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Origin'),
      '  Home  ',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Destination'),
      '  Office  ',
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'Distance'), '0');
    await tester.tap(find.widgetWithText(FilledButton, 'Add trip'));
    await tester.pump();
    expect(find.text('Enter a distance greater than zero.'), findsOneWidget);
  });

  testWidgets('save error displays clear storage message', (tester) async {
    final storage = FakeTripStorage()
      ..saveResult = StorageResult(
        status: StorageStatus.failure,
        message: 'Write failed.',
      );
    final provider = TripProvider(storage: storage);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AddEditTripScreen()),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Road trip',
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

    expect(find.text('Could not save trip: Write failed.'), findsOneWidget);
  });

  testWidgets('edit preserves trip ID and expenses', (tester) async {
    final existingTrip = Trip(
      id: 'trip-1',
      name: 'Old name',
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
    final storage = FakeTripStorage()
      ..loadResult = StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [existingTrip], expenses: [expense]),
      );
    final provider = TripProvider(storage: storage);
    await provider.loadData();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AddEditTripScreen(tripId: 'trip-1')),
      ),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      '  Updated name  ',
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(provider.trips.single.id, 'trip-1');
    expect(provider.trips.single.name, 'Updated name');
    expect(provider.expenses.single.id, 'expense-1');
    expect(provider.expenses.single.tripId, 'trip-1');
  });

  testWidgets('repeated save tap is prevented', (tester) async {
    final storage = FakeTripStorage();
    storage.saveCompleter = Completer<StorageResult<void>>();
    final provider = TripProvider(storage: storage);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: AddEditTripScreen()),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Trip name'),
      'Road trip',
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
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Saving...'));
    await tester.pump();

    expect(storage.saveCalls, 1);
    storage.saveCompleter!.complete(
      const StorageResult(status: StorageStatus.success, message: 'Saved.'),
    );
    await tester.pumpAndSettle();
  });
}

class FakeTripStorage extends StorageService {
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
