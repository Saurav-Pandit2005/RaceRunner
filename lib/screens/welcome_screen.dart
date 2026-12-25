import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';

/// Shown only when there is no restored account or active guest session.
///
/// Reserve space for the three controls in portrait mode, then allocate the
/// remaining space to a single artwork area with the logo overlaid on it.
/// A fully scrollable alternative is provided for unusually short windows
/// and large accessibility text.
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
          final width = viewport.maxWidth.clamp(0.0, 470.0).toDouble();
          final compact = viewport.maxHeight < 700 || width < 360;
          final horizontal = compact ? 16.0 : 24.0;
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;

          // Normal portrait screens reserve space for the controls first.
          // The whole page only scrolls on exceptionally short windows or
          // with very large accessibility text, where three fixed controls
          // could consume too much of the available height.
          final scrollAll =
              viewport.maxHeight < 420 || width < 300 || scale > 1.5;

          final intro = Padding(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              compact ? 2 : 6,
              horizontal,
              compact ? 6 : 12,
            ),
            child: _intro(compact),
          );
          final actions = Padding(
            key: const ValueKey('welcome-actions'),
            padding: EdgeInsets.fromLTRB(
              horizontal,
              compact ? 4 : 10,
              horizontal,
              compact ? 4 : 8,
            ),
            child: _actions(compact),
          );

          Widget hero(double intrinsicHeight) => SizedBox(
            key: const ValueKey('welcome-hero'),
            height: intrinsicHeight,
            child: _hero(compact, horizontal),
          );

          return Center(
            child: SizedBox(
              width: width,
              height: viewport.maxHeight,
              child: scrollAll
                  ? SingleChildScrollView(
                      key: const ValueKey('welcome-scroll'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [hero(compact ? 160 : 224), intro, actions],
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: CustomScrollView(
                            key: const ValueKey('welcome-scroll'),
                            slivers: [
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // No minimum image height in portrait
                                    // mode. The controls outside this sliver
                                    // are measured at their real height first.
                                    // The hero receives the remaining space
                                    // without forcing the page to scroll.
                                    Expanded(child: hero(0)),
                                    intro,
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // All three controls stay outside the scrollable
                        // content and inside the outer SafeArea.
                        actions,
                      ],
                    ),
            ),
          );
        },
      ),
    ),
  );

  Widget _brand(double size) => Semantics(
    key: const ValueKey('welcome-brand'),
    label: 'RaceRunner',
    image: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: Image.asset(
        'assets/branding/racerunner_icon.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    ),
  );

  Widget _hero(bool compact, double horizontal) => LayoutBuilder(
    builder: (context, space) {
      if (space.maxHeight <= 0 || space.maxWidth <= 0) {
        return const SizedBox.shrink();
      }

      // Keep the runner's original proportions and leave enough vertical
      // room for the head and shoes. Extra width is filled with extensions
      // of the photo's background, not a zoomed or stretched runner.
      final photoWidth = (space.maxHeight * .90)
          .clamp(0.0, space.maxWidth)
          .toDouble();
      final photoHeight = (photoWidth / .75)
          .clamp(0.0, space.maxHeight)
          .toDouble();
      final sideWidth = (space.maxWidth - photoWidth) / 2;

      // Logo occupies the already-dark upper-left corner of the photo,
      // not a separate header row. Scale it only on very short windows.
      final logoLeft = horizontal.clamp(0.0, space.maxWidth * .15).toDouble();
      final logoTop = (compact ? 6.0 : 12.0)
          .clamp(0.0, photoHeight * .10)
          .toDouble();
      final logoSize = (photoHeight - 2 * logoTop)
          .clamp(0.0, compact ? 38.0 : 46.0)
          .clamp(0.0, space.maxWidth * .30)
          .toDouble();

      return Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          key: const ValueKey('welcome-artwork'),
          width: space.maxWidth,
          height: photoHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (sideWidth > 0) ...[
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: sideWidth,
                  child: _photoEdge(
                    left: true,
                    sideWidth: sideWidth,
                    photoWidth: photoWidth,
                    photoHeight: photoHeight,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: sideWidth,
                  child: _photoEdge(
                    left: false,
                    sideWidth: sideWidth,
                    photoWidth: photoWidth,
                    photoHeight: photoHeight,
                  ),
                ),
              ],
              Positioned(
                left: sideWidth,
                top: 0,
                width: photoWidth,
                height: photoHeight,
                child: SizedBox(
                  key: const ValueKey('welcome-runner-photo'),
                  child: _photo(),
                ),
              ),
              // Keep the top of the original photo visible behind the
              // logo. Fade only the bottom into the text and actions.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      AppColors.background,
                    ],
                    stops: [0, .87, 1],
                  ),
                ),
              ),
              Positioned(
                left: logoLeft,
                top: logoTop,
                width: logoSize,
                height: logoSize,
                child: _brand(logoSize),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _photo() => Image.asset(
    'assets/branding/racerunner_welcome.png',
    fit: BoxFit.cover,
    alignment: const Alignment(0, -.48),
    excludeFromSemantics: true,
    errorBuilder: (context, error, stackTrace) => const Center(
      child: Icon(Icons.directions_run, color: AppColors.primary, size: 72),
    ),
  );

  // Reflect only the outermost 8% of the original photo into each margin.
  // These strips contain background, not the runner. Match the image's
  // vertical crop exactly so the joins have the same color and alignment.
  Widget _photoEdge({
    required bool left,
    required double sideWidth,
    required double photoWidth,
    required double photoHeight,
  }) {
    final stretch = (sideWidth / (photoWidth * .08))
        .clamp(1.0, double.infinity)
        .toDouble();
    final edge = left ? Alignment.centerLeft : Alignment.centerRight;

    return ClipRect(
      key: ValueKey(left ? 'welcome-left-edge' : 'welcome-right-edge'),
      child: OverflowBox(
        alignment: edge,
        minWidth: photoWidth,
        maxWidth: photoWidth,
        minHeight: photoHeight,
        maxHeight: photoHeight,
        child: Transform.translate(
          offset: Offset(left ? sideWidth : -sideWidth, 0),
          child: Transform.scale(
            alignment: edge,
            scaleX: -stretch,
            scaleY: 1,
            child: _photo(),
          ),
        ),
      ),
    );
  }

  Widget _intro(bool compact) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text.rich(
        const TextSpan(
          text: 'Every run\n',
          children: [
            TextSpan(
              text: 'starts here.',
              style: TextStyle(color: AppColors.primary),
            ),
          ],
        ),
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: compact ? 32 : 42,
          height: 1.02,
          fontWeight: FontWeight.w900,
          letterSpacing: compact ? -1.2 : -1.8,
        ),
      ),
      SizedBox(height: compact ? 6 : 12),
      Text(
        'Set your distance. Track your pace. See how far you’ve come.',
        style: TextStyle(
          fontSize: compact ? 13 : 15,
          height: 1.4,
          color: AppColors.textSecondary,
        ),
      ),
      SizedBox(height: compact ? 8 : 16),
      Wrap(
        spacing: compact ? 10 : 15,
        runSpacing: 8,
        children: const [
          _Feature(icon: Icons.gps_fixed, label: 'Live GPS'),
          _Feature(icon: Icons.flag_outlined, label: 'Set goals'),
          _Feature(icon: Icons.history, label: 'Run history'),
        ],
      ),
    ],
  );

  Widget _actions(bool compact) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ElevatedButton(
        onPressed: onRegister,
        style: ElevatedButton.styleFrom(
          minimumSize: Size(double.infinity, compact ? 48 : 56),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 10 : 14,
          ),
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
      SizedBox(height: compact ? 8 : 10),
      OutlinedButton(
        onPressed: onSignIn,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(double.infinity, compact ? 48 : 52),
          foregroundColor: AppColors.textPrimary,
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 10 : 14,
          ),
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
      SizedBox(height: compact ? 2 : 4),
      TextButton(
        onPressed: onGuest,
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: AppColors.textSecondary,
          padding: const EdgeInsets.symmetric(vertical: 8),
        ),
        child: const Text('Continue as Guest', textAlign: TextAlign.center),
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
