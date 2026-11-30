import 'package:ai_girlfriend/api/AuthApi.dart';
import 'package:flutter/material.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _api = RegistrationApis();
  final _email = TextEditingController();
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _email.text = widget.initialEmail;
  }

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _message('Enter a valid email address.');
      return;
    }
    setState(() => _loading = true);
    final result = await _api.requestPasswordReset(email);
    if (!mounted) return;
    setState(() { _loading = false; if (result.isSuccess || result.statusCode == 429) _codeSent = true; });
    _message(result.message);
  }

  Future<void> _reset() async {
    final email = _email.text.trim();
    final otp = _otp.text.trim();
    final newPassword = _password.text;
    final confirmPassword = _confirmPassword.text;

    if (email.isEmpty || !email.contains('@')) {
      _message('Enter a valid email address.');
      return;
    }
    if (otp.length != 6) {
      _message('Enter the 6-digit code from your email.');
      return;
    }
    if (newPassword.length < 4) {
      _message('Password must be at least 4 characters.');
      return;
    }
    if (newPassword != confirmPassword) {
      _message('Passwords do not match.');
      return;
    }
    setState(() => _loading = true);
    final result = await _api.resetPassword(email: email, otp: otp, newPassword: newPassword);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result.isSuccess) {
      _message(result.message);
      Navigator.of(context).pop();
    } else {
      _message(result.message);
    }
  }

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    filled: true,
    fillColor: const Color(0xFF2C2C2C),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(title: const Text('Forgot password'), backgroundColor: Colors.black),
    body: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Reset your password', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('We’ll email a one-time code to your verified address.', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 24),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          textCapitalization: TextCapitalization.none,
          style: const TextStyle(color: Colors.white),
          decoration: _decoration('Email address'),
          enabled: !_loading && !_codeSent,
        ),
        if (_codeSent) ...[
          const SizedBox(height: 16),
          const Text('Check your inbox and spam folder for the code.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          TextField(controller: _otp, keyboardType: TextInputType.number, maxLength: 6, style: const TextStyle(color: Colors.white), decoration: _decoration('6-digit code')),
          const SizedBox(height: 8),
          TextField(
            controller: _password,
            obscureText: _obscurePassword,
            style: const TextStyle(color: Colors.white),
            decoration: _decoration('New password').copyWith(
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white70),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmPassword,
            obscureText: _obscureConfirmPassword,
            style: const TextStyle(color: Colors.white),
            decoration: _decoration('Confirm new password').copyWith(
              suffixIcon: IconButton(
                tooltip: _obscureConfirmPassword ? 'Show password' : 'Hide password',
                icon: Icon(_obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white70),
                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _loading ? null : (_codeSent ? _reset : _sendCode),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE91E63),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
          ),
          child: _loading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_codeSent ? 'Reset password' : 'Send reset code', style: const TextStyle(color: Colors.white)),
        ),
        if (_codeSent)
          TextButton(
            onPressed: _loading ? null : _sendCode,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Send code again', style: TextStyle(color: Colors.white)),
          ),
      ]),
    ))),
  );
}
