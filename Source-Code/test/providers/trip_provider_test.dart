import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/providers/trip_provider.dart';
import 'package:tripdesk/services/storage_result.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  final tripA = Trip(
    id: 'trip-a',
    name: 'Office',
    origin: 'Home',
    destination: 'Office',
    startDate: DateTime.utc(2026),
    distanceKm: 100,
  );
  final tripB = Trip(
    id: 'trip-b',
    name: 'Client',
    origin: 'Office',
    destination: 'Client',
    startDate: DateTime.utc(2026, 1, 2),
    distanceKm: 50,
  );
  final fuel = Expense(
    id: 'expense-fuel',
    tripId: 'trip-a',
    category: ExpenseCategory.fuel,
    amountPaise: 20000,
    date: DateTime.utc(2026),
  );
  final toll = Expense(
    id: 'expense-toll',
    tripId: 'trip-a',
    category: ExpenseCategory.toll,
    amountPaise: 10000,
    date: DateTime.utc(2026),
  );

  test('loadData exposes loading, loaded and error states', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadCompleter =
        Completer<StorageResult<StoredTripDeskData>>();

    final future = provider.loadData();
    expect(provider.isLoading, isTrue);
    storage.loadCompleter!.complete(
      StorageResult(
        status: StorageStatus.success,
        message: 'Loaded.',
        data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
      ),
    );
    await future;

    expect(provider.isLoaded, isTrue);
    expect(provider.trips, hasLength(1));
    expect(provider.expenses, hasLength(1));

    storage.loadCompleter = null;
    storage.loadResult = StorageResult(
      status: StorageStatus.failure,
      message: 'Read failed.',
    );
    await provider.loadData();
    expect(provider.hasError, isTrue);
    expect(provider.errorMessage, 'Read failed.');
  });

  test('add, update and delete trip persist consistent state', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();

    expect((await provider.addTrip(tripB)).isSuccess, isTrue);
    expect(provider.trips.map((item) => item.id), contains('trip-b'));

    final updated = tripB.copyWith(name: 'Updated client');
    expect((await provider.updateTrip(updated)).isSuccess, isTrue);
    expect(provider.trips.singleWhere((item) => item.id == 'trip-b').name,
        'Updated client');

    expect((await provider.deleteTrip('trip-b')).isSuccess, isTrue);
    expect(provider.trips.any((item) => item.id == 'trip-b'), isFalse);
  });

  test('expense validation and delete trip cascade', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();

    final missingTripExpense = Expense(
      id: 'expense-missing',
      tripId: 'missing',
      category: ExpenseCategory.parking,
      amountPaise: 100,
      date: DateTime.utc(2026),
    );
    final invalid = await provider.addExpense(missingTripExpense);
    expect(invalid.isFailure, isTrue);
    expect(provider.expenses, hasLength(1));

    expect((await provider.addExpense(toll)).isSuccess, isTrue);
    expect(provider.expenses, hasLength(2));

    final updatedToll = toll.copyWith(amountPaise: 15000);
    expect((await provider.updateExpense(updatedToll)).isSuccess, isTrue);
    expect(provider.expenses.singleWhere((item) => item.id == toll.id).amountPaise,
        15000);

    expect((await provider.deleteExpense(toll.id)).isSuccess, isTrue);
    expect(provider.expenses.any((item) => item.id == toll.id), isFalse);

    expect((await provider.addExpense(toll)).isSuccess, isTrue);
    expect((await provider.deleteTrip(tripA.id)).isSuccess, isTrue);
    expect(provider.trips.any((item) => item.id == tripA.id), isFalse);
    expect(provider.expenses.any((item) => item.tripId == tripA.id), isFalse);
  });

  test('failed persistence leaves state unchanged', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();
    storage.saveResult = StorageResult(
      status: StorageStatus.failure,
      message: 'Write failed.',
    );

    final result = await provider.addTrip(tripB);

    expect(result.isFailure, isTrue);
    expect(provider.trips, hasLength(1));
    expect(provider.trips.first.id, tripA.id);
    expect(provider.errorMessage, 'Write failed.');
  });

  test('delete wrong trip and failed delete preserve expense', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();

    final wrongTrip = await provider.deleteExpense(
      fuel.id,
      tripId: 'trip-b',
    );
    expect(wrongTrip.isFailure, isTrue);
    expect(provider.expenses.single.id, fuel.id);

    storage.saveResult = StorageResult(
      status: StorageStatus.failure,
      message: 'Write failed.',
    );
    final failedDelete = await provider.deleteExpense(fuel.id);
    expect(failedDelete.isFailure, isTrue);
    expect(provider.expenses.single.id, fuel.id);
    expect(provider.pendingDeletedExpense, isNull);
  });

  test('undo restores deleted expense and pending copy', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();

    expect((await provider.deleteExpense(fuel.id)).isSuccess, isTrue);
    expect(provider.expenses, isEmpty);
    expect(provider.pendingDeletedExpense?.id, fuel.id);

    expect((await provider.undoDeleteExpense()).isSuccess, isTrue);
    expect(provider.expenses.single.id, fuel.id);
    expect(provider.pendingDeletedExpense, isNull);
  });

  test('undo failure keeps pending deleted expense', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [tripA], expenses: [fuel]),
    );
    await provider.loadData();

    expect((await provider.deleteExpense(fuel.id)).isSuccess, isTrue);
    storage.saveResult = StorageResult(
      status: StorageStatus.failure,
      message: 'Undo write failed.',
    );
    final undone = await provider.undoDeleteExpense();

    expect(undone.isFailure, isTrue);
    expect(provider.expenses, isEmpty);
    expect(provider.pendingDeletedExpense?.id, fuel.id);
  });

  test('duplicate submission is prevented', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [], expenses: []),
    );
    await provider.loadData();
    storage.saveCompleter = Completer<StorageResult<void>>();

    final first = provider.addTrip(tripA);
    final second = await provider.addTrip(tripA);

    expect(second.isFailure, isTrue);
    expect(second.message, contains('already in progress'));
    expect(storage.saveCalls, 1);
    storage.saveCompleter!.complete(
      const StorageResult(
        status: StorageStatus.success,
        message: 'Saved.',
      ),
    );
    expect((await first).isSuccess, isTrue);
  });

  test('summary calculations are correct and zero-safe', () async {
    final storage = FakeStorageService();
    final provider = TripProvider(storage: storage);
    final parking = Expense(
      id: 'expense-parking',
      tripId: tripA.id,
      category: ExpenseCategory.parking,
      amountPaise: 5000,
      date: DateTime.utc(2026),
    );
    final other = Expense(
      id: 'expense-other',
      tripId: tripA.id,
      category: ExpenseCategory.other,
      amountPaise: 5000,
      date: DateTime.utc(2026),
    );
    storage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(
        trips: [tripA],
        expenses: [fuel, toll, parking, other],
      ),
    );
    await provider.loadData();

    expect(provider.tripTotalPaise(tripA.id), 40000);
    expect(provider.categoryTotals(tripA.id)[ExpenseCategory.fuel], 20000);
    expect(provider.categoryTotals(tripA.id)[ExpenseCategory.toll], 10000);
    expect(provider.categoryTotals(tripA.id)[ExpenseCategory.parking], 5000);
    expect(provider.categoryTotals(tripA.id)[ExpenseCategory.other], 5000);
    expect(provider.expenseCount(tripA.id), 4);
    expect(provider.highestExpense(tripA.id)?.id, fuel.id);
    expect(provider.costPerKilometrePaise(tripA.id), 400);
    expect(provider.categoryPercentage(tripA.id, ExpenseCategory.toll), 25);
    expect(provider.categoryPercentage('missing', ExpenseCategory.toll), 0);

    final zeroTrip = tripA.copyWith(id: 'zero', distanceKm: 0);
    final zeroStorage = FakeStorageService();
    zeroStorage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [zeroTrip], expenses: []),
    );
    final zeroProvider = TripProvider(storage: zeroStorage);
    await zeroProvider.loadData();
    expect(zeroProvider.costPerKilometrePaise(zeroTrip.id), isNull);
    expect(zeroProvider.categoryPercentage(zeroTrip.id, ExpenseCategory.toll), 0);

    final invalidTrip = tripA.copyWith(id: 'invalid', distanceKm: double.nan);
    final invalidStorage = FakeStorageService();
    invalidStorage.loadResult = StorageResult(
      status: StorageStatus.success,
      message: 'Loaded.',
      data: StoredTripDeskData(trips: [invalidTrip], expenses: []),
    );
    final invalidProvider = TripProvider(storage: invalidStorage);
    await invalidProvider.loadData();
    expect(invalidProvider.costPerKilometrePaise(invalidTrip.id), isNull);
  });
}

class FakeStorageService extends StorageService {
  StorageResult<StoredTripDeskData> loadResult = StorageResult(
    status: StorageStatus.success,
    message: 'Loaded.',
    data: StoredTripDeskData(trips: [], expenses: []),
  );
  StorageResult<void> saveResult = const StorageResult(
    status: StorageStatus.success,
    message: 'Saved.',
  );
  Completer<StorageResult<StoredTripDeskData>>? loadCompleter;
  Completer<StorageResult<void>>? saveCompleter;
  int saveCalls = 0;

  @override
  Future<StorageResult<StoredTripDeskData>> loadAll() {
    if (loadCompleter != null) return loadCompleter!.future;
    return Future.value(loadResult);
  }

  @override
  Future<StorageResult<void>> saveAll(
    List<Trip> trips,
    List<Expense> expenses,
  ) {
    saveCalls++;
    if (saveCompleter != null) return saveCompleter!.future;
    return Future.value(saveResult);
  }

  @override
  Future<StorageResult<void>> migrateScheme() async =>
      const StorageResult(
        status: StorageStatus.success,
        message: 'Migrated.',
      );
}

