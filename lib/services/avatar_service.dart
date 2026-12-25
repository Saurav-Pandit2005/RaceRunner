import 'dart:convert';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../models/user_profile.dart';

class AvatarService {
  // The platform picker supplies only the image the user selects.
  // No broad gallery permission is requested.
  Future<String?> pickFromGallery() async {
    final selected = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (selected == null) return null;
    if (await selected.length() > 8 * 1024 * 1024) {
      throw const FormatException('Photo is too large.');
    }
    final decoded = img.decodeImage(await selected.readAsBytes());
    if (decoded == null || decoded.width > 2048 || decoded.height > 2048) {
      throw const FormatException('Choose a smaller JPG or PNG photo.');
    }

    final oriented = img.bakeOrientation(decoded);
    for (final size in [256, 192, 128]) {
      final square = img.copyResizeCropSquare(oriented, size: size);
      // Copy only pixels to a fresh RGB image: discard EXIF/GPS metadata.
      final clean = img.Image(width: size, height: size, numChannels: 3);
      img.compositeImage(clean, square);
      for (final quality in [82, 65, 48, 32]) {
        final bytes = img.encodeJpg(clean, quality: quality);
        if (bytes.length <= UserProfile.maxAvatarBytes) {
          return base64Encode(bytes);
        }
      }
    }
    throw const FormatException('Unable to compress this photo.');
  }
}
