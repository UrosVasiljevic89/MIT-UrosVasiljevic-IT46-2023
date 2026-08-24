import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/models/models.dart';
import '../../core/providers/settings_providers.dart';

String buildEmbedCode(String bookingUrl, String slug) {
  final elementId = 'ulterius-booking-$slug';
  return '''
<iframe id="$elementId" src="$bookingUrl?embed=1"
  style="width:100%;border:0;min-height:700px;" title="Book an appointment"></iframe>
<script>
(function () {
  window.addEventListener('message', function (e) {
    if (e && e.data && e.data.type === 'ulterius-embed-resize') {
      var el = document.getElementById('$elementId');
      if (el) el.style.height = e.data.height + 'px';
    }
  });
})();
</script>''';
}

void showEmbedCodeDialog(
  BuildContext context, {
  required String bookingUrl,
  required String slug,
}) {
  final code = buildEmbedCode(bookingUrl, slug);

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.card,
      title: const Text('Embed Code',
          style: TextStyle(color: AppColors.foreground)),
      content: SizedBox(
        width: 480,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste this snippet into any widget/HTML block on your '
              'website (Wix, WordPress, Squarespace, etc.) to let visitors '
              'book an appointment or check an existing one by email or '
              'phone — no login required.',
              style: TextStyle(color: AppColors.mutedForeground, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                code,
                style: const TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                  fontFamily: 'monospace',
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            ScaffoldMessenger.of(dialogContext).showSnackBar(
              const SnackBar(
                content: Text('Embed code copied to clipboard'),
                backgroundColor: AppColors.success,
              ),
            );
          },
          icon: const Icon(Icons.copy_outlined, size: 15),
          label: const Text('Copy Embed Code'),
        ),
      ],
    ),
  );
}

class ShareEmbedButton extends ConsumerWidget {
  const ShareEmbedButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final canShare =
        user?.role == UserRole.ADMIN || user?.role == UserRole.RECEPTION;
    if (!canShare) return const SizedBox.shrink();

    final brandingAsync = ref.watch(brandingProvider);
    final bookingUrl = brandingAsync.valueOrNull?.bookingUrl;
    final slug = brandingAsync.valueOrNull?.slug;
    if (bookingUrl == null || bookingUrl.isEmpty || slug == null) {
      return const SizedBox.shrink();
    }

    return IconButton(
      icon: const Icon(Icons.ios_share_outlined,
          color: AppColors.mutedForeground, size: 20),
      tooltip: 'Share booking widget',
      onPressed: () =>
          showEmbedCodeDialog(context, bookingUrl: bookingUrl, slug: slug),
    );
  }
}
