class UserProfile {
  final String name;
  final int? age;
  final double? height, weight;
  const UserProfile({
    this.name = 'Guest Runner',
    this.age,
    this.height,
    this.weight,
  });
  Map<String, dynamic> toJson() => {
    'name': name,
    'age': age,
    'height': height,
    'weight': weight,
  };
  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] as String? ?? 'Guest Runner',
    age: (json['age'] as num?)?.toInt(),
    height: (json['height'] as num?)?.toDouble(),
    weight: (json['weight'] as num?)?.toDouble(),
  );
}
