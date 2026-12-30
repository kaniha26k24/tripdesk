import 'package:flutter_test/flutter_test.dart';
import 'package:tripdesk/core/id_generator.dart';
import 'package:tripdesk/models/trip.dart';

void main() {
  group('Trip', () {
    test('round trips through JSON with ISO-8601 date', () {
      final trip = Trip(
        id: 'trip-1',
        name: 'Office commute',
        origin: 'Home',
        destination: 'Office',
        startDate: DateTime.utc(2026, 12, 30, 10, 15),
        distanceKm: 18.5,
      );

      final json = trip.toJson();
      final restored = Trip.fromJson(json);

      expect(json['startDate'], '2026-12-30T10:15:00.000Z');
      expect(restored.id, trip.id);
      expect(restored.name, trip.name);
      expect(restored.origin, trip.origin);
      expect(restored.destination, trip.destination);
      expect(restored.startDate, trip.startDate);
      expect(restored.distanceKm, trip.distanceKm);
    });

    test('copyWith changes selected fields', () {
      final trip = Trip(
        id: 'trip-1',
        name: 'Office commute',
        origin: 'Home',
        destination: 'Office',
        startDate: DateTime.utc(2026, 12, 30),
        distanceKm: 18.5,
      );

      final changed = trip.copyWith(name: 'Client visit', distanceKm: 42);

      expect(changed.id, trip.id);
      expect(changed.name, 'Client visit');
      expect(changed.origin, trip.origin);
      expect(changed.destination, trip.destination);
      expect(changed.distanceKm, 42);
    });

    test('malformed JSON uses safe defaults', () {
      final trip = Trip.fromJson({
        'id': 123,
        'name': null,
        'origin': [],
        'destination': {},
        'startDate': 'not-a-date',
        'distanceKm': '18.5',
      });

      expect(trip.id, isNotEmpty);
      expect(trip.name, '');
      expect(trip.origin, '');
      expect(trip.destination, '');
      expect(
        trip.startDate,
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
      expect(trip.distanceKm, 0);
    });

    test('create generates unique string IDs', () {
      final first = Trip.create(
        name: 'A',
        origin: 'X',
        destination: 'Y',
        startDate: DateTime.utc(2026),
        distanceKm: 1,
      );
      final second = Trip.create(
        name: 'B',
        origin: 'X',
        destination: 'Z',
        startDate: DateTime.utc(2026),
        distanceKm: 2,
      );

      expect(first.id, isNotEmpty);
      expect(second.id, isNotEmpty);
      expect(first.id, isNot(second.id));
      expect(IdGenerator.generate(), isNotEmpty);
    });
  });
}
