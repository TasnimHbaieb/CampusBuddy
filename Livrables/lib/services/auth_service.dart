import 'package:campus_buddy/data/database/password_hasher.dart';
import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/utils/validators.dart';

/// Résultat d'une tentative de connexion locale.
class AuthResult {
  const AuthResult({this.account, this.error});

  final UserAccount? account;
  final String? error;

  bool get isSuccess => account != null;
}

/// Authentification locale.
///
/// En production, [repository] interroge SQLite et compare le mot de passe à
/// l'empreinte PBKDF2. Le mode mémoire ne sert qu'aux tests et aux captures :
/// il ne persiste jamais rien.
class AuthService {
  AuthService({List<UserAccount>? accounts, this.repository})
    : _accounts = List<UserAccount>.of(accounts ?? MockData.accounts);

  final List<UserAccount> _accounts;
  final CampusRepository? repository;

  List<UserAccount> get accounts => List<UserAccount>.unmodifiable(_accounts);

  Future<AuthResult> signIn(String email, String password) async {
    final String normalizedEmail = email.trim().toLowerCase();
    final String normalizedPassword = password.trim();

    if (normalizedEmail.isEmpty) {
      return const AuthResult(error: 'Saisissez votre adresse e-mail.');
    }
    if (!Validators.isEmail(normalizedEmail)) {
      return const AuthResult(error: 'Adresse e-mail invalide.');
    }
    if (normalizedPassword.isEmpty) {
      return const AuthResult(error: 'Saisissez votre mot de passe.');
    }
    if (normalizedPassword.length < 6) {
      return const AuthResult(
        error: 'Mot de passe trop court (6 caractères minimum).',
      );
    }

    UserAccount? account;
    if (repository != null) {
      account = await repository!.userByEmail(normalizedEmail);
    } else {
      for (final UserAccount candidate in _accounts) {
        if (candidate.email.toLowerCase() == normalizedEmail) {
          account = candidate;
          break;
        }
      }
    }

    if (account == null) {
      return const AuthResult(
        error: 'Aucun compte ne correspond à cette adresse.',
      );
    }
    if (!account.isActive) {
      return const AuthResult(
        error: 'Ce compte a été désactivé. Contactez l’administration.',
      );
    }
    final bool validPassword = account.passwordHash != null
        ? PasswordHasher.verify(normalizedPassword, account.passwordHash)
        : account.password == normalizedPassword;
    if (!validPassword) {
      return const AuthResult(error: 'Mot de passe incorrect.');
    }
    return AuthResult(account: account);
  }
}
