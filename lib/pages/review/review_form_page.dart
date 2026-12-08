import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/benerin_api.dart';
import '../../models/review.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/module_page.dart';
import '../../widgets/module_state.dart';
import '../../widgets/review_widgets.dart';

/// One basic Form is shared by E03 (POST) and E05 (PATCH).
class ReviewFormPage extends StatefulWidget {
  const ReviewFormPage({
    super.key,
    required this.api,
    required this.repairId,
    required this.itemName,
    required this.mitraName,
    this.completedAt,
    this.review,
    this.onSignIn,
  });

  final BenerinApi api;
  final int repairId;
  final String itemName, mitraName;
  final String? completedAt;
  final Review? review;
  final Future<bool> Function()? onSignIn;

  @override
  State<ReviewFormPage> createState() => _ReviewFormPageState();
}

class _ReviewFormPageState extends State<ReviewFormPage> {
  final _form = GlobalKey<FormState>();
  late final _comment = TextEditingController(
    text: widget.review?.comment ?? '',
  );
  late int _rating = widget.review?.rating ?? 0;
  var _saving = false;
  ApiException? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    var saved = false;
    try {
      final review = widget.review;
      if (review == null) {
        await widget.api.createReview(
          widget.repairId,
          _rating,
          _comment.text.trim(),
        );
      } else {
        await widget.api.updateReview(review.id, _rating, _comment.text.trim());
      }
      saved = true;
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted || !saved) return;
    // Allow PopScope to rebuild after saving before returning to the list.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = widget.review != null;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? 'Edit Ulasan' : 'Tulis Ulasan')),
        body: ModulePage(
          children: [
            ReviewRepairSummary(
              itemName: widget.itemName,
              mitraName: widget.mitraName,
              date: widget.completedAt,
            ),
            const SizedBox(height: AppSpacing.section),
            Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bagaimana pengalamanmu?',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text('Pilih 1–5 bintang untuk hasil reparasinya.'),
                  const SizedBox(height: AppSpacing.sm),
                  FormField<int>(
                    initialValue: _rating,
                    validator: (_) => _rating < 1 || _rating > 5
                        ? 'Pilih rating 1–5 bintang.'
                        : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AbsorbPointer(
                          absorbing: _saving,
                          child: ReviewStars(
                            rating: _rating,
                            onChanged: (value) {
                              field.didChange(value);
                              setState(() {
                                _rating = value;
                                _error = null;
                              });
                            },
                          ),
                        ),
                        if (field.errorText != null ||
                            _error?.fieldErrors['rating'] != null)
                          Text(
                            field.errorText ?? _error!.fieldErrors['rating']!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Ceritakan pengalamanmu',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _comment,
                    enabled: !_saving,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 1000,
                    // Let Form show a useful error instead of silently truncating paste.
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: InputDecoration(
                      labelText: 'Komentar (opsional)',
                      hintText: 'Apa yang kamu suka dari hasil reparasinya?',
                      helperText: 'Maksimal 1.000 karakter',
                      errorText: _error?.fieldErrors['comment'],
                    ),
                    validator: (value) => (value ?? '').runes.length > 1000
                        ? 'Komentar maksimal 1.000 karakter.'
                        : null,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ModuleState(
                      icon: Icons.error_outline,
                      message: _error!.message,
                      isError: true,
                      action: _error!.needsSignIn && widget.onSignIn != null
                          ? ReviewErrorAction(
                              error: _error!,
                              onSignIn: widget.onSignIn,
                              onRetry: () {
                                if (mounted) setState(() => _error = null);
                              },
                            )
                          : null,
                    ),
                  ],
                  if (_saving) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const LinearProgressIndicator(
                      semanticsLabel: 'Menyimpan ulasan',
                    ),
                  ],
                  if (editing) ...[
                    const SizedBox(height: AppSpacing.lg),
                    TextButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Batalkan perubahan'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: FilledButton(
              onPressed: _saving || _rating < 1 ? null : _submit,
              child: Text(
                _saving
                    ? 'Menyimpan…'
                    : editing
                    ? 'Simpan Perubahan'
                    : 'Kirim Ulasan',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
