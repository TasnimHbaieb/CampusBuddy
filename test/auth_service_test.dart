import 'package:campus_buddy/data/mock_data.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final AuthService service = AuthService();
  final UserAccount student = MockData.accounts.firstWhere(
    (UserAccount account) => account.role == UserRole.student,
  );

  test('connecte les trois comptes de démonstration fictifs', () async {
    for (final UserAccount account in MockData.accounts) {
      final AuthResult result = await service.signIn(
        '  ${account.email.toUpperCase()}  ',
        '  ${MockData.demoPassword}  ',
      );

      expect(result.isSuccess, isTrue, reason: account.email);
      expect(result.error, isNull);
      expect(result.account?.id, account.id);
      expect(result.account?.role, account.role);
    }
  });

  test('refuse un mot de passe incorrect', () async {
    final AuthResult result = await service.signIn(student.email, 'incorrect');

    expect(result.isSuccess, isFalse);
    expect(result.error, 'Mot de passe incorrect.');
  });

  test('refuse une adresse inconnue', () async {
    final AuthResult result = await service.signIn(
      'inconnu@campus.fr',
      'campus2026',
    );

    expect(result.isSuccess, isFalse);
    expect(result.error, contains('Aucun compte'));
  });

  test('valide le format de l’adresse et du mot de passe', () async {
    expect(
      (await service.signIn('', 'campus2026')).error,
      contains('adresse e-mail'),
    );
    expect(
      (await service.signIn('adresse-invalide', 'campus2026')).error,
      'Adresse e-mail invalide.',
    );
    expect(
      (await service.signIn(student.email, '')).error,
      contains('mot de passe'),
    );
    expect(
      (await service.signIn(student.email, '123')).error,
      contains('trop court'),
    );
  });

  test('refuse un compte désactivé par l’administration', () async {
    final UserAccount disabled = MockData.accounts
        .firstWhere((UserAccount account) => account.role == UserRole.student)
        .copyWith(isActive: false);
    final AuthResult result = await AuthService(
      accounts: <UserAccount>[disabled],
    ).signIn(disabled.email, disabled.password);

    expect(result.isSuccess, isFalse);
    expect(result.error, contains('désactivé'));
  });

  test('ne modifie jamais la liste de comptes fournie', () async {
    final List<UserAccount> accounts = List<UserAccount>.of(MockData.accounts);
    final AuthService local = AuthService(accounts: accounts);

    await local.signIn(MockData.accounts.first.email, MockData.demoPassword);

    expect(accounts, MockData.accounts);
    expect(local.accounts, MockData.accounts);
  });
}
