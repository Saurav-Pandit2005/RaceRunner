import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/run_session.dart';
import '../models/app_settings.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../utils/run_formatter.dart';
import '../widgets/run_history_card.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _storage = StorageService();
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
      final settings = await SettingsService().getSettings();
      if (!mounted) return;
      setState(() {
        _runs = runs;
        _settings = settings;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Unable to load running history';
      });
    }
  }

  Future<void> _deleteRun(RunSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete run?'),
        content: const Text(
          'This running session will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _storage.deleteRun(session.id);
      await _loadRuns();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Unable to delete run')));
      }
    }
  }

  void _openRun(RunSession session) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          distance: session.distance,
          targetDistance: session.targetDistance,
          duration: session.duration,
          averagePace: RunFormatter.formatPace(
            session.duration,
            session.distance,
          ),
          settings: _settings,
          fromHistory: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Run History',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(onPressed: _loadRuns, icon: const Icon(Icons.refresh)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_runs.length} running sessions',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Expanded(child: _content()),
        ],
      ),
    ),
  );
  Widget _content() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_error != null) return Center(child: Text(_error!));
    if (_runs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No runs yet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Complete your first run to see it here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadRuns,
      color: AppColors.primary,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _runs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final session = _runs[index];
          return GestureDetector(
            onLongPress: () => _deleteRun(session),
            child: RunHistoryCard(
              session: session,
              settings: _settings,
              onTap: () => _openRun(session),
            ),
          );
        },
      ),
    );
  }
}
