import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/constants/app_colors.dart';
import '../models/user_profile.dart';
import '../models/auth_user.dart';
import '../models/app_settings.dart';
import '../models/run_session.dart';
import '../services/settings_service.dart';
import '../services/storage_service.dart';
import '../services/export_service.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AuthUser? user;
  final Future<void> Function()? onExit;
  const ProfileScreen({super.key, this.user, this.onExit});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _settingsService = SettingsService();
  final _storage = StorageService();
  UserProfile _profile = const UserProfile();
  AppSettings _settings = const AppSettings();
  List<RunSession> _runs = [];
  bool _loading = true, _busy = false;
  String? _error;
  String _version = 'Unavailable';
  @override
  void initState() {
    super.initState();
    _load();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {}
  }

  Future<void> _load() async {
    try {
      final profile = await _settingsService.getProfile();
      final settings = await _settingsService.getSettings();
      final runs = await _storage.getRuns();
      if (mounted) {
        setState(() {
          _profile = profile;
          _settings = settings;
          _runs = runs;
          _loading = false;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Unable to load profile';
        });
      }
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _save(AppSettings settings) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _settingsService.saveSettings(settings);
      if (mounted) setState(() => _settings = settings);
    } catch (_) {
      _message('Unable to save settings. Check the target and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _target() async {
    String value = _settings
        .displayDistance(_settings.defaultTarget)
        .toStringAsFixed(6);
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final n = double.tryParse(value.trim());
          return AlertDialog(
            title: Text('Default target (${_settings.distanceUnit})'),
            content: TextFormField(
              initialValue: value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (v) => update(() => value = v),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed:
                    n != null &&
                        n.isFinite &&
                        n > 0 &&
                        _settings.toKilometers(n) <= 1000
                    ? () => Navigator.pop(ctx, n)
                    : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && mounted) {
      await _save(
        _settings.copyWith(defaultTarget: _settings.toKilometers(result)),
      );
    }
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear running history?'),
        content: const Text(
          'All runs currently known on this device for this account (or guest mode) will be deleted. Offline deletions sync later. New or unseen runs on another device are not removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _storage.clearHistory();
      await _load();
      _message(
        widget.user == null
            ? 'History cleared'
            : 'History cleared locally. Cloud sync queued.',
      );
    } catch (_) {
      _message('Unable to clear history');
    }
  }

  Future<void> _export() async {
    try {
      await ExportService().exportRuns(_runs);
    } catch (_) {
      _message('Unable to export history');
    }
  }

  Widget _tile(
    IconData icon,
    String title,
    VoidCallback? tap, {
    String? value,
    bool danger = false,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: ListTile(
      leading: Icon(icon, color: danger ? AppColors.error : AppColors.primary),
      title: Text(title),
      subtitle: value == null ? null : Text(value),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );
  Widget _switch(String title, bool value, ValueChanged<bool> change) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SwitchListTile(
          title: Text(title),
          value: value,
          onChanged: _busy ? null : change,
        ),
      );
  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 12),
    child: Text(
      text,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
  );
  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(label, textAlign: TextAlign.center),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: TextButton(onPressed: _load, child: Text('$_error — Retry')),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Profile',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 45,
                    backgroundColor: AppColors.surface,
                    child: Icon(
                      Icons.person_outline,
                      size: 45,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _profile.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Text(
                    'Keep moving. Keep improving.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  TextButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditProfileScreen(profile: _profile),
                        ),
                      );
                      if (mounted) await _load();
                    },
                    child: const Text('Edit Profile'),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _stat('${_runs.length}', 'Runs'),
                  _stat(
                    _settings
                        .displayDistance(
                          _runs.fold<double>(0, (sum, r) => sum + r.distance),
                        )
                        .toStringAsFixed(2),
                    'Distance (${_settings.distanceUnit})',
                  ),
                  _stat(
                    '${_runs.where((r) => r.targetAchieved).length}',
                    'Goals hit',
                  ),
                ],
              ),
            ),
            _heading('Account'),
            if (widget.user != null)
              _tile(
                Icons.refresh,
                'Refresh cloud profile',
                _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        try {
                          await _settingsService.refreshCloud();
                          _message(
                            'Sync requested. Check the cloud status below.',
                          );
                        } catch (_) {
                          _message(
                            'Cloud refresh failed. Check connection or sign in again.',
                          );
                        } finally {
                          if (mounted) setState(() => _busy = false);
                        }
                      },
              ),
            _tile(
              Icons.person_outline,
              widget.user == null ? 'Guest mode' : _profile.name,
              null,
              value: widget.user?.email ?? 'No account connected',
            ),
            if (widget.onExit != null)
              _tile(
                Icons.logout,
                widget.user == null ? 'Sign In / Register' : 'Sign Out',
                _busy
                    ? null
                    : () async {
                        await widget.onExit!();
                      },
              ),
            const Text(
              'Profile and running history are account-specific. Guest runs stay on this device.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            _heading('Running Preferences'),
            _tile(
              Icons.flag_outlined,
              'Default Target',
              _busy ? null : _target,
              value:
                  '${_settings.displayDistance(_settings.defaultTarget).toStringAsFixed(2)} ${_settings.distanceUnit}',
            ),
            _switch(
              'Use Miles',
              _settings.useMiles,
              (v) => _save(_settings.copyWith(useMiles: v)),
            ),
            _switch(
              'Keep Screen Awake',
              _settings.keepAwake,
              (v) => _save(_settings.copyWith(keepAwake: v)),
            ),
            _switch(
              'Background Tracking',
              _settings.backgroundTracking,
              (v) => _save(_settings.copyWith(backgroundTracking: v)),
            ),
            const Text(
              'Preferences apply to your next run. Background tracking depends on Android permissions and battery settings.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            _heading('Data & Privacy'),
            _tile(
              Icons.download,
              'Export Running History',
              _runs.isEmpty ? null : _export,
            ),
            _tile(
              Icons.delete_outline,
              'Clear Running History',
              _busy ? null : _clear,
              danger: true,
            ),
            _tile(
              Icons.info_outline,
              'Privacy Information',
              () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Privacy Information'),
                  content: const Text(
                    'RaceRunner uses location during a run to calculate distance and speed. Signed-in profile and distance preferences are cached per account and synced when the server is reachable. Guest profile and device preferences stay local. Signed-in run summaries are saved locally per account and synced to the server. Guest runs stay local. Account credentials are sent to the configured authentication server; session tokens are stored securely on the device. Exporting history shares a copy with the app you choose. Clearing history removes known runs, not unseen runs on another device, exported copies, or profile details.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
            ),
            _heading('About'),
            _tile(
              Icons.info_outline,
              'RaceRunner',
              null,
              value: 'Version $_version',
            ),
          ],
        ),
      ),
    );
  }
}
