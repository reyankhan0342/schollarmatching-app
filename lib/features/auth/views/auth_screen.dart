import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Responsive sign-up, sign-in and real email OTP challenge in one flow.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.vm});
  final AuthViewModel vm;
  @override State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();
  bool _register = false;
  bool _obscure = true;

  @override void initState() { super.initState(); widget.vm.addListener(_refresh); }
  void _refresh() { if (mounted) setState(() {}); }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await widget.vm.login(_email.text, _password.text,
      name: _register ? _name.text : null);
    if (ok && mounted) _otp.clear();
  }

  Future<void> _verify() async {
    final ok = await widget.vm.verifyOtp(_otp.text.trim());
    if (ok && mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }

  Widget _otpForm(BuildContext context) {
    final challenge = widget.vm.challenge!;
    final left = challenge.expiresAt.difference(DateTime.now()).inSeconds;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Text('Verify your email', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 10),
      Text('Enter the latest code sent to ${challenge.maskedEmail}. Codes expire after 5 minutes.'),
      const SizedBox(height: 22),
      TextField(controller: _otp, keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done, maxLength: 6, autofocus: true,
        decoration: const InputDecoration(labelText: 'Six-digit verification code',
          prefixIcon: Icon(Icons.verified_user_outlined)), onSubmitted: (_) => _verify()),
      const SizedBox(height: 8),
      FilledButton.icon(onPressed: widget.vm.loading ? null : _verify,
        icon: const Icon(Icons.check_circle_outline),
        label: Text(widget.vm.loading ? 'Verifying...' : 'Verify and sign in')),
      const SizedBox(height: 8),
      TextButton(onPressed: widget.vm.loading ? null : () async {
        final ok = await widget.vm.resendOtp();
        if (ok && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('A new code was sent to your email.')));
        }
      }, child: const Text('Resend code (60-second cooldown)')),
      TextButton(onPressed: widget.vm.loading ? null : widget.vm.cancelOtp,
        child: const Text('Back to sign in')),
      if (left <= 0) const Text('Code may have expired. Request a new one or sign in again.'),
    ]);
  }

  Widget _credentials(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 16),
      Text(_register ? 'Create your student account' : 'Welcome back',
        style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(_register ? 'Start your research journey' : 'Sign in to manage your research profile'),
      const SizedBox(height: 22),
      Form(key: _form, child: Column(children: [
        if (_register) ...[
          TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
            validator: (value) => (value ?? '').trim().length < 2 ? 'Enter your full name' : null),
          const SizedBox(height: 14),
        ],
        TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.alternate_email)),
          validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((value ?? '').trim())
            ? null : 'Enter a valid email'),
        const SizedBox(height: 14),
        TextFormField(controller: _password, obscureText: _obscure,
          decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined))),
          validator: (value) => (value ?? '').length < 8 ? 'Minimum 8 characters' : null),
      ])),
      const SizedBox(height: 22),
      FilledButton(onPressed: widget.vm.loading ? null : _submit,
        child: Text(widget.vm.loading ? 'Please wait...' : _register ? 'Create account' : 'Send login code')),
      TextButton(onPressed: widget.vm.loading ? null : () => setState(() => _register = !_register),
        child: Text(_register ? 'Already registered? Sign in' : 'New student? Register')),
      const SizedBox(height: 12),
      const Card(child: Padding(padding: EdgeInsets.all(14),
        child: Row(children: [Icon(Icons.lock_outline, color: AppColors.green), SizedBox(width: 10),
          Expanded(child: Text('We send an email code before issuing your secure session.'))]))),
    ]);

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account')),
    body: SafeArea(child: ListView(children: [
      const GradientHeader(title: 'ScholarMatch',
        subtitle: 'Discover your research future', icon: Icons.auto_awesome),
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 540),
        child: Padding(padding: const EdgeInsets.all(22), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (widget.vm.challenge != null) _otpForm(context) else _credentials(context),
            if (widget.vm.error != null) Padding(padding: const EdgeInsets.only(top: 12),
              child: Text(widget.vm.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error))),
          ])))),
    ])),
  );

  @override void dispose() {
    widget.vm.removeListener(_refresh);
    _name.dispose(); _email.dispose(); _password.dispose(); _otp.dispose();
    super.dispose();
  }
}
