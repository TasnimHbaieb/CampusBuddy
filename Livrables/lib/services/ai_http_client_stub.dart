import 'ai_http_exception.dart';

/// Version utilisée sur le Web : le backend optionnel n'est pas disponible.
Future<String> postJson({
  required Uri uri,
  required Map<String, Object?> payload,
  required Duration timeout,
  Map<String, String> headers = const <String, String>{},
}) {
  throw const AiHttpException(
    'Le backend IA n’est pas disponible sur cette plateforme.',
  );
}
