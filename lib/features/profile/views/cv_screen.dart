import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../repositories/profile_repository.dart';

/// Private Laravel CV upload/download. Accepted format: PDF up to 2 MB.
class CvScreen extends StatefulWidget {
  const CvScreen({super.key, required this.repository});
  final ProfileRepository repository;
  @override State<CvScreen> createState() => _CvScreenState();
}

class _CvScreenState extends State<CvScreen> {
  bool _busy = true;
  Map<String, dynamic> _cv = {};
  String? _error;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _busy = true);
    try { _cv = await widget.repository.getCv(); _error = null; }
    catch (e) { _error = e.toString(); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _upload() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: ['pdf']);
    if (picked == null || picked.files.single.path == null) return;
    if (picked.files.single.size > 2 * 1024 * 1024) {
      _message('CV must be a PDF smaller than 2 MB.'); return;
    }
    setState(() => _busy = true);
    try {
      await widget.repository.uploadCv(picked.files.single.path!);
      _cv = await widget.repository.getCv();
      _message('CV uploaded securely.');
    } catch (e) { _message(e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      final bytes = await widget.repository.downloadCv();
      final folder = await getApplicationDocumentsDirectory();
      final file = File(path.join(folder.path, 'scholarmatch-cv.pdf'));
      await file.writeAsBytes(bytes, flush: true);
      _message('CV downloaded to ${file.path}');
    } catch (e) { _message(e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    try { await widget.repository.deleteCv(); _cv = {}; _message('CV deleted.'); }
    catch (e) { _message(e.toString()); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _message(String message) {
    if (mounted) ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My CV')),
    body: ListView(children: [
      const GradientHeader(title: 'Curriculum vitae',
        subtitle: 'Upload a PDF for your applications', icon: Icons.description_outlined),
      Padding(padding: AppSpacing.page, child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (_cv.isNotEmpty) Card(child: ListTile(leading: const Icon(Icons.picture_as_pdf),
          title: Text(_cv['original_file_name']?.toString() ?? 'Your CV'),
          subtitle: const Text('Stored privately on ScholarMatch Laravel'))),
        const SizedBox(height: 18),
        FilledButton.icon(onPressed: _busy ? null : _upload,
          icon: const Icon(Icons.upload_file),
          label: Text(_busy ? 'Please wait...' : _cv.isEmpty ? 'Upload PDF CV' : 'Replace PDF CV')),
        if (_cv.isNotEmpty) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _busy ? null : _download,
            icon: const Icon(Icons.download), label: const Text('Download CV')),
          TextButton.icon(onPressed: _busy ? null : _delete,
            icon: const Icon(Icons.delete_outline), label: const Text('Delete CV')),
        ],
      ])),
    ]),
  );
}
