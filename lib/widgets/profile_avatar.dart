import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/user_profile.dart';

class ProfileAvatar extends StatelessWidget {
  final UserProfile profile;
  final double size;

  const ProfileAvatar({super.key, required this.profile, this.size = 90});

  @override
  Widget build(BuildContext context) {
    final bytes = profile.avatarBytes;
    final placeholder = Center(
      child: Icon(
        Icons.person_outline,
        size: size * .48,
        color: AppColors.primary,
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
      ),
      child: ClipOval(
        child: bytes == null
            ? placeholder
            : Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => placeholder,
              ),
      ),
    );
  }
}
