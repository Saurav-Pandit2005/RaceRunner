import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/app_settings.dart';
import '../models/run_outcome.dart';
import '../utils/run_formatter.dart';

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

  RunOutcome get outcome => classifyRun(
    distance: distance,
    targetDistance: targetDistance,
    duration: duration,
  );

  String get _title => switch (outcome) {
    RunOutcome.achieved => 'Target Achieved!',
    RunOutcome.stopped => 'Run Stopped',
    RunOutcome.cancelled => 'Run Cancelled',
  };

  String get _description => switch (outcome) {
    RunOutcome.achieved => 'You reached your running goal.',
    RunOutcome.stopped => 'You stopped before reaching your target.',
    RunOutcome.cancelled =>
      fromHistory
          ? 'No valid distance and time recorded.'
          : 'No valid distance and time recorded. This run was not saved.',
  };

  Color get _statusColor => switch (outcome) {
    RunOutcome.achieved => AppColors.primary,
    RunOutcome.stopped => Colors.amber,
    RunOutcome.cancelled => AppColors.textSecondary,
  };

  IconData get _statusIcon => switch (outcome) {
    RunOutcome.achieved => Icons.emoji_events_outlined,
    RunOutcome.stopped => Icons.stop_circle_outlined,
    RunOutcome.cancelled => Icons.cancel_outlined,
  };

  double get _progress =>
      targetDistance.isFinite && targetDistance > 0 && distance.isFinite
      ? (distance / targetDistance).clamp(0.0, 1.0).toDouble()
      : 0;

  void _back(BuildContext context) {
    if (fromHistory) {
      Navigator.pop(context);
    } else {
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  Widget _metric({
    required IconData icon,
    required String label,
    required String value,
    String? unit,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 134),
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 25),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 6),
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
        ),
        if (unit != null)
          Text(
            unit,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Run Summary'),
      automaticallyImplyLeading: fromHistory,
    ),
    body: SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: Icon(_statusIcon, size: 44, color: _statusColor),
            ),
            const SizedBox(height: 16),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              _description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  const Text(
                    'DISTANCE COVERED',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 9),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${settings.displayDistance(distance).toStringAsFixed(2)} ${settings.distanceUnit}',
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Target: ${settings.displayDistance(targetDistance).toStringAsFixed(2)} ${settings.distanceUnit}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 17),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _progress,
                      minHeight: 8,
                      color: _statusColor,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      outcome == RunOutcome.achieved
                          ? 'Goal reached'
                          : outcome == RunOutcome.cancelled
                          ? 'Run not recorded'
                          : '${(_progress * 100).floor()}% of goal',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final time = _metric(
                  icon: Icons.timer_outlined,
                  label: 'Total Time',
                  value: RunFormatter.formatDuration(duration),
                );
                final pace = _metric(
                  icon: Icons.speed,
                  label: 'Average Pace',
                  value: RunFormatter.formatPace(
                    duration,
                    settings.displayDistance(distance),
                  ),
                  unit: 'min/${settings.distanceUnit}',
                );
                if (constraints.maxWidth < 290 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.35) {
                  return Column(
                    children: [time, const SizedBox(height: 12), pace],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: time),
                    const SizedBox(width: 12),
                    Expanded(child: pace),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
    // Keep navigation within reach even on compact phones or large text sizes.
    bottomNavigationBar: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 10, 20, 16),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _back(context),
          icon: Icon(fromHistory ? Icons.arrow_back : Icons.home_outlined),
          label: Text(fromHistory ? 'Back' : 'Back to Home'),
        ),
      ),
    ),
  );
}
