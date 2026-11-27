import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../models/profile_models.dart';
import '../models/profile_schemas.dart';
import '../viewmodels/profile_viewmodel.dart';

/// CRUD interface for education, experience, links, proposals and certifications.
class ProfileCollectionScreen extends StatefulWidget {
  const ProfileCollectionScreen(
      {super.key, required this.schema, required this.vm});
  final ProfileSchema schema;
  final ProfileViewModel vm;
  @override
  State<ProfileCollectionScreen> createState() =>
      _ProfileCollectionScreenState();
}

class _ProfileCollectionScreenState extends State<ProfileCollectionScreen> {
  @override
  void initState() {
    super.initState();
    widget.vm.addListener(_rebuild);
    widget.vm.list(widget.schema);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _edit([ProfileItem? item]) async {
    final form = GlobalKey<FormState>();
    final values = <String, TextEditingController>{};
    final choices = <String, String>{};
    final checks = <String, bool>{};

    for (final field in widget.schema.fields) {
      values[field.key] = TextEditingController(
        text: field.kind == 'list' && item?.data[field.key] is List
            ? (item!.data[field.key] as List).join(', ')
            : item?.data[field.key]?.toString() ?? '',
      );
      if (field.kind == 'choice') {
        choices[field.key] =
            field.choices.contains(item?.data[field.key]?.toString())
                ? item!.data[field.key].toString()
                : field.choices.first;
      }
      if (field.kind == 'bool') {
        checks[field.key] = item?.data[field.key] == true;
      }
    }

    bool submitting = false;
    String? formError;

    await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
            builder: (c, setDialogState) => AlertDialog(
                  title: Text(item == null
                      ? 'Add ${widget.schema.title}'
                      : 'Edit ${widget.schema.title}'),
                  content: SizedBox(
                    width: 500,
                    child: SingleChildScrollView(
                      child: Form(
                        key: form,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final field in widget.schema.fields)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: field.kind == 'bool'
                                    ? SwitchListTile(
                                        title: Text(field.label),
                                        value: checks[field.key] ?? false,
                                        onChanged: (v) => setDialogState(() {
                                          checks[field.key] = v;
                                        }),
                                      )
                                    : field.kind == 'choice'
                                        ? DropdownButtonFormField<String>(
                                            initialValue: choices[field.key],
                                            decoration: InputDecoration(
                                                labelText: field.label),
                                            items: field.choices
                                                .map((v) => DropdownMenuItem(
                                                      value: v,
                                                      child: Text(v),
                                                    ))
                                                .toList(),
                                            onChanged: (v) =>
                                                setDialogState(() {
                                              choices[field.key] =
                                                  v ?? field.choices.first;
                                            }),
                                          )
                                        : TextFormField(
                                            controller: values[field.key],
                                            maxLines: field.kind == 'multiline'
                                                ? 4
                                                : 1,
                                            keyboardType:
                                                field.kind == 'number' ||
                                                        field.kind == 'integer'
                                                    ? TextInputType.number
                                                    : null,
                                            decoration: InputDecoration(
                                                labelText: field.label),
                                            validator: (v) {
                                              if (field.required &&
                                                  (v ?? '').trim().isEmpty) {
                                                return 'Required field';
                                              }
                                              if ((v ?? '').trim().isEmpty)
                                                return null;
                                              if (field.kind == 'number' &&
                                                  double.tryParse(v!) == null) {
                                                return 'Enter a number';
                                              }
                                              if (field.kind == 'integer' &&
                                                  int.tryParse(v!) == null) {
                                                return 'Enter an integer';
                                              }
                                              if (field.kind == 'date' &&
                                                  !RegExp(r'^\d{4}-\d{2}-\d{2}$')
                                                      .hasMatch(v!)) {
                                                return 'Use YYYY-MM-DD';
                                              }
                                              if (field.kind == 'url' &&
                                                  !(['https', 'http'].contains(
                                                          Uri.tryParse(v!)
                                                              ?.scheme) &&
                                                      (Uri.tryParse(v)
                                                              ?.host
                                                              .isNotEmpty ??
                                                          false))) {
                                                return 'Enter valid URL';
                                              }
                                              return null;
                                            },
                                          ),
                              ),
                            if (formError != null)
                              Text(
                                formError!,
                                style: TextStyle(
                                  color: Theme.of(c).colorScheme.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                        onPressed: submitting ? null : () => Navigator.pop(c),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                if (!form.currentState!.validate()) return;
                                final data = <String, dynamic>{};
                                for (final field in widget.schema.fields) {
                                  if (field.kind == 'bool') {
                                    data[field.key] =
                                        checks[field.key] ?? false;
                                    continue;
                                  }
                                  if (field.kind == 'choice') {
                                    data[field.key] = choices[field.key];
                                    continue;
                                  }
                                  final v = values[field.key]!.text.trim();
                                  if (v.isEmpty) continue;
                                  data[field.key] = switch (field.kind) {
                                    'integer' => int.parse(v),
                                    'number' => double.parse(v),
                                    'list' => v
                                        .split(',')
                                        .map((e) => e.trim())
                                        .where((e) => e.isNotEmpty)
                                        .toList(),
                                    _ => v
                                  };
                                }
                                setDialogState(() => submitting = true);
                                final ok = item == null
                                    ? await widget.vm
                                        .create(widget.schema, data)
                                    : await widget.vm
                                        .update(widget.schema, item.id, data);
                                if (!c.mounted) return;
                                if (ok) {
                                  Navigator.pop(c);
                                } else {
                                  setDialogState(() {
                                    submitting = false;
                                    formError = widget.vm.error;
                                  });
                                }
                              },
                        child: Text(submitting ? 'Saving...' : 'Save'))
                  ],
                )));
    for (final controller in values.values) {
      controller.dispose();
    }
  }

  Future<void> _delete(ProfileItem item) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                title: const Text('Delete record?'),
                content: const Text(
                    'This also deletes the linked private attachment, if any.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Delete'))
                ]));
    if (confirmed == true) {
      final ok = await widget.vm.delete(widget.schema, item.id);
      if (!ok && mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(widget.vm.error ?? 'Delete failed')));
    }
  }

  bool get hasFile =>
      widget.schema.slug == 'educations' ||
      widget.schema.slug == 'research-proposals';
  Future<String?> _documentType() async {
    return showModalBottomSheet<String>(context: context, builder: (sheetContext) =>
      SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: const Text('Degree document'), leading: const Icon(Icons.school_outlined),
          onTap: () => Navigator.pop(sheetContext, 'degree')),
        ListTile(title: const Text('Transcript'), leading: const Icon(Icons.description_outlined),
          onTap: () => Navigator.pop(sheetContext, 'transcript')),
      ])));
  }

  Future<void> _upload(ProfileItem item) async {
    final education = widget.schema.slug == 'educations';
    final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: education
            ? ['pdf', 'jpg', 'jpeg', 'png']
            : ['pdf', 'doc', 'docx']);
    if (picked == null || picked.files.single.path == null) return;
    if (picked.files.single.size > (education ? 10 : 2) * 1024 * 1024) {
      _message('File exceeds size limit');
      return;
    }
    try {
      final type = education ? await _documentType() : 'degree';
      if (type == null) return;
      await widget.vm.repository.uploadAttachment(widget.schema, item.id, picked.files.single.path!, type: type);
      _message('Private file uploaded successfully.');
      await widget.vm.list(widget.schema);
    } catch (e) {
      _message(e.toString());
    }
  }

  Future<void> _download(ProfileItem item) async {
    try {
      final type = widget.schema.slug == 'educations' ? await _documentType() : 'degree';
      if (type == null) return;
      final bytes = await widget.vm.repository.downloadAttachment(widget.schema, item.id, type: type);
      final folder = await getApplicationDocumentsDirectory();
      // Keep a supported document extension, not a misleading .bin file.
      final sourceName = widget.schema.slug == 'research-proposals'
          ? item.data['original_file_name']?.toString()
          : item.data['${type}_file_path']?.toString();
      final extension = p.extension(sourceName ?? '').toLowerCase();
      final ext = ['.pdf', '.doc', '.docx', '.jpg', '.jpeg', '.png']
          .contains(extension) ? extension : '.pdf';
      final file = File(p.join(folder.path,
          '${widget.schema.slug}_${item.id}_${DateTime.now().millisecondsSinceEpoch}$ext'));
      await file.writeAsBytes(bytes, flush: true);
      _message('Saved private file: ${file.path}');
    } catch (e) {
      _message(e.toString());
    }
  }

  Future<void> _removeFile(ProfileItem item) async {
    try {
      final type = widget.schema.slug == 'educations' ? await _documentType() : 'degree';
      if (type == null) return;
      await widget.vm.repository.deleteAttachment(widget.schema, item.id, type: type);
      _message('Attachment removed');
    } catch (e) {
      _message(e.toString());
    }
  }

  void _message(String m) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(widget.schema.title)),
      floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add record')),
      body: widget.vm.busy && widget.vm.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => widget.vm.list(widget.schema),
              child: ListView(padding: AppSpacing.page, children: [
                if (widget.vm.error != null)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(widget.vm.error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))),
                if (widget.vm.items.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                          child: Text(
                              'No records yet. Tap Add record to begin.'))),
                for (final item in widget.vm.items)
                  Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ListTile(
                                    title: Text(item
                                            .data[widget.schema.displayKey]
                                            ?.toString() ??
                                        widget.schema.title),
                                    subtitle: Text(
                                        item.data.entries
                                            .where((e) =>
                                                e.key != 'id' &&
                                                e.key !=
                                                    widget.schema.displayKey &&
                                                e.value != null)
                                            .take(2)
                                            .map((e) =>
                                                '${e.key.replaceAll('_', ' ')}: ${e.value}')
                                            .join(' · '),
                                        maxLines: 3),
                                    trailing: PopupMenuButton<String>(
                                        onSelected: (v) {
                                          if (v == 'edit') _edit(item);
                                          if (v == 'delete') _delete(item);
                                        },
                                        itemBuilder: (c) => const [
                                              PopupMenuItem(
                                                  value: 'edit',
                                                  child: Text('Edit')),
                                              PopupMenuItem(
                                                  value: 'delete',
                                                  child: Text('Delete'))
                                            ])),
                                if (hasFile)
                                  Wrap(spacing: 6, children: [
                                    TextButton.icon(
                                        onPressed: () => _upload(item),
                                        icon: const Icon(Icons.upload_file),
                                        label: const Text('Upload')),
                                    TextButton.icon(
                                        onPressed: () => _download(item),
                                        icon: const Icon(Icons.download),
                                        label: const Text('Download')),
                                    TextButton.icon(
                                        onPressed: () => _removeFile(item),
                                        icon: const Icon(Icons.delete_outline),
                                        label: const Text('Remove file'))
                                  ]),
                              ]))),
              ])));
  @override
  void dispose() {
    widget.vm.removeListener(_rebuild);
    super.dispose();
  }
}
