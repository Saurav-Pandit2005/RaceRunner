import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/app_settings.dart';
import '../utils/run_formatter.dart';
import '../widgets/stat_card.dart';

class ResultScreen extends StatelessWidget {
  final double distance, targetDistance;
  final int duration;
  final String averagePace;
  final AppSettings settings;
  final bool fromHistory;
  const ResultScreen({
    super.key,
    required this.distance,
    required this.targetDistance,
    required this.duration,
    required this.averagePace,
    this.settings = const AppSettings(),
    this.fromHistory = false,
  });
  bool get targetAchieved => distance >= targetDistance;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Run Summary'),
      automaticallyImplyLeading: fromHistory,
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                targetAchieved
                    ? Icons.emoji_events_outlined
                    : Icons.check_circle_outline,
                size: 65,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              targetAchieved ? 'Target Achieved!' : 'Run Completed!',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Great work. Keep pushing your limits.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 30),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'TOTAL DISTANCE',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${settings.displayDistance(distance).toStringAsFixed(2)} ${settings.distanceUnit}',
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    'Target: ${settings.displayDistance(targetDistance).toStringAsFixed(2)} ${settings.distanceUnit}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            StatCard(
              title: 'Total Time',
              value: RunFormatter.formatDuration(duration),
              unit: '',
              icon: Icons.timer_outlined,
            ),
            const SizedBox(height: 12),
            StatCard(
              title: 'Average Pace',
              value: RunFormatter.formatPace(
                duration,
                settings.displayDistance(distance),
              ),
              unit: 'min/${settings.distanceUnit}',
              icon: Icons.speed,
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () {
                if (fromHistory) {
                  Navigator.pop(context);
                } else {
                  Navigator.popUntil(context, (route) => route.isFirst);
                }
              },
              icon: Icon(fromHistory ? Icons.arrow_back : Icons.home_outlined),
              label: Text(fromHistory ? 'Back' : 'Back to Home'),
            ),
          ],
        ),
      ),
    ),
  );
}
