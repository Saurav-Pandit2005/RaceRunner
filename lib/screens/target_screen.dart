import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../services/settings_service.dart';
import '../models/app_settings.dart';
import 'running_screen.dart';

class TargetScreen extends StatefulWidget {
  const TargetScreen({super.key});
  @override
  State<TargetScreen> createState() => _TargetScreenState();
}

class _TargetScreenState extends State<TargetScreen> {
  static const distances = <double>[0.4, 0.8, 1, 3, 5];
  AppSettings _settings = const AppSettings();
  double selectedDistance = 5;
  bool isCustom = false, _loading = true;
  final customController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await SettingsService().getSettings();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        selectedDistance = settings.defaultTarget;
        isCustom = true;
        for (final preset in distances) {
          if ((preset - selectedDistance).abs() < 0.000001) {
            selectedDistance = preset;
            isCustom = false;
            break;
          }
        }
        if (isCustom) {
          customController.text = settings
              .displayDistance(selectedDistance)
              .toString();
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load default target; using 5 km'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    customController.dispose();
    super.dispose();
  }

  double get targetKilometers => isCustom
      ? _settings.toKilometers(
          double.tryParse(customController.text.trim()) ?? 0,
        )
      : selectedDistance;
  double get targetDistance => _settings.displayDistance(targetKilometers);

  String _presetLabel(double km) {
    if (_settings.useMiles) {
      return '${_settings.displayDistance(km).toStringAsFixed(2)} mi';
    }
    return km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(0)} km';
  }

  void _startRun() {
    final distance = targetKilometers;
    if (!distance.isFinite || distance <= 0 || distance > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a positive target, up to 1000 km')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RunningScreen(targetDistance: distance),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Set Your Target')),
    body: SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'YOUR RUN. YOUR GOAL.',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'How far will you run?',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose your target distance.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  _buildDistanceCard(),
                  const SizedBox(height: 28),
                  const Text(
                    'Select Distance',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisExtent: 64,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      ...distances.map(
                        (distance) => _selectionTile(
                          _presetLabel(distance),
                          !isCustom && selectedDistance == distance,
                          () => setState(() {
                            selectedDistance = distance;
                            isCustom = false;
                          }),
                        ),
                      ),
                      _selectionTile(
                        'Custom',
                        isCustom,
                        () => setState(() => isCustom = true),
                      ),
                    ],
                  ),
                  if (isCustom) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: customController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Enter distance',
                        suffixText: _settings.distanceUnit,
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppColors.primary),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your run will automatically stop when you reach your target.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _startRun,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Start Run'),
                  ),
                ],
              ),
            ),
    ),
  );
  Widget _buildDistanceCard() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        const Icon(Icons.flag_outlined, color: AppColors.primary, size: 32),
        const SizedBox(height: 12),
        Text(
          targetDistance.isFinite ? targetDistance.toStringAsFixed(2) : '--',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 54,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          _settings.useMiles ? 'TARGET MILES' : 'TARGET KILOMETERS',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            letterSpacing: 2,
          ),
        ),
      ],
    ),
  );
  Widget _selectionTile(String label, bool selected, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.black : AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
}
