import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/run_session.dart';
import '../models/run_outcome.dart';
import '../models/app_settings.dart';
import '../utils/run_formatter.dart';
import '../services/storage_service.dart';
import '../services/settings_service.dart';

import '../core/constants/app_colors.dart';
import '../services/location_service.dart';
import '../widgets/stat_card.dart';
import 'result_screen.dart';

class RunningScreen extends StatefulWidget {
  final double targetDistance;

  const RunningScreen({super.key, required this.targetDistance});

  @override
  State<RunningScreen> createState() => _RunningScreenState();
}

class _RunningScreenState extends State<RunningScreen> {
  final LocationService _locationService = LocationService();
  final StorageService _storageService = StorageService();
  AppSettings _settings = const AppSettings();
  final Stopwatch _stopwatch = Stopwatch();

  StreamSubscription<Position>? _positionSubscription;
  Timer? _timer;
  Position? _previousPosition;

  double _distance = 0;
  double _speed = 0;
  double _accuracy = 0;

  bool _stopDialogOpen = false;
  bool _isPaused = false;
  bool _isFinished = false;
  bool _isLoading = true;
  bool _gpsReady = false;

  String _gpsStatus = 'Connecting GPS...';

  int get _seconds => _stopwatch.elapsed.inSeconds;

  double get _progress =>
      (_distance / widget.targetDistance).clamp(0.0, 1.0).toDouble();

  double get _remaining => math.max(0.0, widget.targetDistance - _distance);

  String get _formattedTime {
    final hours = _seconds ~/ 3600;
    final minutes = (_seconds % 3600) ~/ 60;
    final seconds = _seconds % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String get _averagePace =>
      RunFormatter.formatPace(_seconds, _settings.displayDistance(_distance));

  @override
  void initState() {
    super.initState();
    _initializeRun();
  }

  Future<void> _initializeRun() async {
    try {
      final allowed = await _locationService.checkPermission();

      if (!mounted || _isFinished) return;

      if (!allowed) {
        setState(() {
          _isLoading = false;
          _gpsStatus = 'Location permission required';
        });
        return;
      }

      final settings = await SettingsService().getSettings();
      if (!mounted || _isFinished) return;
      setState(() => _settings = settings);
      await _setWakeLock(settings.keepAwake);
      if (!mounted || _isFinished) {
        await _setWakeLock(false);
        return;
      }

      _positionSubscription = _locationService
          .getPositionStream(backgroundTracking: settings.backgroundTracking)
          .listen(
            _onPositionChanged,
            onError: (Object error) {
              if (!mounted || _isFinished) return;

              _stopwatch.stop();

              setState(() {
                _gpsReady = false;
                _isPaused = true;
                _isLoading = false;
                _speed = 0;
                _previousPosition = null;
                _gpsStatus = 'GPS unavailable';
              });
            },
          );

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_isFinished) {
          setState(() {});
        }
      });
    } catch (error) {
      await _setWakeLock(false);
      if (!mounted || _isFinished) return;

      setState(() {
        _isLoading = false;
        _gpsStatus = 'Unable to start GPS';
      });
    }
  }

  void _onPositionChanged(Position position) {
    if (!mounted || _isFinished) return;

    if (!position.accuracy.isFinite ||
        position.accuracy <= 0 ||
        position.accuracy > 25) {
      setState(() {
        _accuracy = position.accuracy;
        _gpsReady = false;
        _speed = 0;
        _previousPosition = null;
        _gpsStatus = 'Weak GPS signal';
      });
      return;
    }

    setState(() {
      _accuracy = position.accuracy;
      _gpsReady = true;
      _isLoading = false;
      _gpsStatus = 'GPS Active';

      if (_isPaused) return;

      if (!_stopwatch.isRunning) {
        _stopwatch.start();
      }

      if (_previousPosition != null) {
        final meters = _locationService.calculateDistance(
          _previousPosition!,
          position,
        );

        final elapsed =
            position.timestamp
                .difference(_previousPosition!.timestamp)
                .inMilliseconds /
            1000;

        // Reject small GPS drift and unrealistic jumps.
        if (meters >= 3 && elapsed > 0 && meters / elapsed <= 12) {
          _distance += meters / 1000;
        }
      }

      _speed = position.speed.isFinite
          ? math.max(0.0, position.speed * 3.6)
          : 0;

      _previousPosition = position;
    });

    if (_distance >= widget.targetDistance) {
      _finishRun();
    }
  }

  void _togglePause() {
    if (_isFinished || (_isPaused && !_gpsReady)) return;

    setState(() {
      _isPaused = !_isPaused;
      _previousPosition = null;
      _speed = 0;

      if (_isPaused) {
        _stopwatch.stop();
      } else {
        _stopwatch.start();
      }
    });
  }

  Future<void> _setWakeLock(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (error) {
      debugPrint('Wake lock unavailable: $error');
    }
  }

  Future<void> _confirmStop() async {
    if (_isFinished || _stopDialogOpen) return;
    _stopDialogOpen = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finish your run?'),
        content: const Text('Your current running session will end.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Finish',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    _stopDialogOpen = false;
    if (confirmed == true && mounted) {
      _finishRun();
    }
  }

  Future<void> _finishRun() async {
    if (_isFinished || !mounted) return;

    _isFinished = true;
    _stopwatch.stop();
    _timer?.cancel();
    try {
      await _positionSubscription?.cancel();
    } catch (error) {
      debugPrint('GPS cleanup failed: $error');
    } finally {
      await _setWakeLock(false);
    }
    _positionSubscription = null;

    final now = DateTime.now();
    final session = RunSession(
      id: StorageService.newSessionId(),
      date: now,
      distance: _distance,
      targetDistance: widget.targetDistance,
      duration: _seconds,
    );

    if (classifyRun(
          distance: session.distance,
          targetDistance: session.targetDistance,
          duration: session.duration,
        ) !=
        RunOutcome.cancelled) {
      try {
        final synced = await _storageService.saveRun(session);
        if (!synced && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Run saved locally. Cloud upload pending.'),
            ),
          );
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Unable to save running session')),
          );
        }
      }
    }

    if (!mounted) return;
    if (_stopDialogOpen) {
      Navigator.of(context, rootNavigator: true).pop();
      _stopDialogOpen = false;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          distance: _distance,
          targetDistance: widget.targetDistance,
          duration: _seconds,
          averagePace: _averagePace,
          settings: _settings,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _positionSubscription?.cancel();
    _stopwatch.stop();
    unawaited(_setWakeLock(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _isFinished,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmStop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Live Run'),
          actions: [
            Icon(
              Icons.gps_fixed,
              size: 16,
              color: _gpsReady ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              _gpsReady ? 'GPS Active' : 'GPS',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'ELAPSED TIME',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    letterSpacing: 2,
                    fontSize: 12,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  _formattedTime,
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 24),

                _buildProgressCircle(),

                const SizedBox(height: 20),

                Text(
                  _isPaused ? 'Run Paused' : _gpsStatus,
                  style: TextStyle(
                    color: _gpsReady
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),

                if (_isLoading) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Waiting for an accurate GPS signal...',
                    textAlign: TextAlign.center,
                  ),
                ],

                const SizedBox(height: 24),

                _buildStatistics(),

                const SizedBox(height: 24),

                _buildControls(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgressCircle() {
    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: _progress,
              strokeWidth: 12,
              strokeCap: StrokeCap.round,
              backgroundColor: AppColors.border,
              color: AppColors.primary,
            ),
          ),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'DISTANCE',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  letterSpacing: 2,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                _settings.displayDistance(_distance).toStringAsFixed(2),
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                'of ${_settings.displayDistance(widget.targetDistance).toStringAsFixed(2)} ${_settings.distanceUnit}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),

              const SizedBox(height: 10),

              Text(
                '${(_progress * 100).toStringAsFixed(1)}% completed',
                style: const TextStyle(color: AppColors.primary, fontSize: 13),
              ),
            ],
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
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      mainAxisExtent: 140,
      children: [
        StatCard(
          title: 'Current Speed',
          value: _settings.displayDistance(_speed).toStringAsFixed(1),
          unit: _settings.speedUnit,
          icon: Icons.speed,
        ),
        StatCard(
          title: 'Average Pace',
          value: _averagePace,
          unit: 'min/${_settings.distanceUnit}',
          icon: Icons.timer_outlined,
        ),
        StatCard(
          title: 'Remaining',
          value: _settings.displayDistance(_remaining).toStringAsFixed(2),
          unit: _settings.distanceUnit,
          icon: Icons.flag_outlined,
        ),
        StatCard(
          title: 'GPS Accuracy',
          value: _accuracy > 0 ? _accuracy.toStringAsFixed(0) : '--',
          unit: 'm',
          icon: Icons.gps_fixed,
        ),
      ],
    );
  }

  Widget _buildControls() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed:
                !_isFinished &&
                    (_gpsReady || (!_isPaused && _stopwatch.isRunning))
                ? _togglePause
                : null,
            icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
            label: Text(_isPaused ? 'Resume' : 'Pause'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 56),
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.primary,
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: ElevatedButton.icon(
            onPressed: _confirmStop,
            icon: const Icon(Icons.stop),
            label: const Text('Stop Run'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 56),
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
