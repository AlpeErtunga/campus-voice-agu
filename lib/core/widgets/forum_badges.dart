import 'package:flutter/material.dart';
import '../../features/feed/domain/models/forum_message.dart';
import '../l10n/app_localizations.dart';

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

class GuidelinesBanner extends StatelessWidget {
  final String text;

  const GuidelinesBanner({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.deepOrange.withAlpha(isDark ? 30 : 18),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.deepOrange.withAlpha(60)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.shield_outlined,
            size: 16,
            color: Colors.deepOrange,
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

Future<String?> showStatusPickerDialog({
  required BuildContext context,
  required String currentStatus,
  required AppStrings strings,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(strings.selectStatusTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: PostStatuses.all.map((status) {
            return RadioListTile<String>(
              value: status,
              groupValue: currentStatus,
              title: StatusBadge(
                status: status,
                label: strings.statusLabel(status),
              ),
              onChanged: (value) => Navigator.of(dialogContext).pop(value),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(strings.cancel),
          ),
        ],
      );
    },
  );
}
