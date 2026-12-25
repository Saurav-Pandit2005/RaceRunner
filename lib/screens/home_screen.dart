import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/run_session.dart';
import '../models/user_profile.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../utils/run_formatter.dart';
import '../widgets/stat_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/run_history_card.dart';
import 'target_screen.dart';
import 'result_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onProfileTap;
  const HomeScreen({super.key, this.onProfileTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storage = StorageService();
  final SettingsService _settingsService = SettingsService();
  UserProfile _profile = const UserProfile();
  AppSettings _settings = const AppSettings();
  List<RunSession> _runs = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRuns();
  }

  Future<void> _loadRuns() async {
    try {
      final runs = await _storage.getRuns();
      final settings = await _settingsService.getSettings();
      final profile = await _settingsService.getProfile();
      if (!mounted) return;
      setState(() {
        _runs = runs;
        _settings = settings;
        _profile = profile;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load running statistics';
      });
    }
  }

  double get _totalDistance =>
      _runs.fold<double>(0, (sum, run) => sum + run.distance);
  int get _totalDuration =>
      _runs.fold<int>(0, (sum, run) => sum + run.duration);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadRuns,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              const Text(
                "LET'S GET MOVING",
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Ready to run?',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Every step takes you further.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              _buildStartRunCard(context),
              const SizedBox(height: 28),
              const Text(
                'Your Statistics',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              else if (_error != null)
                Column(
                  children: [
                    Text(_error!),
                    TextButton(
                      onPressed: _loadRuns,
                      child: const Text('Retry'),
                    ),
                  ],
                )
              else ...[
                _buildStatistics(),
                const SizedBox(height: 28),
                const Text(
                  'Recent Activity',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildRecentActivity(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Race'),
              TextSpan(
                text: 'Runner',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Open profile',
            onPressed: widget.onProfileTap,
            padding: const EdgeInsets.all(4),
            icon: ProfileAvatar(profile: _profile, size: 40),
          ),
        ),
      ],
    );
  }

  Widget _buildStartRunCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR NEXT CHALLENGE',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Start a Run',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.directions_run, color: Colors.black87, size: 40),
            ],
          ),
          const Text(
            'Set your goal. Beat your limits.',
            style: TextStyle(color: Colors.black87),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TargetScreen()),
              );
              if (mounted) await _loadRuns();
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start Running'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.background,
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 130,
      children: [
        StatCard(
          title: 'Total Distance',
          value: _settings.displayDistance(_totalDistance).toStringAsFixed(2),
          unit: _settings.distanceUnit,
          icon: Icons.location_on_outlined,
        ),
        StatCard(
          title: 'Total Runs',
          value: _runs.length.toString(),
          unit: 'runs',
          icon: Icons.directions_run,
        ),
        StatCard(
          title: 'Total Time',
          value: (_totalDuration / 60).toStringAsFixed(1),
          unit: 'min',
          icon: Icons.timer_outlined,
        ),
        StatCard(
          title: 'Avg. Pace',
          value: RunFormatter.formatPace(
            _totalDuration,
            _settings.displayDistance(_totalDistance),
          ),
          unit: '/${_settings.distanceUnit}',
          icon: Icons.speed,
        ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    if (_runs.isNotEmpty) {
      return Column(
        children: [
          for (final run in _runs.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: RunHistoryCard(
                session: run,
                settings: _settings,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ResultScreen(
                        distance: run.distance,
                        settings: _settings,
                        fromHistory: true,
                        targetDistance: run.targetDistance,
                        duration: run.duration,
                        averagePace: RunFormatter.formatPace(
                          run.duration,
                          run.distance,
                        ),
                      ),
                    ),
                  );
                  if (mounted) await _loadRuns();
                },
              ),
            ),
        ],
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(Icons.show_chart, size: 36, color: AppColors.textSecondary),
          SizedBox(height: 12),
          Text(
            'No runs yet',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 6),
          Text(
            'Complete your first run to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
