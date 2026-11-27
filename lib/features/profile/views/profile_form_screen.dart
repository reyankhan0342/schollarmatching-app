import 'package:flutter/material.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../viewmodels/profile_viewmodel.dart';

/// Personal profile editor. Research data has its own dedicated Laravel resource.
class ProfileFormScreen extends StatefulWidget {
  const ProfileFormScreen({super.key, required this.vm});
  final ProfileViewModel vm;
  @override State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _form = GlobalKey<FormState>();
  static const _fields = <String, String>{
    'phone': 'Phone number', 'date_of_birth': 'Date of birth (YYYY-MM-DD)',
    'gender': 'Gender', 'nationality': 'Nationality', 'country': 'Country',
    'state': 'State / Province', 'city': 'City', 'postal_code': 'Postal code',
    'permanent_address': 'Permanent address', 'bio': 'About you',
  };
  final _controllers = <String, TextEditingController>{
    for (final key in _fields.keys) key: TextEditingController(),
  };
  bool _loaded = false;

  @override void initState() {
    super.initState();
    widget.vm.addListener(_changed);
    widget.vm.load();
  }

  void _changed() {
    if (!mounted) return;
    if (!_loaded && widget.vm.profile != null) {
      for (final entry in _controllers.entries) {
        entry.value.text = widget.vm.profile!.data[entry.key]?.toString() ?? '';
      }
      _loaded = true;
    }
    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final data = <String, dynamic>{for (final entry in _controllers.entries)
      entry.key: entry.value.text.trim().isEmpty ? null : entry.value.text.trim()};
    final saved = await widget.vm.save(data);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(saved ? 'Profile saved' : widget.vm.error ?? 'Save failed')));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Personal profile')),
    body: widget.vm.busy && widget.vm.profile == null
      ? const Center(child: CircularProgressIndicator())
      : ListView(children: [
          const GradientHeader(title: 'Your profile',
            subtitle: 'Private student details', icon: Icons.person_outline),
          Padding(padding: AppSpacing.page, child: Form(key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (widget.vm.error != null) Padding(padding: const EdgeInsets.only(bottom: 12),
                child: Text(widget.vm.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error))),
              for (final field in _fields.entries) Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: TextFormField(controller: _controllers[field.key],
                  maxLines: field.key == 'bio' || field.key == 'permanent_address' ? 3 : 1,
                  decoration: InputDecoration(labelText: field.value),
                  validator: field.key == 'date_of_birth' ? (value) {
                    if ((value ?? '').isEmpty) return null;
                    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value!)) {
                      return 'Use YYYY-MM-DD';
                    }
                    final day = DateTime.tryParse(value);
                    return day != null && !day.isAfter(DateTime.now())
                      ? null : 'Enter a valid past date';
                  } : null)),
              const SizedBox(height: 8),
              FilledButton.icon(onPressed: widget.vm.busy ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(widget.vm.busy ? 'Saving...' : 'Save profile')),
              const SizedBox(height: 20),
            ]))),
        ]),
  );

  @override void dispose() {
    widget.vm.removeListener(_changed);
    for (final controller in _controllers.values) { controller.dispose(); }
    super.dispose();
  }
}
