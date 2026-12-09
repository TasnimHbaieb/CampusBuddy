import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'ai_http_exception.dart';

/// Client HTTP minimal pour le backend IA optionnel.
///
/// Aucune clé n'est ajoutée ici : l'authentification du modèle reste côté
/// serveur. Le délai maximal couvre la connexion, l'envoi et la lecture.
Future<String> postJson({
  required Uri uri,
  required Map<String, Object?> payload,
  required Duration timeout,
  Map<String, String> headers = const <String, String>{},
}) async {
  final HttpClient client = HttpClient()..connectionTimeout = timeout;
  try {
    final HttpClientRequest request = await client
        .postUrl(uri)
        .timeout(timeout);
    request.headers.contentType = ContentType.json;
    headers.forEach(request.headers.set);
    request.write(jsonEncode(payload));

    final HttpClientResponse response = await request.close().timeout(timeout);
    final String body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiHttpException(
        'Le service IA a répondu avec le code ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    return body;
  } on TimeoutException {
    throw const AiHttpException(
      'Le service IA met trop de temps à répondre. Réessayez dans un instant.',
    );
  } on SocketException {
    throw const AiHttpException(
      'Connexion au service IA impossible. Vérifiez votre réseau.',
    );
  } on HttpException {
    throw const AiHttpException(
      'La communication avec le service IA a échoué.',
    );
  } finally {
    client.close(force: true);
  }
}
