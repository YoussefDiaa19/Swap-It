import 'package:flutter/material.dart';
import '../theme/swap_colors.dart';

/// Result returned when the user submits a report in [showReportSheet].
class ReportSubmission {
  final String reason;
  final String details;

  const ReportSubmission({
    required this.reason,
    this.details = '',
  });
}

/// Shows a modal bottom sheet for reporting a listing or chat messages.
///
/// Returns [ReportSubmission] when submitted (containing the chosen reason and
/// optional details) and displays a green success SnackBar; returns `null` if cancelled.
Future<ReportSubmission?> showReportSheet(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<String> reasons,
  required String successMessage,
}) async {
  final messenger = ScaffoldMessenger.of(context);

  final submission = await showModalBottomSheet<ReportSubmission>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => _ReportSheetBody(
      title: title,
      subtitle: subtitle,
      reasons: reasons,
    ),
  );

  if (submission != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: SwapColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  successMessage,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    return submission;
  }

  return null;
}

class _ReportSheetBody extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<String> reasons;

  const _ReportSheetBody({
    required this.title,
    required this.subtitle,
    required this.reasons,
  });

  @override
  State<_ReportSheetBody> createState() => _ReportSheetBodyState();
}

class _ReportSheetBodyState extends State<_ReportSheetBody> {
  String? _selectedReason;
  final TextEditingController _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: SwapColors.fill,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: SwapColors.danger,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: SwapColors.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, color: SwapColors.inkSoft),
                  onPressed: () => Navigator.pop(context, false),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.subtitle,
              style: const TextStyle(
                fontSize: 13.5,
                color: SwapColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            RadioGroup<String>(
              groupValue: _selectedReason,
              onChanged: (value) => setState(() => _selectedReason = value),
              child: Column(
                children: [
                  for (final reason in widget.reasons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: _selectedReason == reason
                            ? SwapColors.fill
                            : Colors.white,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _selectedReason == reason
                                ? SwapColors.ink
                                : SwapColors.border,
                          ),
                        ),
                        child: RadioListTile<String>(
                          value: reason,
                          activeColor: SwapColors.ink,
                          dense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10),
                          title: Text(
                            reason,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: _selectedReason == reason
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: SwapColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _notesController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Additional details (optional)...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: SwapColors.subtle,
                ),
                filled: true,
                fillColor: SwapColors.fill,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: SwapColors.ink),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SwapColors.ink,
                        side: const BorderSide(color: SwapColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _selectedReason == null
                          ? null
                          : () => Navigator.pop(
                                context,
                                ReportSubmission(
                                  reason: _selectedReason!,
                                  details: _notesController.text.trim(),
                                ),
                              ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SwapColors.ink,
                        disabledBackgroundColor: SwapColors.border,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Submit Report',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
