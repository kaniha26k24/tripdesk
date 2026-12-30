// ignore_for_file: prefer_initializing_formals

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';
import '../models/trip.dart';
import 'storage_result.dart';

abstract interface class PreferencesStore {
  String? getString(String key);
  Future<bool> setString(String key, String value);
}

class SharedPreferencesStore implements PreferencesStore {
  SharedPreferencesStore(this.preferences);

  final SharedPreferences preferences;

  @override
  String? getString(String key) => preferences.getString(key);

  @override
  Future<bool> setString(String key, String value) =>
      preferences.setString(key, value);
}

class StoredTripDeskData {
  const StoredTripDeskData({required this.trips, required this.expenses});

  final List<Trip> trips;
  final List<Expense> expenses;
}

class StorageService {
  StorageService({
    SharedPreferences? preferences,
    PreferencesStore? store,
  }) : _store = store ??
            (preferences == null
                ? null
                : SharedPreferencesStore(preferences));

  static const int schemeVersion = 1;
  static const String _versionKey = 'tripdesk_storage_scheme_version';
  static const String _tripsKey = 'tripdesk_trips_json';
  static const String _expensesKey = 'tripdesk_expenses_json';
  static int _backupCounter = 0;

  PreferencesStore? _store;

  Future<PreferencesStore> _prefs() async {
    if (_store != null) return _store!;
    final preferences = await SharedPreferences.getInstance();
    return _store = SharedPreferencesStore(preferences);
  }

  Future<StorageResult<List<Trip>>> loadTrips() =>
      _loadList<Trip>(_tripsKey, Trip.fromJson, _validTrip, 'trip');

  Future<StorageResult<List<Expense>>> loadExpenses() =>
      _loadList<Expense>(
        _expensesKey,
        Expense.fromJson,
        _validExpense,
        'expense',
      );

  Future<StorageResult<StoredTripDeskData>> loadAll() async {
    final trips = await loadTrips();
    final expenses = await loadExpenses();
    if (trips.isFailure && expenses.isFailure) {
      return StorageResult(
        status: StorageStatus.failure,
        message: [
          if (trips.isFailure) trips.message,
          if (expenses.isFailure) expenses.message,
        ].join(' '),
        corruptRawPreserved:
            trips.corruptRawPreserved || expenses.corruptRawPreserved,
      );
    }
    final partial = trips.isPartial ||
        expenses.isPartial ||
        trips.isFailure ||
        expenses.isFailure;
    return StorageResult(
      status: partial ? StorageStatus.partial : StorageStatus.success,
      message: partial
          ? [
              if (trips.isPartial || trips.isFailure) trips.message,
              if (expenses.isPartial || expenses.isFailure) expenses.message,
            ].join(' ')
          : 'Data loaded successfully.',
      data: StoredTripDeskData(
        trips: trips.data ?? <Trip>[],
        expenses: expenses.data ?? <Expense>[],
      ),
      corruptRawPreserved:
          trips.corruptRawPreserved || expenses.corruptRawPreserved,
      migrationNeeded:
          trips.migrationNeeded || expenses.migrationNeeded,
    );
  }

  Future<StorageResult<void>> saveTrips(List<Trip> trips) =>
      _saveList(_tripsKey, trips, _validTrip, 'trip');

  Future<StorageResult<void>> saveExpenses(List<Expense> expenses) =>
      _saveList(_expensesKey, expenses, _validExpense, 'expense');

  Future<StorageResult<void>> saveAll(
    List<Trip> trips,
    List<Expense> expenses,
  ) async {
    final tripResult = await saveTrips(trips);
    if (tripResult.isFailure) return tripResult;
    final expenseResult = await saveExpenses(expenses);
    if (expenseResult.isFailure) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Trips saved, but expenses failed: ${expenseResult.message}',
        corruptRawPreserved: expenseResult.corruptRawPreserved,
      );
    }
    return StorageResult(
      status: StorageStatus.success,
      message: tripResult.corruptRawPreserved ||
              expenseResult.corruptRawPreserved
          ? 'All data saved. Corrupt raw data was preserved.'
          : 'All data saved successfully.',
      corruptRawPreserved: tripResult.corruptRawPreserved ||
          expenseResult.corruptRawPreserved,
    );
  }

  Future<StorageResult<int>> loadSchemeVersion() async {
    try {
      final preferences = await _prefs();
      final raw = preferences.getString(_versionKey);
      if (raw == null || raw.trim().isEmpty) {
        return const StorageResult(
          status: StorageStatus.success,
          message: 'Legacy storage without a scheme version.',
          data: 0,
          migrationNeeded: true,
        );
      }
      final version = int.tryParse(raw);
      if (version == null) {
        final backup = await _preserveRaw(
          _versionKey,
          raw,
          'Malformed storage scheme version.',
        );
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Scheme version malformed. Raw value preserved.'
              : 'Scheme version malformed and backup failed.',
          corruptRawPreserved: backup,
        );
      }
      return StorageResult(
        status: StorageStatus.success,
        message: 'Scheme version loaded.',
        data: version,
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to read scheme version: $error',
      );
    }
  }

  Future<StorageResult<void>> migrateScheme() async {
    final versionResult = await loadSchemeVersion();
    if (versionResult.isFailure) {
      return StorageResult(
        status: StorageStatus.failure,
        message: versionResult.message,
        corruptRawPreserved: versionResult.corruptRawPreserved,
      );
    }
    final version = versionResult.data ?? 0;
    if (version < 0) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Storage scheme version $version is invalid.',
      );
    }
    if (version == schemeVersion) {
      return const StorageResult(
        status: StorageStatus.success,
        message: 'Storage scheme is already current.',
      );
    }
    if (version > schemeVersion) {
      return StorageResult(
        status: StorageStatus.failure,
        message:
            'Scheme $version is newer than supported scheme $schemeVersion.',
      );
    }
    try {
      final preferences = await _prefs();
      final tripsRaw = preferences.getString(_tripsKey);
      final expensesRaw = preferences.getString(_expensesKey);
      if (!_validLegacyRaw(tripsRaw, _validTrip)) {
        final backup = await _preserveRaw(
          _tripsKey,
          tripsRaw ?? '',
          'Legacy trip data failed migration validation.',
        );
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Legacy trip data corrupt. Raw data preserved.'
              : 'Legacy trip data corrupt and backup failed.',
          corruptRawPreserved: backup,
        );
      }
      if (!_validLegacyRaw(expensesRaw, _validExpense)) {
        final backup = await _preserveRaw(
          _expensesKey,
          expensesRaw ?? '',
          'Legacy expense data failed migration validation.',
        );
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Legacy expense data corrupt. Raw data preserved.'
              : 'Legacy expense data corrupt and backup failed.',
          corruptRawPreserved: backup,
        );
      }
      final written =
          await preferences.setString(_versionKey, '$schemeVersion');
      return written
          ? const StorageResult(
              status: StorageStatus.success,
              message: 'Storage scheme migrated to version 1.',
            )
          : const StorageResult(
              status: StorageStatus.failure,
              message: 'Unable to write storage scheme version.',
            );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to migrate storage scheme: $error',
      );
    }
  }

  Future<StorageResult<List<T>>> _loadList<T>(
    String key,
    T Function(Map<String, Object?>) parse,
    bool Function(Map<String, Object?>) valid,
    String name,
  ) async {
    try {
      final preferences = await _prefs();
      final raw = preferences.getString(key);
      if (raw == null || raw.trim().isEmpty) {
        return StorageResult(
          status: StorageStatus.success,
          message: 'No $name data stored.',
          data: <T>[],
          migrationNeeded: await _migrationNeeded(),
        );
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        final backup =
            await _preserveRaw(key, raw, 'Stored $name data is not a list.');
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Stored $name data malformed. Raw data preserved.'
              : 'Stored $name data malformed and backup failed.',
          corruptRawPreserved: backup,
          migrationNeeded: await _migrationNeeded(),
        );
      }
      final validItems = <T>[];
      final corruptItems = <Object?>[];
      for (final item in decoded) {
        if (item is! Map) {
          corruptItems.add(item);
          continue;
        }
        final map = _map(item);
        if (map == null || !valid(map)) {
          corruptItems.add(item);
          continue;
        }
        validItems.add(parse(map));
      }
      if (corruptItems.isNotEmpty) {
        final backup = await _preserveRaw(
          key,
          raw,
          'Stored $name list contains malformed items.',
        );
        return StorageResult(
          status: StorageStatus.partial,
          message:
              'Loaded ${validItems.length} valid $name items. '
              '${corruptItems.length} malformed items preserved.',
          data: validItems,
          corruptRawPreserved: backup,
          migrationNeeded: await _migrationNeeded(),
        );
      }
      return StorageResult(
        status: StorageStatus.success,
        message: 'Loaded ${validItems.length} $name items.',
        data: validItems,
        migrationNeeded: await _migrationNeeded(),
      );
    } on FormatException catch (error) {
      final raw = await _readRaw(key);
      if (raw == null) {
        return StorageResult(
          status: StorageStatus.failure,
          message:
              'Stored $name JSON malformed. Raw data could not be re-read for backup.',
          migrationNeeded: await _migrationNeeded(),
        );
      }
      final backup = await _preserveRaw(
        key,
        raw,
        'Malformed JSON: $error',
      );
      return StorageResult(
        status: StorageStatus.failure,
        message: backup
            ? 'Stored $name JSON malformed. Raw data preserved.'
            : 'Stored $name JSON malformed and backup failed.',
        corruptRawPreserved: backup,
        migrationNeeded: await _migrationNeeded(),
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to read $name data: $error',
        migrationNeeded: await _migrationNeeded(),
      );
    }
  }

  Future<StorageResult<void>> _saveList<T>(
    String key,
    List<T> values,
    bool Function(Map<String, Object?>) valid,
    String name,
  ) async {
    try {
      final preferences = await _prefs();
      final existingRaw = preferences.getString(key);
      final existing = await _preserveExisting(
        key,
        existingRaw,
        valid,
        name,
      );
      if (existing.isFailure) return existing;
      final encoded = jsonEncode(values.map((value) {
        if (value is Trip) return value.toJson();
        if (value is Expense) return value.toJson();
        throw StateError('Unsupported storage value type.');
      }).toList());
      if (!await preferences.setString(key, encoded)) {
        return StorageResult(
          status: StorageStatus.failure,
          message: 'Unable to write $name data.',
          corruptRawPreserved: existing.corruptRawPreserved,
        );
      }
      if (!await preferences.setString(_versionKey, '$schemeVersion')) {
        return StorageResult(
          status: StorageStatus.failure,
          message: '$name data written, but scheme version failed.',
          corruptRawPreserved: existing.corruptRawPreserved,
        );
      }
      return StorageResult(
        status: StorageStatus.success,
        message: existing.corruptRawPreserved
            ? '$name data saved. Corrupt raw data preserved.'
            : '$name data saved successfully.',
        corruptRawPreserved: existing.corruptRawPreserved,
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to write $name data: $error',
      );
    }
  }

  Future<StorageResult<void>> _preserveExisting(
    String key,
    String? raw,
    bool Function(Map<String, Object?>) valid,
    String name,
  ) async {
    if (raw == null || raw.trim().isEmpty) {
      return const StorageResult(
        status: StorageStatus.success,
        message: 'No existing raw data.',
      );
    }
    if (_validLegacyRaw(raw, valid)) {
      return const StorageResult(
        status: StorageStatus.success,
        message: 'Existing raw data valid.',
      );
    }
    final backup = await _preserveRaw(
      key,
      raw,
      'Existing corrupt $name data replaced by a new save.',
    );
    return backup
        ? const StorageResult(
            status: StorageStatus.success,
            message: 'Existing corrupt raw data preserved.',
            corruptRawPreserved: true,
          )
        : StorageResult(
            status: StorageStatus.failure,
            message:
                'Existing corrupt $name data could not be preserved. Save aborted.',
          );
  }

  Future<bool> _preserveRaw(String key, String raw, String reason) async {
    try {
      final preferences = await _prefs();
      _backupCounter = (_backupCounter + 1) & 0xffff;
      final timestamp =
          DateTime.now().toUtc().microsecondsSinceEpoch.toRadixString(16);
      final counter = _backupCounter.toRadixString(16).padLeft(4, '0');
      final backupKey = 'tripdesk_corrupt_${key}_${timestamp}_$counter';
      return await preferences.setString(
        backupKey,
        jsonEncode({
          'reason': reason,
          'sourceKey': key,
          'preservedAt': DateTime.now().toUtc().toIso8601String(),
          'raw': raw,
        }),
      );
    } on Exception {
      return false;
    }
  }

  Future<String?> _readRaw(String key) async {
    try {
      final preferences = await _prefs();
      return preferences.getString(key);
    } on Exception {
      return null;
    }
  }

  Future<bool> _migrationNeeded() async =>
      (await loadSchemeVersion()).migrationNeeded;

  bool _validLegacyRaw(
    String? raw,
    bool Function(Map<String, Object?>) valid,
  ) {
    if (raw == null || raw.trim().isEmpty) return true;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return false;
      for (final item in decoded) {
        if (item is! Map) return false;
        final map = _map(item);
        if (map == null || !valid(map)) return false;
      }
      return true;
    } on FormatException {
      return false;
    }
  }

  Map<String, Object?>? _map(Map item) {
    try {
      return Map<String, Object?>.from(item);
    } on TypeError {
      return null;
    }
  }
}

bool _validTrip(Map<String, Object?> json) {
  if (json['id'] is! String || (json['id'] as String).trim().isEmpty) {
    return false;
  }
  for (final key in ['name', 'origin', 'destination']) {
    if (json[key] is! String || (json[key] as String).trim().isEmpty) {
      return false;
    }
  }
  if (json['startDate'] is! String) return false;
  try {
    DateTime.parse(json['startDate'] as String);
  } on FormatException {
    return false;
  }
  final distance = json['distanceKm'];
  return distance is num && distance.isFinite;
}

bool _validExpense(Map<String, Object?> json) {
  if (json['id'] is! String || (json['id'] as String).trim().isEmpty) {
    return false;
  }
  if (json['tripId'] is! String ||
      (json['tripId'] as String).trim().isEmpty) {
    return false;
  }
  final category = json['category'];
  if (category is! String ||
      !ExpenseCategory.values.any((value) => value.name == category)) {
    return false;
  }
  final amount = json['amountPaise'];
  if (amount is! int || amount < 0) return false;
  if (json['date'] is! String) return false;
  try {
    DateTime.parse(json['date'] as String);
  } on FormatException {
    return false;
  }
  final note = json['note'];
  return note == null || note is String;
}
