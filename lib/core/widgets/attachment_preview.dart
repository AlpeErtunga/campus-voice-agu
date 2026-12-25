import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/feed/domain/models/forum_message.dart';

/// Renders either an inline photo preview (with tap-to-zoom lightbox) or a
/// clickable document card (PDF, DOCX, PPTX, etc.) for a [ForumAttachment].
class AttachmentPreview extends StatelessWidget {
  final ForumAttachment attachment;
  final double maxImageHeight;
  final String openDocumentLabel;

  const AttachmentPreview({
    super.key,
    required this.attachment,
    this.maxImageHeight = 240,
    required this.openDocumentLabel,
  });

  Uint8List? _tryDecodeDataUri(String url) {
    if (!url.startsWith('data:')) return null;
    final comma = url.indexOf(',');
    if (comma == -1) return null;
    try {
      return base64Decode(url.substring(comma + 1));
    } catch (_) {
      return null;
    }
  }

  Widget _buildImageWidget({BoxFit fit = BoxFit.cover}) {
    final memoryBytes = _tryDecodeDataUri(attachment.url);
    if (memoryBytes != null) {
      return Image.memory(
        memoryBytes,
        fit: fit,
        width: double.infinity,
        errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
      );
    }
    return Image.network(
      attachment.url,
      fit: fit,
      width: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          height: 160,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(strokeWidth: 2),
        );
      },
      errorBuilder: (_, __, ___) => _brokenImagePlaceholder(),
    );
  }

  Widget _brokenImagePlaceholder() {
    return Container(
      height: 120,
      alignment: Alignment.center,
      color: Colors.grey.withAlpha(30),
      child: const Icon(Icons.broken_image_outlined, size: 32, color: Colors.grey),
    );
  }

  void _openFullScreenImage(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black87,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: _buildImageWidget(fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openDocument() async {
    final uri = Uri.tryParse(attachment.url);
    if (uri == null || attachment.url.startsWith('data:')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  IconData _iconForDocument(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return Icons.description_rounded;
    }
    if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) {
      return Icons.slideshow_rounded;
    }
    if (lower.endsWith('.xls') || lower.endsWith('.xlsx')) {
      return Icons.table_chart_rounded;
    }
    return Icons.insert_drive_file_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (attachment.isImage) {
      return GestureDetector(
        onTap: () => _openFullScreenImage(context),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxImageHeight),
            child: _buildImageWidget(fit: BoxFit.cover),
          ),
        ),
      );
    }

    return Material(
      color: isDark ? const Color(0xFF21262D) : const Color(0xFFEEF2F6),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _openDocument,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _iconForDocument(attachment.name),
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attachment.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      openDocumentLabel,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
