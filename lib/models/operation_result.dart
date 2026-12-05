/// Résultat d'une opération de persistance ou d'autorisation.
///
/// Les écrans affichent [error] lorsqu'elle est renseignée ; les services
/// n'écrasent jamais une erreur par un message générique.
class OperationResult {
  const OperationResult.success() : error = null;
  const OperationResult.failure(this.error);

  final String? error;

  bool get isSuccess => error == null;
}
