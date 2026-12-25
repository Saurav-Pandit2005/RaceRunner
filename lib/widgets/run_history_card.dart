import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/run_session.dart';
import '../models/run_outcome.dart';
import '../models/app_settings.dart';
import '../utils/run_formatter.dart';

class RunHistoryCard extends StatelessWidget {
  final RunSession session;
  final VoidCallback? onTap;
  final AppSettings settings;
  const RunHistoryCard({
    super.key,
    required this.session,
    this.onTap,
    this.settings = const AppSettings(),
  });
  RunOutcome get _outcome => classifyRun(
    distance: session.distance,
    targetDistance: session.targetDistance,
    duration: session.duration,
  );

  Color get _statusColor => switch (_outcome) {
    RunOutcome.achieved => AppColors.primary,
    RunOutcome.stopped => Colors.amber,
    RunOutcome.cancelled => AppColors.textSecondary,
  };

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_run,
                  color: AppColors.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${settings.displayDistance(session.distance).toStringAsFixed(2)} ${settings.distanceUnit}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      RunFormatter.formatDate(session.date),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat('Duration', RunFormatter.formatDuration(session.duration)),
              _stat(
                'Avg. Pace',
                '${RunFormatter.formatPace(session.duration, settings.displayDistance(session.distance))} /${settings.distanceUnit}',
              ),
              _stat(
                'Avg. Speed',
                '${settings.displayDistance(session.averageSpeed).toStringAsFixed(1)} ${settings.speedUnit}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                switch (_outcome) {
                  RunOutcome.achieved => Icons.check_circle_outline,
                  RunOutcome.stopped => Icons.stop_circle_outlined,
                  RunOutcome.cancelled => Icons.cancel_outlined,
                },
                size: 16,
                color: _statusColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(switch (_outcome) {
                  RunOutcome.achieved => 'Target achieved',
                  RunOutcome.stopped => 'Run stopped · Target not reached',
                  RunOutcome.cancelled => 'Run cancelled',
                }, style: TextStyle(fontSize: 12, color: _statusColor)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  Widget _stat(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}
