import 'package:flutter/material.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../repositories/profile_repository.dart';

/// Laravel account management with explicit confirmation for irreversible actions.
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key, required this.repository, required this.auth});
  final ProfileRepository repository;
  final AuthViewModel auth;
  @override State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  bool _busy = false;
  String? _error;

  @override void initState() {
    super.initState();
    _name.text = widget.auth.user?.name ?? '';
    _email.text = widget.auth.user?.email ?? '';
  }

  Future<void> _saveAccount() async {
    setState(() { _busy = true; _error = null; });
    try {
      final changedEmail = _email.text.trim().toLowerCase() !=
          widget.auth.user?.email.toLowerCase();
      final result = await widget.repository.updateAccount({
        'name': _name.text.trim(),
        'email': _email.text.trim().toLowerCase(),
        if (changedEmail) 'current_password': _currentPassword.text,
      });
      _currentPassword.clear();
      if (result['login_required'] == true || changedEmail) {
        await widget.auth.repository.tokens.clear();
        await widget.auth.restore();
        if (mounted) Navigator.of(context).pop();
      } else {
        await widget.auth.restore();
      }
      _toast(changedEmail
          ? 'Email updated. Sign in with the new email and verify it.'
          : 'Account updated.');
    } catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _changePassword() async {
    if (_newPassword.text.length < 8) {
      _toast('New password must have at least 8 characters.'); return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await widget.repository.changePassword(_currentPassword.text, _newPassword.text);
      _currentPassword.clear(); _newPassword.clear();
      await widget.auth.repository.tokens.clear();
      await widget.auth.restore();
      if (mounted) Navigator.of(context).pop();
      _toast('Password changed. Sign in again.');
    } catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _danger(String label, Future<void> Function(String) action,
      {bool deleteAccount = false}) async {
    final password = TextEditingController();
    final confirmation = TextEditingController();
    String? dialogError;
    bool submitting = false;
    await showDialog<void>(context: context, builder: (outer) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: Text(label),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min,
          children: [
            Text(deleteAccount
                ? 'This permanently deletes your account, records and saved outreach. Type DELETE MY ACCOUNT to continue.'
                : 'This removes the selected profile data. Type RESET to continue.'),
            const SizedBox(height: 12),
            TextField(controller: confirmation,
              decoration: const InputDecoration(labelText: 'Type confirmation phrase')),
            const SizedBox(height: 12),
            TextField(controller: password, obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password')),
            if (dialogError != null) Text(dialogError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ])),
        actions: [
          TextButton(onPressed: submitting ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
          FilledButton(onPressed: submitting ? null : () async {
            final expected = deleteAccount ? 'DELETE MY ACCOUNT' : 'RESET';
            if (confirmation.text != expected || password.text.isEmpty) {
              setDialog(() => dialogError = 'Confirmation phrase or password is missing.');
              return;
            }
            setDialog(() { submitting = true; dialogError = null; });
            try {
              await action(password.text);
              if (deleteAccount) {
                await widget.auth.repository.tokens.clear();
                await widget.auth.restore();
              }
              if (context.mounted) Navigator.pop(context);
              if (deleteAccount && mounted) Navigator.of(this.context).pop();
              _toast(deleteAccount ? 'Account deleted.' : 'Profile data reset.');
            } catch (e) {
              if (context.mounted) setDialog(() { submitting = false; dialogError = e.toString(); });
            }
          }, child: Text(deleteAccount ? 'Delete account' : 'Reset')),
        ],
      )));
    password.dispose(); confirmation.dispose();
  }

  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account settings')),
    body: ListView(children: [
      const GradientHeader(title: 'Account & security',
        subtitle: 'Control your student data', icon: Icons.security_outlined),
      Padding(padding: AppSpacing.page, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        Text('Account information', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
        const SizedBox(height: 12),
        TextField(controller: _email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email address')),
        const SizedBox(height: 10),
        const Text('Changing email requires your current password and a fresh OTP login.'),
        const SizedBox(height: 12),
        TextField(controller: _currentPassword, obscureText: true,
          decoration: const InputDecoration(labelText: 'Current password')),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _saveAccount,
          child: const Text('Save account changes')),
        const Divider(height: 40),
        Text('Change password', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(controller: _newPassword, obscureText: true,
          decoration: const InputDecoration(labelText: 'New password (8+ characters)')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _busy ? null : _changePassword,
          child: const Text('Change password and sign out')),
        const Divider(height: 40),
        Text('Data controls', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _busy ? null : () => _danger(
          'Reset personal profile', widget.repository.resetPersonalProfile),
          child: const Text('Reset personal profile')),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: _busy ? null : () => _danger(
          'Reset research profile', widget.repository.resetResearchProfile),
          child: const Text('Reset research profile')),
        const SizedBox(height: 10),
        TextButton.icon(onPressed: _busy ? null : () => _danger(
          'Permanently delete account', widget.repository.deleteAccount,
          deleteAccount: true),
          icon: const Icon(Icons.delete_forever_outlined),
          label: const Text('Delete my account permanently')),
        const SizedBox(height: 24),
      ])),
    ]),
  );

  @override void dispose() {
    _name.dispose(); _email.dispose(); _currentPassword.dispose();
    _newPassword.dispose(); super.dispose();
  }
}
