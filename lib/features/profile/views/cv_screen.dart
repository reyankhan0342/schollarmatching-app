import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/gradient_header.dart';
import '../repositories/profile_repository.dart';

/// Private student CV management. The Laravel API accepts one PDF, up to 2 MB.
class CvScreen extends StatefulWidget {
  const CvScreen({super.key, required this.repository});

  final ProfileRepository repository;

  @override
  State<CvScreen> createState() => _CvScreenState();
}

class _CvScreenState extends State<CvScreen> {
  static const int maxCvBytes = 2 * 1024 * 1024;

  bool _busy = true;
  Map<String, dynamic> _cv = {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final cv = await widget.repository.getCv();
      if (!mounted) return;
      setState(() {
        _cv = cv;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upload() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final selected = result.files.single;
      if (!selected.name.toLowerCase().endsWith('.pdf')) {
        _showMessage('Please select a PDF file.');
        return;
      }
      if (selected.size == 0 || selected.size > maxCvBytes) {
        _showMessage('CV must be a non-empty PDF of 2 MB or smaller.');
        return;
      }

      setState(() {
        _busy = true;
        _error = null;
      });

      // Android document pickers may not return a reusable file path. Reading
      // bytes at selection time makes multipart upload work for both cases.
      Uint8List? bytes = selected.bytes;
      if (bytes == null && selected.path != null) {
        bytes = await File(selected.path!).readAsBytes();
      }
      if (bytes == null || bytes.isEmpty) {
        throw const FileSystemException('Unable to read selected PDF.');
      }
      if (bytes.length > maxCvBytes) {
        throw const FileSystemException('CV exceeds the 2 MB limit.');
      }

      final uploaded = await widget.repository.uploadCvData(
        bytes,
        fileName: selected.name,
      );

      if (!mounted) return;
      setState(() {
        _cv = uploaded;
        _error = null;
      });
      _showMessage('CV uploaded successfully.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      _showMessage('CV upload failed. See the error above.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download() async {
    setState(() => _busy = true);
    try {
      final bytes = await widget.repository.downloadCv();
      if (bytes.isEmpty) throw const FileSystemException('Downloaded CV was empty.');
      final directory = await getApplicationDocumentsDirectory();
      final file = File(path.join(directory.path, 'scholarmatch-cv.pdf'));
      await file.writeAsBytes(bytes, flush: true);
      _showMessage('CV saved to app documents: ${file.path}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      _showMessage('CV download failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete CV?'),
        content: const Text('This removes the stored CV from ScholarMatch.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.repository.deleteCv();
      if (!mounted) return;
      setState(() {
        _cv = {};
        _error = null;
      });
      _showMessage('CV deleted.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
      _showMessage('CV deletion failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('My CV')),
      body: ListView(
        children: [
          const GradientHeader(
            title: 'Curriculum vitae',
            subtitle: 'Upload a PDF for your applications',
            icon: Icons.description_outlined,
          ),
          Padding(
            padding: AppSpacing.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  SelectableText(
                    _error!,
                    style: TextStyle(color: errorColor),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _busy ? null : _load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry loading'),
                  ),
                ],
                if (_cv.isNotEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.picture_as_pdf),
                      title: Text(
                        _cv['original_file_name']?.toString() ?? 'Your CV',
                      ),
                      subtitle: const Text('Stored privately on ScholarMatch'),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _busy ? null : _upload,
                  icon: const Icon(Icons.upload_file),
                  label: Text(
                    _busy
                        ? 'Please wait...'
                        : _cv.isEmpty
                            ? 'Upload PDF CV'
                            : 'Replace PDF CV',
                  ),
                ),
                if (_cv.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _download,
                    icon: const Icon(Icons.download),
                    label: const Text('Save CV to app documents'),
                  ),
                  TextButton.icon(
                    onPressed: _busy ? null : _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Delete CV'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
