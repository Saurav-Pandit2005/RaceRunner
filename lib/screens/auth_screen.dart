import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../core/constants/app_colors.dart';
import '../models/auth_user.dart';
import '../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  final AuthService service;
  final ValueChanged<AuthUser> onAuthenticated;
  final VoidCallback onGuest;
  final VoidCallback? onBack;
  final bool initialRegister;
  const AuthScreen({
    super.key,
    required this.service,
    required this.onAuthenticated,
    required this.onGuest,
    this.onBack,
    this.initialRegister = false,
  });
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  late bool _register = widget.initialRegister;
  bool _busy = false, _hidden = true;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = await widget.service.authenticate(
        email: _email.text.trim(),
        password: _password.text,
        name: _register ? _name.text.trim() : null,
      );
      if (mounted) widget.onAuthenticated(user);
    } catch (e) {
      if (mounted) setState(() => _error = AuthService.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String? Function(String?) validate, {
    bool secret = false,
    bool email = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !_busy,
      validator: validate,
      obscureText: secret && _hidden,
      autocorrect: !secret,
      keyboardType: email ? TextInputType.emailAddress : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        suffixIcon: secret
            ? IconButton(
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
              )
            : null,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.onBack == null && !_busy,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && !_busy) widget.onBack?.call();
    },
    child: Scaffold(
      appBar: widget.onBack == null
          ? null
          : AppBar(
              automaticallyImplyLeading: false,
              leading: IconButton(
                tooltip: 'Back to welcome',
                onPressed: _busy ? null : widget.onBack,
                icon: const Icon(Icons.arrow_back),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: Image.asset(
                          'assets/branding/racerunner_icon.png',
                          width: 92,
                          height: 92,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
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
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      _register ? 'Create account' : 'Welcome back',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _register
                          ? 'Start your running journey.'
                          : 'Sign in to continue your journey.',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    if (_register)
                      _field(
                        'Full name',
                        _name,
                        (v) =>
                            v == null ||
                                v.trim().isEmpty ||
                                v.trim().length > 80
                            ? 'Enter a valid name'
                            : null,
                      ),
                    _field(
                      'Email address',
                      _email,
                      (v) =>
                          v == null ||
                              !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(v.trim()) ||
                              v.trim().length > 254
                          ? 'Enter a valid email'
                          : null,
                      email: true,
                    ),
                    _field(
                      'Password',
                      _password,
                      (v) =>
                          v == null ||
                              v.length < 8 ||
                              utf8.encode(v).length > 72
                          ? 'Use 8 characters minimum, 72 bytes maximum'
                          : null,
                      secret: true,
                    ),
                    if (_register)
                      _field(
                        'Confirm password',
                        _confirm,
                        (v) => v != _password.text
                            ? 'Passwords do not match'
                            : null,
                        secret: true,
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ),
                    ElevatedButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_register ? 'Create Account' : 'Sign In'),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () {
                              setState(() {
                                _register = !_register;
                                _error = null;
                                _confirm.clear();
                              });
                            },
                      child: Text(
                        _register
                            ? 'Already have an account? Sign In'
                            : 'New to RaceRunner? Register',
                      ),
                    ),
                    const Divider(),
                    TextButton(
                      onPressed: _busy ? null : widget.onGuest,
                      child: const Text('Continue as Guest'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
