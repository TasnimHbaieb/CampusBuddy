/// Validations partagées par les formulaires et le contrôleur.
abstract final class Validators {
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  static String? email(String? value) {
    final String email = value?.trim() ?? '';
    if (email.isEmpty) return 'Saisissez une adresse e-mail.';
    return isEmail(email) ? null : 'Adresse e-mail invalide.';
  }

  static String? name(String? value) =>
      (value?.trim().length ?? 0) < 2 ? 'Saisissez un nom.' : null;

  static String? confirmation(String? value, String password) =>
      (value?.trim() ?? '') != password.trim()
      ? 'Les deux mots de passe ne correspondent pas.'
      : null;
}
