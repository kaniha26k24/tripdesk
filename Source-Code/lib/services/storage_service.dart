import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';
import '../models/trip.dart';
import 'storage_result.dart';

class StoredTripDeskData {
  const StoredTripDeskData({
    required this.trips,
    required this.expenses,
  });

  final List<Trip> trips;
  final List<Expense> expenses;
}

class StorageService {
  StorageService({SharedPreferences? preferences})
      : _preferences = preferences;

  static const int schemeVersion = 1;
  static const String _schemeVersionKey =
      'tripdesk_storage_scheme_version';
  static const String _tripsKey = 'tripdesk_trips_json';
  static const String _expensesKey = 'tripdesk_expenses_json';
  static int _backupCounter = 0;

  SharedPreferences? _preferences;

  Future<SharedPreferences> _prefs() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  Future<StorageResult<List<Trip>>> loadTrips() async {
    return _loadList<Trip>(
      key: _tripsKey,
      parseItem: Trip.fromJson,
      isValidItem: _isValidTripJson,
      itemName: 'trip',
    );
  }

  Future<StorageResult<List<Expense>>> loadExpenses() async {
    return _loadList<Expense>(
      key: _expensesKey,
      parseItem: Expense.fromJson,
      isValidItem: _isValidExpenseJson,
      itemName: 'expense',
    );
  }

  Future<StorageResult<StoredTripDeskData>> loadAll() async {
    final tripsResult = await loadTrips();
    final expensesResult = await loadExpenses();

    if (tripsResult.isFailure || expensesResult.isFailure) {
      final messages = [
        if (tripsResult.isFailure) tripsResult.message,
        if (expensesResult.isFailure) expensesResult.message,
      ];
      return StorageResult(
        status: StorageStatus.failure,
        message: messages.join(' '),
        corruptRawPreserved:
            tripsResult.corruptRawPreserved ||
            expensesResult.corruptRawPreserved,
      );
    }

    final trips = tripsResult.data ?? <Trip>[];
    final expenses = expensesResult.data ?? <Expense>[];
    final partial =
        tripsResult.isPartial || expensesResult.isPartial;
    final messages = [
      if (tripsResult.isPartial) tripsResult.message,
      if (expensesResult.isPartial) expensesResult.message,
    ];
    return StorageResult(
      status: partial ? StorageStatus.partial : StorageStatus.success,
      message: partial ? messages.join(' ') : 'Data loaded successfully.',
      data: StoredTripDeskData(trips: trips, expenses: expenses),
      corruptRawPreserved:
          tripsResult.corruptRawPreserved ||
          expensesResult.corruptRawPreserved,
      migrationNeeded:
          tripsResult.migrationNeeded ||
          expensesResult.migrationNeeded,
    );
  }

  Future<StorageResult<void>> saveTrips(List<Trip> trips) async {
    return _saveList(
      key: _tripsKey,
      values: trips,
      itemName: 'trip',
      isValidItem: _isValidTripJson,
    );
  }

  Future<StorageResult<void>> saveExpenses(List<Expense> expenses) async {
    return _saveList(
      key: _expensesKey,
      values: expenses,
      itemName: 'expense',
      isValidItem: _isValidExpenseJson,
    );
  }

  Future<StorageResult<void>> saveAll(
    List<Trip> trips,
    List<Expense> expenses,
  ) async {
    final tripsResult = await saveTrips(trips);
    if (tripsResult.isFailure) return tripsResult;

    final expensesResult = await saveExpenses(expenses);
    if (expensesResult.isFailure) {
      return StorageResult(
        status: StorageStatus.failure,
        message:
            'Trips were saved, but expenses failed: ${expensesResult.message}',
        corruptRawPreserved: expensesResult.corruptRawPreserved,
      );
    }

    final preserved =
        tripsResult.corruptRawPreserved ||
        expensesResult.corruptRawPreserved;
    return StorageResult(
      status: StorageStatus.success,
      message: preserved
          ? 'All data saved. Corrupt raw data was preserved in backup keys.'
          : 'All data saved successfully.',
      corruptRawPreserved: preserved,
    );
  }

  Future<StorageResult<int>> loadSchemeVersion() async {
    try {
      final preferences = await _prefs();
      final raw = preferences.getString(_schemeVersionKey);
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
          key: _schemeVersionKey,
          raw: raw,
          reason: 'Malformed storage scheme version.',
        );
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Storage scheme version is malformed. Raw value was preserved.'
              : 'Storage scheme version is malformed and backup failed.',
          corruptRawPreserved: backup,
        );
      }
      return StorageResult(
        status: StorageStatus.success,
        message: 'Storage scheme version loaded.',
        data: version,
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to read storage scheme version: $error',
      );
    }
  }

  Future<StorageResult<void>> migrateScheme() async {
    final versionResult = await loadSchemeVersion();
    if (versionResult.isFailure) return versionResult;
    final version = versionResult.data ?? 0;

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
            'Storage scheme $version is newer than supported scheme $schemeVersion.',
      );
    }

    try {
      final preferences = await _prefs();
      final tripsRaw = preferences.getString(_tripsKey);
      final expensesRaw = preferences.getString(_expensesKey);
      final hasTrips = tripsRaw != null && tripsRaw.trim().isNotEmpty;
      final hasExpenses =
          expensesRaw != null && expensesRaw.trim().isNotEmpty;

      if (hasTrips) {
        final validation = _validateRawList(
          raw: tripsRaw,
          isValidItem: _isValidTripJson,
          itemName: 'trip',
        );
        if (!validation.isValid) {
          final backup = await _preserveRaw(
            key: _tripsKey,
            raw: tripsRaw,
            reason: 'Legacy trip data failed migration validation.',
          );
          return StorageResult(
            status: StorageStatus.failure,
            message: backup
                ? 'Legacy trip data is corrupt. Raw data was preserved.'
                : 'Legacy trip data is corrupt and backup failed.',
            corruptRawPreserved: backup,
          );
        }
      }

      if (hasExpenses) {
        final validation = _validateRawList(
          raw: expensesRaw,
          isValidItem: _isValidExpenseJson,
          itemName: 'expense',
        );
        if (!validation.isValid) {
          final backup = await _preserveRaw(
            key: _expensesKey,
            raw: expensesRaw,
            reason: 'Legacy expense data failed migration validation.',
          );
          return StorageResult(
            status: StorageStatus.failure,
            message: backup
                ? 'Legacy expense data is corrupt. Raw data was preserved.'
                : 'Legacy expense data is corrupt and backup failed.',
            corruptRawPreserved: backup,
          );
        }
      }

      final written =
          await preferences.setString(_schemeVersionKey, '$schemeVersion');
      if (!written) {
        return const StorageResult(
          status: StorageStatus.failure,
          message: 'Unable to write storage scheme version.',
        );
      }
      return const StorageResult(
        status: StorageStatus.success,
        message: 'Storage scheme migrated to version 1.',
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
+        message: 'Unable to migrate storage scheme: $error',
      );
    }
  }

  Future<StorageResult<List<T>>> _loadList<T>({
    required String key,
    required T Function(Map<String, Object?>) parseItem,
    required bool Function(Map<String, Object?>) isValidItem,
    required String itemName,
  }) async {
    try {
      final preferences = await _prefs();
      final raw = preferences.getString(key);
      if (raw == null || raw.trim().isEmpty) {
        return StorageResult(
          status: StorageStatus.success,
          message: 'No $itemName data was stored.',
          data: <T>[],
          migrationNeeded: await _migrationNeeded(),
        );
      }

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        final backup = await _preserveRaw(
          key: key,
          raw: raw,
          reason: 'Stored $itemName data is not a JSON list.',
        );
        return StorageResult(
          status: StorageStatus.failure,
          message: backup
              ? 'Stored $itemName data is malformed. Raw data was preserved.'
              : 'Stored $itemName data is malformed and backup failed.',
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
        final map = Map<String, Object?>.from(item);
        if (!isValidItem(map)) {
          corruptItems.add(item);
          continue;
        }
        validItems.add(parseItem(map));
      }

      if (corruptItems.isNotEmpty) {
        final backup = await _preserveRaw(
          key: key,
          raw: raw,
          reason: 'Stored $itemName list contains malformed items.',
        );
        return StorageResult(
          status: StorageStatus.partial,
          message:
              'Loaded ${validItems.length} valid $itemName items. '
              '${corruptItems.length} malformed items were preserved.',
          data: validItems,
          corruptRawPreserved: backup,
          migrationNeeded: await _migrationNeeded(),
        );
      }

      return StorageResult(
        status: StorageStatus.success,
        message: 'Loaded ${validItems.length} $itemName items.',
        data: validItems,
        migrationNeeded: await _migrationNeeded(),
      );
    } on FormatException catch (error) {
      final raw = _readRaw(key);
      final backup = await _preserveRaw(
        key: key,
        raw: await raw ?? '',
        reason: 'Malformed JSON: $error',
      );
      return StorageResult(
        status: StorageStatus.failure,
        message: backup
            ? 'Stored $itemName JSON is malformed. Raw data was preserved.'
            : 'Stored $itemName JSON is malformed and backup failed.',
        corruptRawPreserved: backup,
        migrationNeeded: await _migrationNeeded(),
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to read $itemName data: $error',
        migrationNeeded: await _migrationNeeded(),
      );
    }
  }

  Future<StorageResult<void>> _saveList<T>({
    required String key,
    required List<T> values,
    required String itemName,
    required bool Function(Map<String, Object?>) isValidItem,
  }) async {
    try {
      final preferences = await _prefs();
      final existingRaw = preferences.getString(key);
      final preserveResult =
          await _preserveExistingCorruptRaw(
        key: key,
        raw: existingRaw,
        isValidItem: isValidItem,
        itemName: itemName,
      );
      if (!preserveResult.isSuccess) return preserveResult;

      final encoded = jsonEncode(
        values.map((value) {
          if (value is Trip) return value.toJson();
          if (value is Expense) return value.toJson();
          throw StateError('Unsupported storage value type.');
        }).toList(),
      );
      final written = await preferences.setString(key, encoded);
      if (!written) {
        return StorageResult(
          status: StorageStatus.failure,
          message: 'Unable to write $itemName data.',
          corruptRawPreserved: preserveResult.corruptRawPreserved,
        );
      }
      final versionWritten =
          await preferences.setString(_schemeVersionKey, '$schemeVersion');
      if (!versionWritten) {
        return StorageResult(
          status: StorageStatus.failure,
          message:
              '$itemName data was written, but storage scheme version failed.',
          corruptRawPreserved: preserveResult.corruptRawPreserved,
        );
      }
      return StorageResult(
        status: StorageStatus.success,
        message: preserveResult.corruptRawPreserved
            ? '$itemName data saved. Corrupt raw data was preserved.'
            : '$itemName data saved successfully.',
        corruptRawPreserved: preserveResult.corruptRawPreserved,
      );
    } on Exception catch (error) {
      return StorageResult(
        status: StorageStatus.failure,
        message: 'Unable to write $itemName data: $error',
      );
    }
  }

  Future<StorageResult<void>> _preserveExistingCorruptRaw({
    required String key,
    required String? raw,
    required bool Function(Map<String, Object?>) isValidItem,
    required String itemName,
  }) async {
    if (raw == null || raw.trim().isEmpty) {
      return const StorageResult(
        status: StorageStatus.success,
        message: 'No existing raw data.',
      );
    }
    final validation = _validateRawList(
      raw: raw,
      isValidItem: isValidItem,
      itemName: itemName,
    );
    if (validation.isValid) {
      return const StorageResult(
        status: StorageStatus.success,
        message: 'Existing raw data is valid.',
      );
    }
    final backup = await _preserveRaw(
      key: key,
      raw: raw,
      reason: 'Existing corrupt $itemName data was replaced by a new save.',
    );
    if (!backup) {
      return StorageResult(
        status: StorageStatus.failure,
        message:
            'Existing corrupt $itemName data could not be preserved. Save aborted.',
      );
    }
    return StorageResult(
      status: StorageStatus.success,
      message: 'Existing corrupt raw data was preserved.',
      corruptRawPreserved: true,
    );
  }

  Future<bool> _preserveRaw({
    required String key,
    required String raw,
    required String reason,
  }) async {
    try {
      final preferences = await _prefs();
      _backupCounter = (_backupCounter + 1) & 0xffff;
      final timestamp =
          DateTime.now().toUtc().microsecondsSinceEpoch.toRadixString(16);
      final counter =
          _backupCounter.toRadixString(16).padLeft(4, '0');
      final backupKey =
          'tripdesk_corrupt_${key}_${timestamp}_$counter';
      final payload = jsonEncode({
        'reason': reason,
        'sourceKey': key,
        'preservedAt': DateTime.now().toUtc().toIso8601String(),
        'raw': raw,
      });
      return preferences.setString(backupKey, payload);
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
+    }
  }

  Future<bool> _migrationNeeded() async {
    final result = await loadSchemeVersion();
    return result.migrationNeeded;
  }

  _RawValidation _validateRawList({
    required String raw,
    required bool Function(Map<String, Object?>) isValidItem,
    required String itemName,
  }) {
    if (raw.trim().isEmpty) {
      return const _RawValidation(isValid: true);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return const _RawValidation(isValid: false);
      }
      for (final item in decoded) {
        if (item is! Map) return const _RawValidation(isValid: false);
        final map = Map<String, Object?>.from(item);
        if (!isValidItem(map)) return const _RawValidation(isValid: false);
      }
      return const _RawValidation(isValid: true);
    } on FormatException {
      return const _RawValidation(isValid: false);
    }
  }
}

class _RawValidation {
  const _RawValidation({required this.isValid});

  final bool isValid;
}

bool _isValidTripJson(Map<String, Object?> json) {
  final id = json['id'];
  final name = json['name'];
  final origin = json['origin'];
  final destination = json['destination'];
  final startDate = json['startDate'];
  final distanceKm = json['distanceKm'];
  if (id is! String || id.trim().isEmpty) return false;
  if (name is! String || name.trim().isEmpty) return false;
  if (origin is! String || origin.trim().isEmpty) return false;
  if (destination is! String || destination.trim().isEmpty) return false;
  if (startDate is! String) return false;
  try {
    DateTime.parse(startDate);
  } on FormatException {
    return false;
  }
  if (distanceKm is! num || !distanceKm.isFinite) return false;
  return true;
}

bool _isValidExpenseJson(Map<String, Object?> json) {
  final id = json['id'];
  final tripId = json['tripId'];
  final category = json['category'];
  final amountPaise = json['amountPaise'];
  final date = json['date'];
  final note = json['note'];
  if (id is! String || id.trim().isEmpty) return false;
  if (tripId is! String || tripId.trim().isEmpty) return false;
  if (category is! String ||
      !ExpenseCategory.values.any((value) => value.name == category)) {
    return false;
  }
  if (amountPaise is! int || amountPaise < 0) return false;
  if (date is! String) return false;
  try {
    DateTime.parse(date);
  } on FormatException {
    return false;
  }
  if (note != null && note is! String) return false;
  return true;
}
