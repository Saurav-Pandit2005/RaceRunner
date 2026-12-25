class RunSession {
  final String id;
  final DateTime date;
  final double distance;
  final double targetDistance;
  final int duration;

  const RunSession({
    required this.id,
    required this.date,
    required this.distance,
    required this.targetDistance,
    required this.duration,
  });

  bool get targetAchieved => distance >= targetDistance;

  double get averageSpeed {
    if (duration <= 0) return 0;

    return distance / (duration / 3600);
  }

  double get averagePace {
    if (distance <= 0) return 0;

    return duration / distance;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'distance': distance,
      'targetDistance': targetDistance,
      'duration': duration,
    };
  }

  factory RunSession.fromJson(Map<String, dynamic> json) {
    return RunSession(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      distance: (json['distance'] as num).toDouble(),
      targetDistance: (json['targetDistance'] as num).toDouble(),
      duration: (json['duration'] as num).toInt(),
    );
  }
}
