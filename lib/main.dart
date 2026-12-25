import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_colors.dart';
import 'models/auth_user.dart';
import 'services/auth_service.dart';
import 'services/settings_service.dart';
import 'services/storage_service.dart';
import 'services/sync_events.dart';
import 'screens/auth_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'widgets/bottom_nav_bar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RaceRunnerApp());
}

class RaceRunnerApp extends StatelessWidget {
  const RaceRunnerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RaceRunner',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.darkTheme,
    home: const AuthGate(),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = AuthService();
  AuthUser? _user;
  bool _loading = true, _guest = false;
  bool? _registerMode;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await _auth.restore();
      if (mounted) setState(() => _user = user);
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.message(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await _auth.logout();
      StorageService.selectAccount(null);
      SettingsService.selectAccount(null);
      if (mounted) {
        setState(() {
          _user = null;
          _guest = false;
          _registerMode = null;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AuthService.message(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_user != null || _guest) {
      return MainScreen(
        key: ValueKey(_user?.id ?? 'guest'),
        user: _user,
        onExit: _logout,
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!, textAlign: TextAlign.center),
                TextButton(onPressed: _restore, child: const Text('Retry')),
                TextButton(
                  onPressed: () => setState(() => _guest = true),
                  child: const Text('Continue offline as Guest'),
                ),
                TextButton(
                  onPressed: _logout,
                  child: const Text('Forget saved session'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final registerMode = _registerMode;
    if (registerMode == null) {
      return WelcomeScreen(
        onSignIn: () => setState(() => _registerMode = false),
        onRegister: () => setState(() => _registerMode = true),
        onGuest: () => setState(() => _guest = true),
      );
    }
    return AuthScreen(
      service: _auth,
      initialRegister: registerMode,
      onBack: () => setState(() => _registerMode = null),
      onAuthenticated: (user) => setState(() {
        _registerMode = null;
        _user = user;
      }),
      onGuest: () => setState(() {
        _registerMode = null;
        _guest = true;
      }),
    );
  }
}

class MainScreen extends StatefulWidget {
  final AuthUser? user;
  final Future<void> Function()? onExit;
  const MainScreen({super.key, this.user, this.onExit});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _revision = 0;
  int _pending = 0;
  bool _syncing = false;
  bool _again = false;
  bool _foreground = true;
  bool _confirmed = false;
  String? _syncError;
  Timer? _timer;
  Timer? _noticeTimer;
  bool _showSyncNotice = false;
  StreamSubscription<dynamic>? _connectivity;
  late final StorageService _storage;
  late final SettingsService _settings;

  @override
  void initState() {
    super.initState();
    SettingsService.selectAccount(widget.user);
    StorageService.selectAccount(widget.user);
    _storage = StorageService();
    _settings = SettingsService();
    if (widget.user != null) {
      WidgetsBinding.instance.addObserver(this);
      SyncEvents.requested.addListener(_onLocalChange);
      _connectivity = Connectivity().onConnectivityChanged.listen(
        (_) => _requestSync(),
        onError: (Object _) {},
      );
      // Also retry when Wi-Fi remains connected but the backend comes back.
      _timer = Timer.periodic(
        const Duration(seconds: 60),
        (_) => _requestSync(),
      );
      _requestSync(visible: true);
    }
  }

  void _onLocalChange() {
    unawaited(_updatePending());
    _requestSync(visible: true);
  }

  Future<void> _updatePending() async {
    try {
      final count =
          (await _storage.pendingCount()) + (await _settings.pendingCount());
      if (mounted) {
        setState(() {
          _pending = count;
          if (count > 0) _showSyncNotice = true;
        });
      }
    } catch (_) {
      // An account switch invalidates work belonging to the previous screen.
    }
  }

  void _requestSync({bool visible = false}) {
    if (!mounted || widget.user == null || !_foreground) return;
    if (visible) {
      _noticeTimer?.cancel();
      setState(() => _showSyncNotice = true);
    }
    if (_syncing) {
      _again = true;
      return;
    }
    unawaited(_sync());
  }

  Future<void> _sync() async {
    _noticeTimer?.cancel();
    setState(() => _syncing = true);
    try {
      await _updatePending();
      final results = await Future.wait([_storage.sync(), _settings.sync()]);
      if (!mounted) return;
      // Read the current counts, not a stale snapshot taken before a local edit.
      final pending =
          (await _storage.pendingCount()) + (await _settings.pendingCount());
      if (!mounted) return;
      setState(() {
        _pending = pending;
        _syncError = results[0].error ?? results[1].error;
        _confirmed = _syncError == null;
        if (_pending > 0 || _syncError != null) _showSyncNotice = true;
        if (results.any((report) => report.changed)) _revision++;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _confirmed = false;
          _syncError = 'Sync unavailable. Retry when connected.';
          _showSyncNotice = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _syncing = false);
        if (_again && _foreground) {
          _again = false;
          _requestSync();
        } else {
          _scheduleNoticeDismissal();
        }
      }
    }
  }

  // Successful, explicitly visible syncs disappear after a short confirmation.
  // Routine successful background polling stays silent once the banner is hidden.
  void _scheduleNoticeDismissal() {
    _noticeTimer?.cancel();
    if (!_showSyncNotice || !_confirmed || _pending > 0 || _syncError != null) {
      return;
    }
    _noticeTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted || _syncing || _pending > 0 || _syncError != null) return;
      setState(() => _showSyncNotice = false);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) _requestSync();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _noticeTimer?.cancel();
    unawaited(_connectivity?.cancel() ?? Future<void>.value());
    SyncEvents.requested.removeListener(_onLocalChange);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _syncBanner() {
    final String label;
    if (_syncing) {
      label = _pending > 0
          ? 'Syncing $_pending pending changes…'
          : 'Checking cloud…';
    } else if (_syncError != null) {
      label = _pending > 0 ? '$_pending pending • $_syncError' : _syncError!;
    } else if (_pending > 0) {
      label = '$_pending pending changes';
    } else {
      label = _confirmed ? 'Cloud synced' : 'Local account cache';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Row(
        children: [
          Icon(
            _syncError != null
                ? Icons.cloud_off
                : (_syncing || _pending > 0
                      ? Icons.cloud_upload_outlined
                      : Icons.cloud_done),
            color: _syncError != null ? AppColors.error : AppColors.primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 12))),
          if (_syncing)
            const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            TextButton(
              onPressed: () => _requestSync(visible: true),
              child: const Text('Sync'),
            ),
        ],
      ),
    );
  }

  void _selectTab(int index) {
    if (index != _currentIndex) setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onProfileTap: () => _selectTab(2)),
      const HistoryScreen(),
      ProfileScreen(user: widget.user, onExit: widget.onExit),
    ];
    return Scaffold(
      // Recreate the current tab only when the server changes visible data.
      body: KeyedSubtree(
        key: ValueKey('$_currentIndex:$_revision'),
        child: screens[_currentIndex],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.user != null)
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.bottomCenter,
              child: _showSyncNotice || _pending > 0 || _syncError != null
                  ? _syncBanner()
                  : const SizedBox(width: double.infinity),
            ),
          BottomNavBar(currentIndex: _currentIndex, onTap: _selectTab),
        ],
      ),
    );
  }
}
