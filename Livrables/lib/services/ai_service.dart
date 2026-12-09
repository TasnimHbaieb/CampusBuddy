import 'package:campus_buddy/models/ai_message.dart';
import 'package:campus_buddy/services/ai_context_service.dart';
import 'package:campus_buddy/services/backend_ai_service.dart';
import 'package:campus_buddy/services/local_ai_service.dart';

/// Contrat commun aux moteurs de réponse de CampusBuddy AI.
abstract interface class AiService {
  /// `true` lorsqu'un backend distant est configuré.
  bool get isRemote;

  /// Analyse la question et prépare une réponse fondée sur [context].
  Future<AiResponse> respond({
    required String prompt,
    required AiContext context,
    required List<AiMessage> history,
  });
}

/// Erreur lisible destinée à l'interface de conversation.
class AiServiceException implements Exception {
  const AiServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Sélectionne le moteur disponible.
///
/// Par défaut, l'application utilise le moteur local déterministe : aucune clé
/// n'est nécessaire et aucune donnée ne quitte l'appareil. Un backend peut
/// être activé à la compilation :
///
///   flutter run --dart-define=CAMPUS_AI_ENDPOINT=https://exemple.fr/api/chat
///
/// L'endpoint doit être un service HTTPS qui détient la clé du modèle côté
/// serveur. Aucune clé secrète n'est stockée dans l'application Flutter.
abstract final class AiServiceFactory {
  static const String endpoint = String.fromEnvironment('CAMPUS_AI_ENDPOINT');

  static AiService create() {
    final String value = endpoint.trim();
    if (value.isEmpty) return LocalAiService();
    final Uri? uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme) return LocalAiService();
    return BackendAiService(endpoint: uri);
  }
}
