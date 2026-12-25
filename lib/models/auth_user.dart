class AuthUser {
  final String id, name, email;
  const AuthUser({required this.id, required this.name, required this.email});
  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
  );
}
