import 'dart:convert';
import 'dart:typed_data';

class UserProfile {
  static const maxAvatarBytes = 48 * 1024;
  static const maxAvatarBase64 = 64 * 1024;

  final String name;
  final int? age;
  final double? height, weight;
  final String? avatarBase64;

  const UserProfile({
    this.name = 'Guest Runner',
    this.age,
    this.height,
    this.weight,
    this.avatarBase64,
  });

  // Bounded, defensive decoding; the image widget also handles decode errors.
  static Uint8List? decodeAvatar(Object? value) {
    if (value is! String || value.isEmpty || value.length > maxAvatarBase64) {
      return null;
    }
    try {
      final bytes = base64Decode(value);
      if (bytes.length < 4 ||
          bytes.length > maxAvatarBytes ||
          base64Encode(bytes) != value ||
          bytes[0] != 0xff ||
          bytes[1] != 0xd8 ||
          bytes[bytes.length - 2] != 0xff ||
          bytes.last != 0xd9) {
        return null;
      }
      return bytes;
    } on FormatException {
      return null;
    }
  }

  Uint8List? get avatarBytes => decodeAvatar(avatarBase64);

  Map<String, dynamic> toJson({bool includeAvatar = true}) => {
    'name': name,
    'age': age,
    'height': height,
    'weight': weight,
    if (includeAvatar) 'avatarBase64': avatarBase64,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] as String? ?? 'Guest Runner',
    age: (json['age'] as num?)?.toInt(),
    height: (json['height'] as num?)?.toDouble(),
    weight: (json['weight'] as num?)?.toDouble(),
    avatarBase64: decodeAvatar(json['avatarBase64']) == null
        ? null
        : json['avatarBase64'] as String,
  );
}
