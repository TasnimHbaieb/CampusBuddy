import 'package:campus_buddy/data/database/campus_database.dart';
import 'package:campus_buddy/data/repositories/campus_repository.dart';
import 'package:campus_buddy/main.dart';
import 'package:campus_buddy/screens/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('le démarrage avec la base locale affiche la connexion', (
    WidgetTester tester,
  ) async {
    final CampusRepository repository = (await tester.runAsync(
      () async => CampusRepository(
        await CampusDatabase.open(path: inMemoryDatabasePath),
      ),
    ))!;
    addTearDown(repository.close);

    await tester.pumpWidget(CampusBuddyApp(repository: repository));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      if (find.byType(LoginScreen).evaluate().isNotEmpty) break;
    }

    expect(tester.takeException(), isNull);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
