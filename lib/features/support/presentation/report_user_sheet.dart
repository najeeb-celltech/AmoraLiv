import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/report_repository.dart';

/// Bottom sheet to report a user: title, details, optional screenshots.
class ReportUserSheet extends StatefulWidget {
  final String targetAuthId;
  final String targetDisplayName;

  const ReportUserSheet({
    super.key,
    required this.targetAuthId,
    required this.targetDisplayName,
  });

  @override
  State<ReportUserSheet> createState() => _ReportUserSheetState();
}

class _ReportUserSheetState extends State<ReportUserSheet> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  final _paths = <String>[];
  bool _submitting = false;
  double _progress = 0;
  String _progressLabel = '';
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_paths.length >= 8) {
      setState(() => _error = 'You can attach up to 8 images.');
      return;
    }
    final remaining = 8 - _paths.length;
    try {
      final picked = await ImagePicker().pickMultiImage(
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked.isEmpty) return;
      setState(() {
        _error = null;
        _paths.addAll(picked.take(remaining).map((x) => x.path));
      });
    } catch (_) {
      setState(() => _error = 'Could not open photo library.');
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final details = _details.text.trim();
    if (title.length < 3) {
      setState(() => _error = 'Add a short title for the report.');
      return;
    }
    if (details.length < 10) {
      setState(() => _error = 'Please describe what happened in more detail.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _progress = 0.02;
      _progressLabel = 'Preparing report…';
      _error = null;
    });

    try {
      await sl<ReportRepository>().submitUserReportWithFiles(
        targetAuthId: widget.targetAuthId,
        title: title,
        details: details,
        filePaths: List<String>.from(_paths),
        onProgress: (p, label) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            _progressLabel = label;
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _progress = 1;
        _progressLabel = 'Submitted';
      });
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      setState(() {
        _error = msg;
        _submitting = false;
        _progress = 0;
        _progressLabel = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final name = widget.targetDisplayName.trim().isEmpty
        ? 'this user'
        : widget.targetDisplayName.trim();

    return PopScope(
      canPop: !_submitting,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: Container(
          decoration: BoxDecoration(
            color: vox.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: vox.border)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: vox.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Text(
                  'Report $name',
                  style: TextStyle(
                    color: vox.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tell us what happened. Screenshots help our team review faster.',
                  style: TextStyle(
                    color: vox.subtle,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.brandPink
                          .withValues(alpha: context.isDark ? 0.16 : 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.brandPink.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(LucideIcons.circleAlert,
                            size: 18, color: AppColors.brandPink),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: vox.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_submitting) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: vox.inputFill,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: vox.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _progressLabel.isEmpty
                                    ? 'Submitting…'
                                    : _progressLabel,
                                style: TextStyle(
                                  color: vox.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              '${(_progress * 100).clamp(0, 100).round()}%',
                              style: const TextStyle(
                                color: AppColors.brandPink,
                                fontWeight: FontWeight.w900,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _progress.clamp(0.02, 1.0),
                            minHeight: 8,
                            backgroundColor: vox.border,
                            color: AppColors.brandPink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                _label('Title', vox),
                const SizedBox(height: 6),
                TextField(
                  controller: _title,
                  enabled: !_submitting,
                  style: TextStyle(color: vox.ink),
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 120,
                  decoration: InputDecoration(
                    hintText: 'e.g. Harassment during call',
                    hintStyle: TextStyle(color: vox.muted),
                    filled: true,
                    fillColor: vox.inputFill,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                _label('Details', vox),
                const SizedBox(height: 6),
                TextField(
                  controller: _details,
                  enabled: !_submitting,
                  style: TextStyle(color: vox.ink),
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 2000,
                  decoration: InputDecoration(
                    hintText:
                        'Describe what happened, when it occurred, and any other details.',
                    hintStyle: TextStyle(color: vox.muted),
                    filled: true,
                    fillColor: vox.inputFill,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _label('Screenshots', vox),
                    const Spacer(),
                    Text(
                      '${_paths.length}/8',
                      style: TextStyle(
                        color: vox.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _paths.length; i++)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_paths[i]),
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          ),
                          if (!_submitting)
                            Positioned(
                              right: -6,
                              top: -6,
                              child: InkWell(
                                onTap: () =>
                                    setState(() => _paths.removeAt(i)),
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: vox.ink,
                                    shape: BoxShape.circle,
                                    border:
                                        Border.all(color: vox.card, width: 2),
                                  ),
                                  child: Icon(LucideIcons.x,
                                      size: 12, color: vox.card),
                                ),
                              ),
                            ),
                        ],
                      ),
                    if (_paths.length < 8 && !_submitting)
                      InkWell(
                        onTap: _pickImages,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: vox.inputFill,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: vox.border),
                          ),
                          alignment: Alignment.center,
                          child: Icon(LucideIcons.imagePlus,
                              color: vox.muted, size: 22),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                AmoraLivPillButton(
                  label: _submitting ? 'Submitting…' : 'Submit report',
                  icon: LucideIcons.send,
                  loading: _submitting,
                  onPressed: _submitting ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text, AmoraLivColors vox) {
    return Text(
      text,
      style: TextStyle(
        color: vox.muted,
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.2,
      ),
    );
  }
}
