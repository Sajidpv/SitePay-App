import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Sharing text: WhatsApp (wa.me link) and the system share sheet.
abstract class ShareService {
  /// Open WhatsApp with [text] pre-filled (`https://wa.me/?text=...`). Text
  /// longer than [maxLen] is cut to `maxLen - 20` chars + `\n…` (web: 3500 for
  /// estimates / history, 1500 for reports).
  Future<bool> whatsApp(String text, {int maxLen = 3500});

  /// System share sheet with plain text.
  Future<bool> shareText(String text, {String? subject});
}

/// The URL the WhatsApp button opens.
Uri whatsAppUri(String text, {int maxLen = 3500}) {
  final wa = text.length > maxLen ? '${text.substring(0, maxLen - 20)}\n…' : text;
  return Uri.parse('https://wa.me/?text=${Uri.encodeComponent(wa)}');
}

class PlatformShareService implements ShareService {
  const PlatformShareService();

  @override
  Future<bool> whatsApp(String text, {int maxLen = 3500}) async {
    try {
      return await launchUrl(whatsAppUri(text, maxLen: maxLen), mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> shareText(String text, {String? subject}) async {
    try {
      final r = await SharePlus.instance.share(ShareParams(text: text, subject: subject));
      return r.status != ShareResultStatus.unavailable;
    } catch (_) {
      return false;
    }
  }
}
