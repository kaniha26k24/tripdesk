import '../core/id_generator.dart';

class Trip {
  const Trip({
    required this.id,
    required this.name,
    required this.origin,
    required this.destination,
    required this.startDate,
    required this.distanceKm,
  });

  final String id;
  final String name;
  final String origin;
  final String destination;
  final DateTime startDate;
  final double distanceKm;

  factory Trip.create({
    required String name,
    required String origin,
    required String destination,
    required DateTime startDate,
    required double distanceKm,
  }) {
    return Trip(
      id: IdGenerator.generate(),
      name: name,
      origin: origin,
      destination: destination,
      startDate: startDate,
      distanceKm: distanceKm,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'origin': origin,
        'destination': destination,
        'startDate': startDate.toUtc().toIso8601String(),
        'distanceKm': distanceKm,
      };

  factory Trip.fromJson(Map<String, Object?> json) {
    return Trip(
      id: _string(json['id']) ?? IdGenerator.generate(),
      name: _string(json['name']) ?? '',
      origin: _string(json['origin']) ?? '',
      destination: _string(json['destination']) ?? '',
      startDate: _date(json['startDate']),
      distanceKm: _double(json['distanceKm']),
    );
  }

  Trip copyWith({
    String? id,
    String? name,
    String? origin,
    String? destination,
    DateTime? startDate,
    double? distanceKm,
  }) {
    return Trip(
      id: id ?? this.id,
      name: name ?? this.name,
      origin: origin ?? this.origin,
      destination: destination ?? this.destination,
      startDate: startDate ?? this.startDate,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }
}

String? _string(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

double _double(Object? value) {
  if (value is num) return value.toDouble();
  return 0;
}

DateTime _date(Object? value) {
  if (value is! String) {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
  try {
    return DateTime.parse(value).toUtc();
  } on FormatException {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
