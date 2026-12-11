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
  const ProfileCollectionScreen({
    super.key,
    required this.schema,
    required this.vm,
  });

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
    final controllers = <String, TextEditingController>{};
    final choices = <String, String>{};
    final checks = <String, bool>{};

    for (final field in widget.schema.fields) {
      final existing = item?.data[field.key];
      if (field.kind == 'choice') {
        if (field.choices.isNotEmpty) {
          final existingChoice = existing?.toString();
          choices[field.key] = field.choices.contains(existingChoice)
              ? existingChoice!
              : field.choices.first;
        }
      } else if (field.kind == 'bool') {
        checks[field.key] = existing == true;
      } else {
        final initialText = field.kind == 'list' && existing is List
            ? existing.join(', ')
            : existing?.toString() ?? '';
        controllers[field.key] = TextEditingController(text: initialText);
      }
    }

    bool submitting = false;
    String? formError;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (c, setDialogState) => AlertDialog(
            title: Text(
              item == null
                  ? 'Add ${widget.schema.title}'
                  : 'Edit ${widget.schema.title}',
            ),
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
                                  onChanged: submitting
                                      ? null
                                      : (value) => setDialogState(() {
                                            checks[field.key] = value;
                                          }),
                                )
                              : field.kind == 'choice'
                                  ? DropdownButtonFormField<String>(
                                      initialValue: choices[field.key],
                                      decoration: InputDecoration(
                                        labelText: field.label,
                                      ),
                                      items: field.choices
                                          .map(
                                            (value) => DropdownMenuItem<String>(
                                              value: value,
                                              child: Text(value),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: submitting
                                          ? null
                                          : (value) => setDialogState(() {
                                                if (value != null) {
                                                  choices[field.key] = value;
                                                }
                                              }),
                                    )
                                  : TextFormField(
                                      controller: controllers[field.key],
                                      enabled: !submitting,
                                      maxLines:
                                          field.kind == 'multiline' ? 4 : 1,
                                      keyboardType: field.kind == 'number' ||
                                              field.kind == 'integer'
                                          ? TextInputType.number
                                          : null,
                                      decoration: InputDecoration(
                                        labelText: field.label,
                                      ),
                                      validator: (value) {
                                        final text = (value ?? '').trim();
                                        if (field.required && text.isEmpty) {
                                          return 'Required field';
                                        }
                                        if (text.isEmpty) return null;
                                        if (field.kind == 'number' &&
                                            double.tryParse(text) == null) {
                                          return 'Enter a number';
                                        }
                                        if (field.kind == 'integer' &&
                                            int.tryParse(text) == null) {
                                          return 'Enter an integer';
                                        }
                                        if (field.kind == 'date' &&
                                            !RegExp(r'^\d{4}-\d{2}-\d{2}$')
                                                .hasMatch(text)) {
                                          return 'Use YYYY-MM-DD';
                                        }
                                        if (field.kind == 'url') {
                                          final uri = Uri.tryParse(text);
                                          if (uri == null ||
                                              !['https', 'http']
                                                  .contains(uri.scheme) ||
                                              uri.host.isEmpty) {
                                            return 'Enter valid URL';
                                          }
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
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: submitting
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;

                        // Read the CURRENT text from each controller at Save time.
                        final data = <String, dynamic>{};
                        for (final field in widget.schema.fields) {
                          if (field.kind == 'bool') {
                            data[field.key] = checks[field.key] ?? false;
                            continue;
                          }
                          if (field.kind == 'choice') {
                            if (choices.containsKey(field.key)) {
                              data[field.key] = choices[field.key];
                            }
                            continue;
                          }

                          final value =
                              controllers[field.key]?.text.trim() ?? '';
                          if (value.isEmpty) {
                            // On edit, allow users to clear optional fields.
                            // On create, omit unset optional fields.
                            if (item != null && !field.required) {
                              data[field.key] = null;
                            }
                            continue;
                          }

                          data[field.key] = switch (field.kind) {
                            'integer' => int.parse(value),
                            'number' => double.parse(value),
                            'list' => value
                                .split(',')
                                .map((entry) => entry.trim())
                                .where((entry) => entry.isNotEmpty)
                                .toList(),
                            _ => value,
                          };
                        }

                        debugPrint("[FORM SAVE DEBUG] title=${controllers['title']?.text} research_field=${controllers['research_field']?.text}");

                        setDialogState(() {
                          submitting = true;
                          formError = null;
                        });

                        final ok = item == null
                            ? await widget.vm.create(widget.schema, data)
                            : await widget.vm
                                .update(widget.schema, item.id, data);

                        if (!c.mounted) return;
                        if (ok) {
                          Navigator.pop(c);
                        } else {
                          setDialogState(() {
                            submitting = false;
                            formError = widget.vm.error ?? 'Save failed';
                          });
                        }
                      },
                child: Text(submitting ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        ),
      );
    } finally {
      // The dialog has finished closing; controllers can be safely released.
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  Future<void> _delete(ProfileItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete record?'),
        content: const Text(
          'This also deletes the linked private attachment, if any.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final ok = await widget.vm.delete(widget.schema, item.id);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.vm.error ?? 'Delete failed')),
        );
      }
    }
  }

  bool get hasFile =>
      widget.schema.slug == 'educations' ||
      widget.schema.slug == 'research-proposals';

  Future<String?> _documentType() async {
    return showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Degree document'),
              leading: const Icon(Icons.school_outlined),
              onTap: () => Navigator.pop(sheetContext, 'degree'),
            ),
            ListTile(
              title: const Text('Transcript'),
              leading: const Icon(Icons.description_outlined),
              onTap: () => Navigator.pop(sheetContext, 'transcript'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _upload(ProfileItem item) async {
    final education = widget.schema.slug == 'educations';
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions:
          education ? ['pdf', 'jpg', 'jpeg', 'png'] : ['pdf', 'doc', 'docx'],
    );
    if (picked == null || picked.files.single.path == null) return;
    if (picked.files.single.size > (education ? 10 : 2) * 1024 * 1024) {
      _message('File exceeds size limit');
      return;
    }
    try {
      final type = education ? await _documentType() : 'degree';
      if (type == null) return;
      await widget.vm.repository.uploadAttachment(
        widget.schema,
        item.id,
        picked.files.single.path!,
        type: type,
      );
      _message('Private file uploaded successfully.');
      await widget.vm.list(widget.schema);
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _download(ProfileItem item) async {
    try {
      final type =
          widget.schema.slug == 'educations' ? await _documentType() : 'degree';
      if (type == null) return;
      final bytes = await widget.vm.repository.downloadAttachment(
        widget.schema,
        item.id,
        type: type,
      );
      final folder = await getApplicationDocumentsDirectory();
      final sourceName = widget.schema.slug == 'research-proposals'
          ? item.data['original_file_name']?.toString()
          : item.data['${type}_file_path']?.toString();
      final extension = p.extension(sourceName ?? '').toLowerCase();
      final ext =
          ['.pdf', '.doc', '.docx', '.jpg', '.jpeg', '.png'].contains(extension)
              ? extension
              : '.pdf';
      final file = File(
        p.join(
          folder.path,
          '${widget.schema.slug}_${item.id}_${DateTime.now().millisecondsSinceEpoch}$ext',
        ),
      );
      await file.writeAsBytes(bytes, flush: true);
      _message('Saved private file: ${file.path}');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _removeFile(ProfileItem item) async {
    try {
      final type =
          widget.schema.slug == 'educations' ? await _documentType() : 'degree';
      if (type == null) return;
      await widget.vm.repository.deleteAttachment(
        widget.schema,
        item.id,
        type: type,
      );
      _message('Attachment removed');
      await widget.vm.list(widget.schema);
    } catch (error) {
      _message(error.toString());
    }
  }

  void _message(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.schema.title)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add record'),
        ),
        body: widget.vm.busy && widget.vm.items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () => widget.vm.list(widget.schema),
                child: ListView(
                  padding: AppSpacing.page,
                  children: [
                    if (widget.vm.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          widget.vm.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    if (widget.vm.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(28),
                        child: Center(
                          child:
                              Text('No records yet. Tap Add record to begin.'),
                        ),
                      ),
                    for (final item in widget.vm.items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                title: Text(
                                  item.data[widget.schema.displayKey]
                                          ?.toString() ??
                                      widget.schema.title,
                                ),
                                subtitle: Text(
                                  item.data.entries
                                      .where(
                                        (entry) =>
                                            entry.key != 'id' &&
                                            entry.key !=
                                                widget.schema.displayKey &&
                                            entry.value != null,
                                      )
                                      .take(2)
                                      .map(
                                        (entry) =>
                                            '${entry.key.replaceAll('_', ' ')}: ${entry.value}',
                                      )
                                      .join(' · '),
                                  maxLines: 3,
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') _edit(item);
                                    if (value == 'delete') _delete(item);
                                  },
                                  itemBuilder: (c) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete'),
                                    ),
                                  ],
                                ),
                              ),
                              if (hasFile)
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => _upload(item),
                                      icon: const Icon(Icons.upload_file),
                                      label: const Text('Upload'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _download(item),
                                      icon: const Icon(Icons.download),
                                      label: const Text('Download'),
                                    ),
                                    TextButton.icon(
                                      onPressed: () => _removeFile(item),
                                      icon: const Icon(Icons.delete_outline),
                                      label: const Text('Remove file'),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      );

  @override
  void dispose() {
    widget.vm.removeListener(_rebuild);
    super.dispose();
  }
}
