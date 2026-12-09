/// Erreur réseau ou HTTP levée par le client du backend IA.
class AiHttpException implements Exception {
  const AiHttpException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
