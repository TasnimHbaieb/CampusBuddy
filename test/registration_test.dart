import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/models/operation_result.dart';
import 'package:campus_buddy/models/user_account.dart';
import 'package:campus_buddy/services/auth_service.dart';
import 'package:campus_buddy/state/campus_data_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CampusRepository repository;
  late CampusDataController data;

  setUp(() async {
    repository = CampusRepository(
      await CampusDatabase.open(path: inMemoryDatabasePath),
    );
    data = CampusDataController(repository: repository);
    await data.initialize();
  });

  tearDown(() async {
    data.dispose();
    await repository.close();
  });

  test(
    'un étudiant peut s’inscrire et se connecter sans administrateur',
    () async {
      expect(data.requiresAdminSetup, isTrue);
      expect(data.hasAdmin, isFalse);

      final OperationResult result = await data.registerAccount(
        name: '  Nouvelle Étudiante  ',
        email: 'Nouvelle@Etudiant.Univ.FR',
        password: '  Etudiante2026!  ',
        confirmation: 'Etudiante2026!',
        role: UserRole.student,
        classId: 'class-l3',
        groupId: 'group-a',
      );

      expect(result.isSuccess, isTrue, reason: result.error);
      final UserAccount? user = data.currentUser;
      expect(user, isNotNull);
      expect(user!.email, 'nouvelle@etudiant.univ.fr');
      expect(user.name, 'Nouvelle Étudiante');
      expect(user.role, UserRole.student);
      expect(user.classId, 'class-l3');
      expect(user.className, 'Licence 3');
      expect(user.groupId, 'group-a');
      expect(user.groupName, 'Groupe A');
      expect(user.passwordHash, isNotNull);
      expect(user.passwordHash, isNot(contains('Etudiante2026!')));
      // L'administrateur reste optionnel : l'application n'est pas bloquée.
      expect(data.requiresAdminSetup, isTrue);

      final AuthResult auth = await AuthService(repository: repository)
          .signIn('nouvelle@etudiant.univ.fr', 'Etudiante2026!');
      expect(auth.isSuccess, isTrue);
      expect(auth.account?.id, user.id);
    },
  );

  test(
    'le premier administrateur peut être créé depuis l’inscription',
    () async {
      final OperationResult result = await data.registerAccount(
        name: 'Admin Campus',
        email: 'admin.campus@campus.fr',
        password: 'Admin2026!',
        confirmation: 'Admin2026!',
        role: UserRole.admin,
      );

      expect(result.isSuccess, isTrue, reason: result.error);
      expect(data.hasAdmin, isTrue);
      expect(data.requiresAdminSetup, isFalse);
      expect(data.currentUser?.role, UserRole.admin);
      expect(data.currentUser?.email, 'admin.campus@campus.fr');
      expect(data.currentUser?.passwordHash, isNotNull);

      final OperationResult second = await data.registerAccount(
        name: 'Second Admin',
        email: 'second.admin@campus.fr',
        password: 'Admin2026!',
        confirmation: 'Admin2026!',
        role: UserRole.admin,
      );
      expect(second.isSuccess, isFalse);
      expect(second.error, contains('existe déjà'));
    },
  );

  test('un enseignant peut s’inscrire avec ses classes', () async {
    final OperationResult result = await data.registerAccount(
      name: 'Nouveau Professeur',
      email: 'professeur@campus.fr',
      password: 'Teacher2026!',
      confirmation: 'Teacher2026!',
      role: UserRole.teacher,
      classIds: <String>{'class-l3', 'class-m1'},
    );

    expect(result.isSuccess, isTrue, reason: result.error);
    expect(data.currentUser?.role, UserRole.teacher);
    expect(data.currentUser?.classIds.toSet(), <String>{
      'class-l3',
      'class-m1',
    });
    expect(data.currentUser?.classNames.toSet(), <String>{
      'Licence 3',
      'Master 1',
    });
  });

  test(
    'les inscriptions invalides sont refusées avec un message clair',
    () async {
      Future<OperationResult> register({
        String name = 'Test Student',
        String email = 'test.student@etudiant.univ.fr',
        String password = 'Student2026!',
        String confirmation = 'Student2026!',
        UserRole role = UserRole.student,
        String? classId = 'class-l3',
        String? groupId,
        Set<String> classIds = const <String>{},
      }) {
        return data.registerAccount(
          name: name,
          email: email,
          password: password,
          confirmation: confirmation,
          role: role,
          classId: classId,
          groupId: groupId,
          classIds: classIds,
        );
      }

      expect(
        (await register(email: 'sirine.jmal@escs.rnu.tn')).error,
        contains('déjà utilisée'),
      );
      expect(
        (await register(confirmation: 'Autre2026!')).error,
        contains('ne correspondent pas'),
      );
      expect(
        (await register(classId: null)).error,
        contains('Choisissez votre classe'),
      );
      expect(
        (await register(groupId: 'group-m1')).error,
        contains('groupe de votre classe'),
      );
      expect(
        (await register(password: 'court', confirmation: 'court')).error,
        contains('8 caractères'),
      );
      expect(
        (await register(
          classIds: <String>{'class-inconnue'},
          role: UserRole.teacher,
        )).error,
        contains('Classe inconnue'),
      );
    },
  );
}
