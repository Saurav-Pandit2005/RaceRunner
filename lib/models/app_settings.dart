class AppSettings {
  final double defaultTarget;
  final bool useMiles;
  static const double kmPerMile = 1.609344;
  String get distanceUnit => useMiles ? 'mi' : 'km';
  String get speedUnit => useMiles ? 'mph' : 'km/h';
  double displayDistance(double km) => useMiles ? km / kmPerMile : km;
  double toKilometers(double value) => useMiles ? value * kmPerMile : value;
  final bool keepAwake, backgroundTracking;
  const AppSettings({
    this.defaultTarget = 5,
    this.useMiles = false,
    this.keepAwake = true,
    this.backgroundTracking = true,
  });
  AppSettings copyWith({
    bool? useMiles,
    double? defaultTarget,
    bool? keepAwake,
    bool? backgroundTracking,
  }) => AppSettings(
    useMiles: useMiles ?? this.useMiles,
    defaultTarget: defaultTarget ?? this.defaultTarget,
    keepAwake: keepAwake ?? this.keepAwake,
    backgroundTracking: backgroundTracking ?? this.backgroundTracking,
  );
  Map<String, dynamic> toJson() => {
    'useMiles': useMiles,
    'defaultTarget': defaultTarget,
    'keepAwake': keepAwake,
    'backgroundTracking': backgroundTracking,
  };
  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    useMiles: json['useMiles'] == true,
    defaultTarget: (json['defaultTarget'] as num?)?.toDouble() ?? 5,
    keepAwake: json['keepAwake'] as bool? ?? true,
    backgroundTracking: json['backgroundTracking'] as bool? ?? true,
  );
}
