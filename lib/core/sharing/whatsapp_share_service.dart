import 'dart:io';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils/phone_number_normalizer.dart';

class WhatsAppShareService {
  WhatsAppShareService({MethodChannel? channel})
    : channel = channel ?? const MethodChannel('daftari/whatsapp_share');

  final MethodChannel channel;

  String normalize(String input) => normalizePhoneNumber(input) ?? '';

  Future<bool> shareToChat({
    required String phoneDigits,
    required String text,
    required String filePath,
    String? preferredPackage,
  }) async {
    if (!Platform.isAndroid) {
      await _systemShare(text: text, filePath: filePath);
      return false;
    }
    try {
      final result = await channel.invokeMethod<String>('shareToChat', {
        'phoneDigits': phoneDigits,
        'text': text,
        'filePath': filePath,
        'mimeType': 'application/pdf',
        if (preferredPackage != null) 'preferredPackage': preferredPackage,
      });
      if (result == 'ok') return true;
    } on PlatformException {
      // Fall through to the system share sheet.
    } catch (_) {
      // Fall through to the system share sheet.
    }
    await _systemShare(text: text, filePath: filePath);
    return false;
  }

  Future<void> _systemShare({
    required String text,
    required String filePath,
  }) async {
    await SharePlus.instance.share(
      ShareParams(text: text, files: [XFile(filePath)]),
    );
  }

  Future<bool> openReminder(String phoneDigits, String text) async {
    final uri = Uri.parse(
      'https://wa.me/$phoneDigits?text=${Uri.encodeComponent(text)}',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
