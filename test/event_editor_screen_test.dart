import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_buddy/models/campus_event.dart';
import 'package:campus_buddy/models/event_category.dart';
import 'package:campus_buddy/screens/event_editor_screen.dart';
import 'package:campus_buddy/services/event_image_service.dart';
import 'package:campus_buddy/theme/app_theme.dart';
import 'package:campus_buddy/widgets/event_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_fonts.dart';

/// PNG transparent de 1 × 1 pixel, suffisant pour vérifier le rendu mémoire.
final Uint8List _pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
  'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestFonts);

  CampusEvent sampleEvent({Uint8List? imageBytes}) {
    return CampusEvent(
      id: 'evt-test',
      title: 'Journée portes ouvertes',
      description: 'Découverte des filières de l’ESC Sfax.',
      category: EventCategory.study,
      start: DateTime(2026, 12, 15, 9),
      location: 'ESC Sfax',
      imageAsset: EventCategory.study.asset,
      imageBytes: imageBytes,
    );
  }

  Future<void> openEditor(
    WidgetTester tester, {
    CampusEvent? event,
    Future<Uint8List?> Function()? picker,
    required void Function(CampusEvent?) onResult,
  }) async {
    // Fenêtre haute : le formulaire complet (aperçu, champs, boutons) tient
    // sans défilement, ce qui rend les interactions de test fiables.
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  final CampusEvent? result = await Navigator.of(context)
                      .push<CampusEvent>(
                        MaterialPageRoute<CampusEvent>(
                          builder: (_) => EventEditorScreen(
                            initialEvent: event,
                            imagePicker: picker,
                          ),
                        ),
                      );
                  onResult(result);
                },
                child: const Text('ouvrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
  }

  Future<void> fillRequiredFields(WidgetTester tester) async {
    final Finder fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Journée portes ouvertes');
    await tester.enterText(
      fields.at(1),
      'Découverte des filières de l’ESC Sfax.',
    );
    await tester.enterText(fields.at(2), 'ESC Sfax');
  }

  Future<void> tapAction(WidgetTester tester, String label) async {
    final Finder target = find.text(label);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    final Finder target = find.byKey(
      const ValueKey<String>('event-save-bottom'),
    );
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('un nouvel événement reçoit l’image par défaut de sa catégorie', (
    WidgetTester tester,
  ) async {
    CampusEvent? result;
    await openEditor(tester, onResult: (CampusEvent? value) => result = value);

    expect(find.text('Image par défaut · Études'), findsOneWidget);
    await fillRequiredFields(tester);
    await save(tester);

    expect(result, isNotNull);
    expect(result!.imageBytes, isNull);
    expect(result!.imageAsset, EventCategory.study.asset);
  });

  testWidgets('changer de catégorie change l’image par défaut', (
    WidgetTester tester,
  ) async {
    CampusEvent? result;
    await openEditor(tester, onResult: (CampusEvent? value) => result = value);

    await tester.tap(find.byType(DropdownButtonFormField<EventCategory>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sport').last);
    await tester.pumpAndSettle();

    expect(find.text('Image par défaut · Sport'), findsOneWidget);
    await fillRequiredFields(tester);
    await save(tester);

    expect(result!.imageAsset, EventCategory.sport.asset);
    expect(result!.imageBytes, isNull);
  });

  testWidgets('une image importée remplace l’image par défaut', (
    WidgetTester tester,
  ) async {
    CampusEvent? result;
    await openEditor(
      tester,
      picker: () async => _pngBytes,
      onResult: (CampusEvent? value) => result = value,
    );

    await tapAction(tester, 'Importer une image');

    expect(find.text('Image importée'), findsOneWidget);
    final Image preview = tester.widget<Image>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('event-image-preview')),
        matching: find.byType(Image),
      ),
    );
    expect(preview.image, isA<MemoryImage>());

    await fillRequiredFields(tester);
    await save(tester);

    expect(result!.imageBytes, _pngBytes);
    expect(result!.imageAsset, EventCategory.study.asset);
  });

  testWidgets('« Image par défaut » retire l’image importée', (
    WidgetTester tester,
  ) async {
    CampusEvent? result;
    await openEditor(
      tester,
      event: sampleEvent(imageBytes: _pngBytes),
      onResult: (CampusEvent? value) => result = value,
    );

    expect(find.text('Image importée'), findsOneWidget);
    await tapAction(tester, 'Image par défaut');
    expect(find.text('Image par défaut · Études'), findsOneWidget);

    await save(tester);

    expect(result!.imageBytes, isNull);
    expect(result!.imageAsset, EventCategory.study.asset);
  });

  testWidgets('un fichier non image est refusé avec un message clair', (
    WidgetTester tester,
  ) async {
    CampusEvent? result;
    await openEditor(
      tester,
      picker: () async => Uint8List.fromList(<int>[1, 2, 3, 4]),
      onResult: (CampusEvent? value) => result = value,
    );

    await tapAction(tester, 'Importer une image');

    expect(find.textContaining('Format non pris en charge'), findsOneWidget);
    expect(find.text('Image par défaut · Études'), findsOneWidget);

    await fillRequiredFields(tester);
    await save(tester);

    expect(result!.imageBytes, isNull);
  });

  testWidgets('EventImage affiche l’image importée quand elle existe', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 100,
          height: 100,
          child: EventImage(event: sampleEvent(imageBytes: _pngBytes)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Image image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
  });

  group('validateEventImageBytes', () {
    test('accepte les formats PNG, JPEG et WebP', () {
      expect(validateEventImageBytes(_pngBytes), isNull);
      expect(
        validateEventImageBytes(Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF])),
        isNull,
      );
      expect(
        validateEventImageBytes(
          Uint8List.fromList(<int>[
            0x52,
            0x49,
            0x46,
            0x46,
            0,
            0,
            0,
            0,
            0x57,
            0x45,
            0x42,
            0x50,
          ]),
        ),
        isNull,
      );
    });

    test('refuse un fichier vide ou trop volumineux', () {
      expect(validateEventImageBytes(Uint8List(0)), contains('vide'));
      final Uint8List tooLarge = Uint8List(maxEventImageBytes + 1);
      tooLarge.setRange(0, 8, _pngBytes);
      expect(validateEventImageBytes(tooLarge), contains('trop lourde'));
    });

    test('refuse un contenu qui n’est pas une image', () {
      expect(
        validateEventImageBytes(Uint8List.fromList(<int>[1, 2, 3, 4])),
        contains('Format non pris en charge'),
      );
    });
  });
}
