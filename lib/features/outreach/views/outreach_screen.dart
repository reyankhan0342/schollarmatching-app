import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../models/outreach_message.dart';
import '../viewmodels/outreach_viewmodel.dart';

/// Consent-based Gmail sending, private drafts, and manual reply tracking.
class OutreachScreen extends StatefulWidget {
  const OutreachScreen({super.key, required this.vm});
  final OutreachViewModel vm;
  @override State<OutreachScreen> createState() => _OutreachScreenState();
}

class _OutreachScreenState extends State<OutreachScreen> {
  @override void initState() {
    super.initState(); widget.vm.addListener(_refresh); widget.vm.load();
  }

  void _refresh() { if (mounted) setState(() {}); }

  Future<void> _connect() async {
    final url = await widget.vm.connectUrl();
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Could not open Google authorization.');
    }
  }

  Future<void> _compose([OutreachMessage? existing]) async {
    final key = GlobalKey<FormState>();
    final name = TextEditingController(text: existing?.professorName ?? '');
    final email = TextEditingController(text: existing?.professorEmail ?? '');
    final university = TextEditingController(text: existing?.universityName ?? '');
    final subject = TextEditingController(text: existing?.subject ?? '');
    final body = TextEditingController(text: existing?.body ?? '');
    final researchTopic = TextEditingController();
    final studentGoal = TextEditingController();
    bool attachCv = existing?.attachCv ?? false, saving = false;
    String? error;
    await showDialog<void>(context: context, builder: (outer) => StatefulBuilder(
      builder: (context, setForm) => AlertDialog(
        title: Text(existing == null ? 'New professor outreach draft' : 'Edit professor outreach draft'),
        content: SizedBox(width: 560, child: SingleChildScrollView(child: Form(
          key: key, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Professor name (optional)')),
            const SizedBox(height: 10),
            TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Professor email'),
              validator: (v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim())
                ? null : 'Enter a real professor email address'),
            const SizedBox(height: 10),
            TextFormField(controller: university,
              decoration: const InputDecoration(labelText: 'University (optional)')),
            const SizedBox(height: 10),
            TextFormField(controller: subject, decoration: const InputDecoration(labelText: 'Subject'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
            const SizedBox(height: 10),
            TextFormField(controller: body, minLines: 5, maxLines: 10,
              decoration: const InputDecoration(labelText: 'Email body'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
            const SizedBox(height: 10),
            TextFormField(controller: researchTopic,
              decoration: const InputDecoration(labelText: 'Research topic (for optional AI draft)')),
            const SizedBox(height: 10),
            TextFormField(controller: studentGoal, maxLines: 2,
              decoration: const InputDecoration(labelText: 'Your research goal (for optional AI draft)')),
            OutlinedButton.icon(onPressed: saving ? null : () async {
              if (name.text.trim().isEmpty || researchTopic.text.trim().isEmpty ||
                  studentGoal.text.trim().isEmpty) {
                setForm(() => error = 'Professor name, research topic and goal are required for AI drafting.');
                return;
              }
              final consent = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
                title: const Text('Share details with AI?'),
                content: const Text('Your student name, professor name, university, topic and goal will be sent to the configured AI provider to draft an email. Review the output before sending.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Generate draft')),
                ],
              ));
              if (consent != true || !context.mounted) return;
              setForm(() { saving = true; error = null; });
              final draft = await widget.vm.generateEmailDraft(
                professorName: name.text.trim(),
                researchTopic: researchTopic.text.trim(),
                studentGoal: studentGoal.text.trim(),
                universityName: university.text.trim().isEmpty ? null : university.text.trim());
              if (!context.mounted) return;
              setForm(() {
                saving = false;
                if (draft == null) { error = widget.vm.error; }
                else {
                  body.text = draft;
                  if (subject.text.trim().isEmpty) subject.text = 'Prospective research student - supervision inquiry';
                }
              });
            }, icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Generate optional AI email draft')),
            SwitchListTile(value: attachCv, title: const Text('Attach my uploaded PDF CV'),
              onChanged: (value) => setForm(() => attachCv = value)),
            if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ])))),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
          FilledButton(onPressed: saving ? null : () async {
            if (!key.currentState!.validate()) return;
            setForm(() { saving = true; error = null; });
            final fields = <String, dynamic>{
              'professor_name': name.text.trim().isEmpty ? null : name.text.trim(),
              'professor_email': email.text.trim(),
              'university_name': university.text.trim().isEmpty ? null : university.text.trim(),
              'subject': subject.text.trim(), 'body': body.text.trim(),
              'attach_cv': attachCv,
            };
            final success = existing == null
                ? await widget.vm.saveDraft(fields)
                : await widget.vm.updateDraft(existing.id, fields);
            if (!context.mounted) return;
            if (success) { Navigator.pop(context); _toast('Draft saved. Review before sending.'); }
            else { setForm(() { saving = false; error = widget.vm.error; }); }
          }, child: Text(saving ? 'Saving...' : 'Save draft')),
        ],
      )));
    // Dialog is dismissed before the temporary controllers are disposed.
    name.dispose(); email.dispose(); university.dispose(); subject.dispose(); body.dispose();
    researchTopic.dispose(); studentGoal.dispose();
  }

  Future<void> _send(OutreachMessage message) async {
    if (!widget.vm.connected) { _toast('Connect your Gmail account first.'); return; }
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Send from your Gmail?'),
      content: Text('Send "${message.subject}" to ${message.professorEmail}? This cannot be undone.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send email'))],
    ));
    if (confirm != true) return;
    final ok = await widget.vm.send(message.id);
    _toast(ok ? 'Gmail accepted your message.' : widget.vm.error ?? 'Sending failed');
  }

  Future<void> _disconnect() async {
    final ok = await widget.vm.disconnect();
    _toast(ok ? 'Gmail disconnected' : widget.vm.error ?? 'Error');
  }

  void _toast(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Outreach'), actions: [
      IconButton(tooltip: 'Refresh Gmail connection and drafts',
        onPressed: widget.vm.busy ? null : widget.vm.load,
        icon: const Icon(Icons.refresh_rounded)),
    ]),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: widget.vm.busy ? null : () => _compose(),
      icon: const Icon(Icons.edit_outlined), label: const Text('New draft')),
    body: RefreshIndicator(onRefresh: widget.vm.load, child: ListView(children: [
      const GradientHeader(title: 'Professor outreach',
        subtitle: 'Send from your own Gmail, track responses', icon: Icons.mark_email_read_outlined),
      Padding(padding: AppSpacing.page, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(widget.vm.connected ? Icons.verified_outlined : Icons.mail_outline),
              const SizedBox(width: 10), Expanded(child: Text(widget.vm.connected
                ? 'Connected: ${widget.vm.connectedEmail ?? "Gmail"}' : 'Connect your Gmail account'))]),
            const SizedBox(height: 12),
            if (!widget.vm.connected) FilledButton.icon(onPressed: widget.vm.busy ? null : _connect,
              icon: const Icon(Icons.link), label: const Text('Connect Gmail securely'))
            else OutlinedButton(onPressed: widget.vm.busy ? null : _disconnect,
              child: const Text('Disconnect Gmail')),
            const SizedBox(height: 6),
            const Text('Google consent is required. SMTP credentials are never used to send as students.'),
          ]))),
        if (widget.vm.error != null) Padding(padding: const EdgeInsets.all(12),
          child: Text(widget.vm.error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        const SizedBox(height: 20),
        Text('Your messages', style: Theme.of(context).textTheme.titleLarge),
        if (widget.vm.busy) const LinearProgressIndicator(),
        if (widget.vm.messages.isEmpty) const Padding(padding: EdgeInsets.all(24),
          child: Text('No messages yet. Create a draft to get started.')),
        for (final message in widget.vm.messages) Card(child: Column(children: [
          ListTile(title: Text(message.subject),
            subtitle: Text('${message.professorEmail}\n${message.universityName.isEmpty ? message.status : "${message.universityName} · ${message.status}"}'),
            isThreeLine: true, trailing: const Icon(Icons.mail_outline)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(message.body, maxLines: 4, overflow: TextOverflow.ellipsis)),
          Wrap(spacing: 6, children: [
            if (message.status == 'draft') TextButton.icon(onPressed: widget.vm.busy ? null : () => _compose(message),
              icon: const Icon(Icons.edit_outlined), label: const Text('Edit draft')),
            if (message.status == 'draft') TextButton.icon(onPressed: widget.vm.busy ? null : () => _send(message),
              icon: const Icon(Icons.send_outlined), label: const Text('Send')),
            if (message.status == 'sent') TextButton.icon(
              onPressed: widget.vm.busy ? null : () async {
                final ok = await widget.vm.markReplied(message.id);
                _toast(ok ? 'Marked as replied (manual)' : widget.vm.error ?? 'Error');
              }, icon: const Icon(Icons.mark_email_read_outlined), label: const Text('Mark replied')),
            TextButton.icon(onPressed: widget.vm.busy ? null : () async {
              final confirm = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
                title: const Text('Remove this outreach record?'),
                content: const Text('This deletes the ScholarMatch tracking record. An email already sent through Gmail cannot be recalled.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Remove')),
                ],
              ));
              if (confirm != true || !mounted) return;
              final ok = await widget.vm.delete(message.id);
              _toast(ok ? 'Record deleted' : widget.vm.error ?? 'Error');
            }, icon: const Icon(Icons.delete_outline), label: const Text('Remove')),
          ]),
        ])),
        const SizedBox(height: 100),
      ])),
    ])),
  );

  @override void dispose() { widget.vm.removeListener(_refresh); super.dispose(); }
}
