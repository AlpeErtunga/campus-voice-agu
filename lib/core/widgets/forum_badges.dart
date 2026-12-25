import 'package:flutter/material.dart';
import '../../features/feed/domain/models/forum_message.dart';
import '../l10n/app_localizations.dart';

typedef StatusUpdateResult = ({String status, String? note});

class VerifiedAguBadge extends StatelessWidget {
  final String label;
  final String tooltip;

  const VerifiedAguBadge({
    super.key,
    required this.label,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.teal.withAlpha(26),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.teal.withAlpha(90), width: 0.7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.verified_rounded,
              size: 12,
              color: Colors.teal,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.teal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  final String label;

  const StatusBadge({
    super.key,
    required this.status,
    required this.label,
  });

  Color _colorForStatus(String s) {
    switch (s) {
      case PostStatuses.inReview:
        return Colors.orange;
      case PostStatuses.resolved:
        return Colors.green;
      case PostStatuses.open:
      default:
        return Colors.blueGrey;
    }
  }

  IconData _iconForStatus(String s) {
    switch (s) {
      case PostStatuses.inReview:
        return Icons.hourglass_top_rounded;
      case PostStatuses.resolved:
        return Icons.check_circle_outline_rounded;
      case PostStatuses.open:
      default:
        return Icons.radio_button_checked_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorForStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(90), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_iconForStatus(status), size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusNoteBanner extends StatelessWidget {
  final String status;
  final String title;
  final String note;

  const StatusNoteBanner({
    super.key,
    required this.status,
    required this.title,
    required this.note,
  });

  Color _accentForStatus(String s) {
    switch (s) {
      case PostStatuses.inReview:
        return Colors.orange;
      case PostStatuses.resolved:
        return Colors.green;
      case PostStatuses.open:
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _accentForStatus(status);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(isDark ? 28 : 18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.campaign_outlined, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GuidelinesBanner extends StatelessWidget {
  final String text;

  const GuidelinesBanner({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: primary.withAlpha(isDark ? 30 : 18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: primary.withAlpha(60)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.shield_outlined,
            size: 16,
            color: primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.3,
                color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<StatusUpdateResult?> showStatusPickerDialog({
  required BuildContext context,
  required String currentStatus,
  String? currentNote,
  required AppStrings strings,
}) {
  return showDialog<StatusUpdateResult>(
    context: context,
    builder: (_) => _StatusPickerDialog(
      currentStatus: currentStatus,
      currentNote: currentNote,
      strings: strings,
    ),
  );
}

class _StatusPickerDialog extends StatefulWidget {
  final String currentStatus;
  final String? currentNote;
  final AppStrings strings;

  const _StatusPickerDialog({
    required this.currentStatus,
    this.currentNote,
    required this.strings,
  });

  @override
  State<_StatusPickerDialog> createState() => _StatusPickerDialogState();
}

class _StatusPickerDialogState extends State<_StatusPickerDialog> {
  late String _selectedStatus;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.currentStatus;
    _noteController = TextEditingController(text: widget.currentNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.selectStatusTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...PostStatuses.all.map((status) {
              return RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                value: status,
                groupValue: _selectedStatus,
                title: StatusBadge(
                  status: status,
                  label: strings.statusLabel(status),
                ),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedStatus = value);
                  }
                },
              );
            }),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                labelText: strings.statusNoteLabel,
                hintText: strings.statusNoteHint,
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () {
            final trimmed = _noteController.text.trim();
            Navigator.of(context).pop((
              status: _selectedStatus,
              note: trimmed.isEmpty ? null : trimmed,
            ));
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}

Future<bool> showDeleteConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required AppStrings strings,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.delete),
          ),
        ],
      );
    },
  );
  return confirmed == true;
}

Future<String?> showReportDialog({
  required BuildContext context,
  required AppStrings strings,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ReportDialog(strings: strings),
  );
}

class _ReportDialog extends StatefulWidget {
  final AppStrings strings;

  const _ReportDialog({required this.strings});

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  late String _selectedReason;
  late final TextEditingController _detailsController;

  @override
  void initState() {
    super.initState();
    _selectedReason = widget.strings.reportReasons.first;
    _detailsController = TextEditingController();
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final reasons = strings.reportReasons;
    return AlertDialog(
      title: Text(strings.reportDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.reportReasonLabel,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: reasons.map((reason) {
                final selected = reason == _selectedReason;
                return ChoiceChip(
                  label: Text(reason),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _selectedReason = reason);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _detailsController,
              maxLines: 4,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.reportDetailsLabel,
                hintText: strings.reportDetailsHint,
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () {
            final details = _detailsController.text.trim();
            final combined = details.isEmpty
                ? _selectedReason
                : '$_selectedReason — $details';
            Navigator.of(context).pop(combined);
          },
          child: Text(strings.submitReport),
        ),
      ],
    );
  }
}
