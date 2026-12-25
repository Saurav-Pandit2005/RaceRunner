import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';

/// Shown only when there is no restored account or active guest session.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onGuest;

  const WelcomeScreen({
    super.key,
    required this.onSignIn,
    required this.onRegister,
    required this.onGuest,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) {
          // Preserve the portrait composition instead of cropping it into
          // a short landscape card. Small phones can scroll naturally.
          final width = viewport.maxWidth.clamp(0.0, 470.0).toDouble();
          final baseHeroHeight = (width * 1.10).clamp(220.0, 520.0).toDouble();
          // Use spare space above the bottom actions to extend the image.
          // On short screens retain the original composition.
          final extraHeight = (viewport.maxHeight - baseHeroHeight - 345)
              .clamp(0.0, width * .14)
              .toDouble();
          final heroHeight = baseHeroHeight + extraHeight;
          final imageTop = extraHeight * .42;
          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: width,
                  minHeight: viewport.maxHeight,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _hero(heroHeight, imageTop),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  text: 'Every run\n',
                                  children: [
                                    TextSpan(
                                      text: 'starts here.',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 42,
                                  height: 1.02,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.8,
                                ),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Set your distance. Track your pace. See how far you’ve come.',
                                style: TextStyle(
                                  fontSize: 15,
                                  height: 1.4,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              SizedBox(height: 18),
                              Wrap(
                                spacing: 15,
                                runSpacing: 10,
                                children: [
                                  _Feature(
                                    icon: Icons.gps_fixed,
                                    label: 'Live GPS',
                                  ),
                                  _Feature(
                                    icon: Icons.flag_outlined,
                                    label: 'Set goals',
                                  ),
                                  _Feature(
                                    icon: Icons.history,
                                    label: 'Run history',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                      child: _actions(),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _brand() => Row(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Image.asset(
          'assets/branding/racerunner_icon.png',
          width: 46,
          height: 46,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 10),
      const Flexible(
        child: Text.rich(
          TextSpan(
            text: 'Race',
            children: [
              TextSpan(
                text: 'Runner',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
          style: TextStyle(
            fontSize: 26,
            height: 1.15,
            letterSpacing: -.9,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    ],
  );

  Widget _hero(double height, double imageTop) => SizedBox(
    height: height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          top: imageTop,
          child: Image.asset(
            'assets/branding/racerunner_welcome.png',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.60),
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => const Center(
              child: Icon(
                Icons.directions_run,
                color: AppColors.primary,
                size: 90,
              ),
            ),
          ),
        ),
        // A dark top edge gives the logo sufficient contrast, while the
        // bottom fades into the page without a hard border.
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.background,
                AppColors.background,
                Colors.transparent,
                Colors.transparent,
                AppColors.background,
              ],
              stops: [0, .055, .22, .76, 1],
            ),
          ),
        ),
        Positioned(left: 24, right: 24, top: 15, child: _brand()),
      ],
    ),
  );

  Widget _actions() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ElevatedButton(
        onPressed: onRegister,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 56),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Row(
          children: [
            SizedBox(width: 22),
            Expanded(
              child: Text(
                'Create Account',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 22),
          ],
        ),
      ),
      const SizedBox(height: 10),
      OutlinedButton(
        onPressed: onSignIn,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          foregroundColor: AppColors.textPrimary,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Sign In',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 4),
      TextButton(
        onPressed: onGuest,
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          foregroundColor: AppColors.textSecondary,
          padding: const EdgeInsets.symmetric(vertical: 10),
        ),
        child: const Text('Continue as Guest'),
      ),
    ],
  );
}

class _Feature extends StatelessWidget {
  final IconData icon;
  final String label;

  const _Feature({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.primary),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
        ),
      ),
    ],
  );
}
