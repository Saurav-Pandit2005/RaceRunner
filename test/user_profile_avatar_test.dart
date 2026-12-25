import 'package:flutter_test/flutter_test.dart';
import 'package:racerunner/models/user_profile.dart';

void main() {
  test('existing profiles without a photo remain compatible', () {
    final profile = UserProfile.fromJson({'name': 'Runner', 'age': 22});
    expect(profile.name, 'Runner');
    expect(profile.age, 22);
    expect(profile.avatarBytes, isNull);
  });

  test('metadata-only edits omit the avatar field', () {
    const profile = UserProfile(name: 'Runner', avatarBase64: 'placeholder');
    expect(profile.toJson(includeAvatar: false), {
      'name': 'Runner',
      'age': null,
      'height': null,
      'weight': null,
    });
    expect(profile.toJson()['avatarBase64'], 'placeholder');
  });

  test('corrupt cached avatar falls back without crashing', () {
    for (final value in [
      42,
      'not-base64!',
      'iVBORw0KGgo=',
      List.filled(65540, 'A').join(),
    ]) {
      final profile = UserProfile.fromJson({
        'name': 'Runner',
        'avatarBase64': value,
      });
      expect(profile.avatarBytes, isNull);
    }
  });
}
