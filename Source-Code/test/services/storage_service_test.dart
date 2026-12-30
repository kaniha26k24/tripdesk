import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripdesk/models/expense.dart';
import 'package:tripdesk/models/trip.dart';
import 'package:tripdesk/services/storage_service.dart';

void main() {
  const tripsKey = 'tripdesk_trips_json';
  const expensesKey = 'tripdesk_expenses_json';
  const versionKey = 'tripdesk_storage_scheme_version';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('missing keys load as empty success', () async {
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final trips = await service.loadTrips();
    final expenses = await service.loadExpenses();

    expect(trips.isSuccess, isTrue);
    expect(trips.data, isEmpty);
    expect(expenses.isSuccess, isTrue);
    expect(expenses.data, isEmpty);
  });

  test('empty JSON list loads as empty success', () async {
    SharedPreferences.setMockInitialValues({tripsKey: '[]', expensesKey: '[]'});
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final trips = await service.loadTrips();
    final expenses = await service.loadExpenses();

    expect(trips.isSuccess, isTrue);
    expect(trips.data, isEmpty);
    expect(expenses.isSuccess, isTrue);
    expect(expenses.data, isEmpty);
  });

  test('malformed JSON returns failure and preserves raw backup', () async {
    SharedPreferences.setMockInitialValues({tripsKey: '{broken json'});
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final result = await service.loadTrips();

    expect(result.isFailure, isTrue);
    expect(result.data, isNull);
    expect(result.corruptRawPreserved, isTrue);
    expect(
      preferences.getKeys().where((key) => key.startsWith('tripdesk_corrupt_')),
      isNotEmpty,
    );
  });

  test('malformed item returns partial valid data and preserves raw', () async {
    final validTrip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    SharedPreferences.setMockInitialValues({
      tripsKey: jsonEncode([
        validTrip.toJson(),
        {'id': 123, 'name': null},
      ]),
    });
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final result = await service.loadTrips();

    expect(result.isPartial, isTrue);
    expect(result.data, hasLength(1));
    expect(result.data!.first.id, 'trip-1');
    expect(result.corruptRawPreserved, isTrue);
  });

  test('save and load trips and expenses round trip', () async {
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    final expense = Expense(
      id: 'expense-1',
      tripId: 'trip-1',
      category: ExpenseCategory.fuel,
      amountPaise: 125050,
      date: DateTime.utc(2026),
      note: 'Fuel',
    );

    final saved = await service.saveAll([trip], [expense]);
    final loaded = await service.loadAll();

    expect(saved.isSuccess, isTrue);
    expect(loaded.isSuccess, isTrue);
    expect(loaded.data!.trips.first.id, 'trip-1');
    expect(loaded.data!.expenses.first.amountPaise, 125050);
    expect(preferences.getString(versionKey), '1');
  });

  test('new service instance reloads saved data', () async {
    final preferences = await SharedPreferences.getInstance();
    final first = StorageService(preferences: preferences);
    final trip = Trip(
      id: 'trip-1',
      name: 'Office',
      origin: 'Home',
      destination: 'Office',
      startDate: DateTime.utc(2026),
      distanceKm: 10,
    );
    await first.saveTrips([trip]);

    final reopened = StorageService(preferences: preferences);
    final loaded = await reopened.loadTrips();

    expect(loaded.isSuccess, isTrue);
    expect(loaded.data!.single.id, 'trip-1');
  });

  test(
    'save preserves corrupt raw data before replacing with empty list',
    () async {
      SharedPreferences.setMockInitialValues({tripsKey: '{broken json'});
      final preferences = await SharedPreferences.getInstance();
      final service = StorageService(preferences: preferences);

      final saved = await service.saveTrips([]);
      final currentRaw = preferences.getString(tripsKey);
      final backupKeys = preferences.getKeys().where(
        (key) => key.startsWith('tripdesk_corrupt_'),
      );

      expect(saved.isSuccess, isTrue);
      expect(saved.corruptRawPreserved, isTrue);
      expect(currentRaw, '[]');
      expect(backupKeys, isNotEmpty);
    },
  );

  test('missing scheme version migrates to version 1', () async {
    SharedPreferences.setMockInitialValues({tripsKey: '[]', expensesKey: '[]'});
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final migrated = await service.migrateScheme();

    expect(migrated.isSuccess, isTrue);
    expect(preferences.getString(versionKey), '1');
  });

  test('newer scheme version returns failure', () async {
    SharedPreferences.setMockInitialValues({versionKey: '999'});
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final migrated = await service.migrateScheme();

    expect(migrated.isFailure, isTrue);
    expect(migrated.message, contains('newer'));
  });

  test('read exception returns failure without crashing', () async {
    final service = StorageService(store: ThrowingStore());

    final result = await service.loadTrips();

    expect(result.isFailure, isTrue);
    expect(result.message, contains('Unable to read'));
  });

  test('write exception returns failure without crashing', () async {
    final service = StorageService(store: ThrowingStore());

    final result = await service.saveTrips([]);

    expect(result.isFailure, isTrue);
    expect(result.message, contains('Unable to write'));
  });

  test('negative scheme version returns failure', () async {
    SharedPreferences.setMockInitialValues({versionKey: '-1'});
    final preferences = await SharedPreferences.getInstance();
    final service = StorageService(preferences: preferences);

    final migrated = await service.migrateScheme();

    expect(migrated.isFailure, isTrue);
    expect(migrated.message, contains('invalid'));
  });

  test(
    'loadAll returns partial recoverable expenses when trips fail',
    () async {
      SharedPreferences.setMockInitialValues({
        tripsKey: '{broken json',
        expensesKey: jsonEncode([
          Expense(
            id: 'expense-1',
            tripId: 'trip-1',
            category: ExpenseCategory.toll,
            amountPaise: 5000,
            date: DateTime.utc(2026),
          ).toJson(),
        ]),
      });
      final preferences = await SharedPreferences.getInstance();
      final service = StorageService(preferences: preferences);

      final loaded = await service.loadAll();

      expect(loaded.isPartial, isTrue);
      expect(loaded.data!.trips, isEmpty);
      expect(loaded.data!.expenses, hasLength(1));
      expect(loaded.data!.expenses.first.id, 'expense-1');
      expect(loaded.corruptRawPreserved, isTrue);
    },
  );
}

class ThrowingStore implements PreferencesStore {
  @override
  String? getString(String key) => throw Exception('Read failed');

  @override
  Future<bool> setString(String key, String value) async {
    throw Exception('Write failed');
  }
}
