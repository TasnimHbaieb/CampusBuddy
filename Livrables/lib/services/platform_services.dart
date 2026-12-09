import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Accès aux services plateforme : navigateur, cartes et partage natif.
abstract final class PlatformServices {
  /// Normalise un lien web saisi ou stocké localement.
  ///
  /// Une adresse sans schéma (« escs.rnu.tn/fr ») reçoit automatiquement
  /// `https://`. Seuls les liens HTTP(S) disposant d'un hôte sont acceptés :
  /// les schémas exotiques ou les chaînes vides renvoient `null`.
  static Uri? normalizeWebUri(String? raw) {
    final String value = (raw ?? '').trim();
    if (value.isEmpty) return null;

    final Uri? parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme && _isWebUri(parsed)) {
      return parsed;
    }

    // Un schéma non web (javascript:, file:, intent:) n'est jamais ouvert.
    if (parsed != null && parsed.hasScheme) return null;

    final Uri? withHttps = Uri.tryParse('https://$value');
    if (withHttps == null || !_isWebUri(withHttps)) return null;
    return withHttps;
  }

  static bool _isWebUri(Uri uri) =>
      (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;

  /// Ouvre un lien dans le navigateur du système.
  ///
  /// Le mode externe est privilégié. Si aucun navigateur ne peut le prendre en
  /// charge (ou si le lancement échoue), on réessaie dans une vue intégrée puis
  /// avec le comportement par défaut de la plateforme. Cela évite qu'un appui
  /// reste sans effet sur certains appareils.
  static Future<bool> openUrl(String url) async {
    final Uri? uri = normalizeWebUri(url);
    if (uri == null) return false;

    const List<LaunchMode> modes = <LaunchMode>[
      LaunchMode.externalApplication,
      LaunchMode.inAppBrowserView,
      LaunchMode.platformDefault,
    ];
    for (final LaunchMode mode in modes) {
      try {
        if (await launchUrl(uri, mode: mode)) return true;
      } on Object {
        // On tente le mode suivant avant de déclarer l'échec.
      }
    }
    return false;
  }

  static Future<bool> openMap(String query) {
    final String cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return Future<bool>.value(false);
    final Uri uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      <String, String>{'api': '1', 'query': cleanQuery},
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
