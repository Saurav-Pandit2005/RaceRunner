import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import '../services/settings_service.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  const EditProfileScreen({super.key, required this.profile});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _age = TextEditingController(
    text: widget.profile.age?.toString() ?? '',
  );
  late final _height = TextEditingController(
    text: widget.profile.height?.toString() ?? '',
  );
  late final _weight = TextEditingController(
    text: widget.profile.weight?.toString() ?? '',
  );
  bool _saving = false;
  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  String? _number(String? value, double max, {bool integer = false}) {
    if (value == null || value.trim().isEmpty) return null;
    final n = integer
        ? int.tryParse(value.trim())
        : double.tryParse(value.trim());
    return n == null || !n.isFinite || n <= 0 || n > max
        ? 'Enter a valid value'
        : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await SettingsService().saveProfile(
        UserProfile(
          name: _name.text.trim(),
          age: int.tryParse(_age.text.trim()),
          height: double.tryParse(_height.text.trim()),
          weight: double.tryParse(_weight.text.trim()),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to save profile. Check connection or sign in again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController c,
    String label,
    String? Function(String?) validator, {
    bool numeric = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: c,
      validator: validator,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.name,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit Profile')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            children: [
              _field(
                _name,
                'Name',
                (v) => v == null || v.trim().isEmpty || v.trim().length > 80
                    ? 'Enter a name (1–80 characters)'
                    : null,
              ),
              _field(
                _age,
                'Age (optional)',
                (v) => _number(v, 120, integer: true),
                numeric: true,
              ),
              _field(
                _height,
                'Height in cm (optional)',
                (v) => _number(v, 300),
                numeric: true,
              ),
              _field(
                _weight,
                'Weight in kg (optional)',
                (v) => _number(v, 500),
                numeric: true,
              ),
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: const Text('Save Profile'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
