import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Accès aux services plateforme : navigateur, cartes et partage natif.
abstract final class PlatformServices {
  static Future<bool> openUrl(String url) async {
    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      return false;
    }
  }

  static Future<bool> openMap(String query) {
    final Uri uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      <String, String>{'api': '1', 'query': query},
    );
    return openUrl(uri.toString());
  }

  static Future<bool> share(String text, {String? subject}) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text, subject: subject));
      return true;
    } on Object {
      return false;
    }
  }

  /// Affiche un retour immédiat et cohérent pour toutes les actions plateforme.
  static void showResultSnackBar(
    BuildContext context,
    String success,
    String failure,
    bool ok,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? success : failure),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
