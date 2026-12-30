class RainCalculation {
  const RainCalculation({
    required this.id,
    required this.createdAt,
    required this.roofArea,
    required this.rainfall,
    required this.runoffCoefficient,
    required this.liters,
  });

  final String id;
  final DateTime createdAt;
  final double roofArea;
  final double rainfall;
  final double runoffCoefficient;
  final double liters;

  Map<String, Object> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'roofArea': roofArea,
        'rainfall': rainfall,
        'runoffCoefficient': runoffCoefficient,
        'liters': liters,
      };

  factory RainCalculation.fromJson(Map<String, Object?> json) {
    return RainCalculation(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      roofArea: (json['roofArea'] as num).toDouble(),
      rainfall: (json['rainfall'] as num).toDouble(),
      runoffCoefficient: (json['runoffCoefficient'] as num).toDouble(),
      liters: (json['liters'] as num).toDouble(),
    );
  }
}
