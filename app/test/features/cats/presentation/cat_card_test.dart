import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/common_widgets/cat_photo.dart';
import 'package:straycats/src/features/cats/data/fake_cat_repository.dart';
import 'package:straycats/src/features/cats/domain/cat.dart';
import 'package:straycats/src/features/cats/domain/cat_traits.dart';
import 'package:straycats/src/features/cats/domain/encounter.dart';
import 'package:straycats/src/features/cats/domain/encounter_details.dart';
import 'package:straycats/src/features/cats/domain/life_event.dart';
import 'package:straycats/src/features/cats/domain/partial_date.dart';
import 'package:straycats/src/features/cats/presentation/cat_card.dart';
import 'package:straycats/src/features/places/domain/coarse_area.dart';
import 'package:straycats/src/features/places/domain/place.dart';
import 'package:straycats/src/features/places/presentation/place_map.dart';
import 'package:straycats/src/localization/app_localizations.dart';
import 'package:straycats/src/theme/app_theme.dart';

import '../../../helpers.dart';

Encounter _met(String id, DateTime time, {String note = ''}) => Encounter(
  id: id,
  photoId: id,
  time: time,
  details: EncounterDetails(
    conditions: const [Condition.earTipped],
    note: note,
  ),
  place: Place(
    area: CoarseArea.fromGeohash('9g3qrj'),
    neighbourhood: 'Roma Norte',
  ),
);

Cat _ciccio({String name = 'Ciccio'}) => Cat(
  id: '1',
  name: name,
  encounters: [
    _met('old', DateTime(2026, 1, 1), note: 'By the wall'),
    _met('new', DateTime(2026, 2, 1), note: 'On the roof'),
  ],
);

Future<FakeCatRepository> _open(WidgetTester tester, {Cat? cat}) async {
  final shown = cat ?? _ciccio();
  final repo = FakeCatRepository([shown]);
  await pumpApp(tester, cats: repo);
  await tester.pump();
  await tester.tap(find.text(shown.name.isEmpty ? 'No name yet' : shown.name));
  await tester.pumpAndSettle();
  return repo;
}

/// The card on its own, on a 360 by 640 screen with 1.3 times text.
Future<void> _pumpSmall(
  WidgetTester tester,
  Cat cat, {
  Locale locale = const Locale('en'),
  String? ownerUid,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(cats: FakeCatRepository([cat])),
      child: MaterialApp(
        theme: lightTheme(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CatCard(cat: cat, ownerUid: ownerUid),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The file name of the large photo at the top.
String _topPhoto(WidgetTester tester) => tester
    .widget<CatPhoto>(
      find.descendant(of: find.byType(Hero), matching: find.byType(CatPhoto)),
    )
    .file!
    .uri
    .pathSegments
    .last;

Future<void> _tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('the name', () {
    testWidgets('is a title, edited in the sheet; Done saves it trimmed', (
      tester,
    ) async {
      final repo = await _open(tester);
      expect(find.text('Ciccio'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(editCatButton);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  Ninja ');
      await _tapShown(tester, find.text('Done'));

      expect(repo.renamed, [('1', 'Ninja')]);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CatCard), findsOneWidget);
      expect(find.text('Ninja'), findsOneWidget);
    });

    testWidgets('submitting the field closes the sheet, not the page', (
      tester,
    ) async {
      final repo = await _open(tester);
      await tester.tap(editCatButton);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ninja');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CatCard), findsOneWidget);
      expect(repo.renamed, [('1', 'Ninja')]);
    });

    testWidgets('is saved when the sheet is swiped down', (tester) async {
      final repo = await _open(tester);
      await tester.tap(editCatButton);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ninja');
      await tester.flingFrom(
        tester.getTopLeft(find.byType(BottomSheet)) + const Offset(200, 12),
        const Offset(0, 500),
        2000,
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsNothing);
      expect(repo.renamed, [('1', 'Ninja')]);
      expect(find.text('Ninja'), findsOneWidget);
    });

    testWidgets('is saved when going back from the sheet', (tester) async {
      final repo = await _open(tester);
      await tester.tap(editCatButton);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Ninja');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(CatCard), findsOneWidget);
      expect(repo.renamed, [('1', 'Ninja')]);
    });

    testWidgets('is not written when unchanged', (tester) async {
      final repo = await _open(tester);
      await tester.tap(editCatButton);
      await tester.pumpAndSettle();
      await _tapShown(tester, find.text('Done'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(repo.wroteAnything, isFalse);
    });

    testWidgets('a cat with none asks for one', (tester) async {
      await _open(tester, cat: _ciccio(name: ''));
      expect(find.text('Give this cat a name'), findsOneWidget);
    });
  });

  group('the story', () {
    testWidgets('a tap shows that photo and opens nothing', (tester) async {
      await _open(tester);
      expect(_topPhoto(tester), contains('new'));
      expect(editEncounterButton(), findsOneWidget);

      await _tapShown(tester, find.text('By the wall'));
      expect(_topPhoto(tester), contains('old'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(editEncounterButton(), findsOneWidget);
      expect(
        find.ancestor(
          of: editEncounterButton(),
          matching: find.widgetWithText(Card, 'By the wall'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Edit on the shown card opens its sheet', (tester) async {
      await _open(tester);
      final button = find.widgetWithText(TextButton, 'Edit').last;
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await editShownEncounter(tester);
      expect(find.text('Edit encounter'), findsOneWidget);
    });
  });

  testWidgets('Map shows and hides the area', (tester) async {
    await _open(tester);
    expect(find.byType(PlaceMap), findsNothing);
    await _tapShown(tester, find.text('Map'));
    expect(find.byType(PlaceMap), findsOneWidget);
    await _tapShown(tester, find.text('Hide map'));
    expect(find.byType(PlaceMap), findsNothing);
  });

  testWidgets('read only: no editing, adding or sharing', (tester) async {
    await _pumpSmall(tester, _ciccio(name: ''), ownerUid: 'u1');
    expect(find.text('A cat with no name yet'), findsOneWidget);
    expect(editCatButton, findsNothing);
    expect(find.byTooltip('Add to story'), findsNothing);
    expect(find.byTooltip('Share this cat'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.textContaining('Ear-tipped'), findsNothing);
    expect(find.text('Map'), findsOneWidget);
  });

  testWidgets('two fingers on the photo move the photo, not the page', (
    tester,
  ) async {
    // A portrait picture for the shown encounter: the photo takes the shape
    // of its image, and without one there is nothing to pinch.
    final picture = (await tester.runAsync(
      () => createTestImage(width: 300, height: 400),
    ))!;
    // Earlier tests may have left the missing file in the cache.
    imageCache
      ..clear()
      ..clearLiveImages();
    imageCache.putIfAbsent(
      FileImage(File('/cats/new.jpg')),
      () => OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: picture)),
      ),
    );
    addTearDown(imageCache.clear);
    await _pumpSmall(tester, _ciccio());
    expect(tester.getSize(find.byType(InteractiveViewer)).width, lessThan(328));
    final centre = tester.getCenter(find.byType(InteractiveViewer));
    final page = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final a = await tester.startGesture(centre - const Offset(0, 20));
    final b = await tester.startGesture(centre + const Offset(0, 20));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await a.moveBy(const Offset(0, -15));
      await b.moveBy(const Offset(0, 15));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();

    final zoom = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    expect(zoom.value.getMaxScaleOnAxis(), greaterThan(1.1));
    expect(page.position.pixels, 0);

    // Zoomed in, one finger moves about the photo too.
    final one = await tester.startGesture(centre);
    await tester.pump(); // a finger rests for a frame before it moves
    for (var i = 0; i < 4; i++) {
      await one.moveBy(const Offset(0, -20));
      await tester.pump();
    }
    await one.up();
    await tester.pumpAndSettle();
    expect(page.position.pixels, 0);

    // Off the photo, the page scrolls.
    await tester.drag(find.text('Story'), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(page.position.pixels, greaterThan(0));
  });

  for (final locale in const [Locale('en'), Locale('es')]) {
    final es = locale.languageCode == 'es';
    testWidgets('fits a small phone with large text ($locale)', (tester) async {
      final cat =
          _ciccio(name: 'Princess Buttercup of the Market Stalls the Third')
              .withLooks(
                sex: CatSex.female,
                hair: CatHair.short,
                colour: CatColour.calicoTortie,
              )
              .copyWith(
                events: [
                  LifeEvent(
                    id: 'm',
                    type: LifeEventType.missing,
                    on: const PartialDate.day(2026, 1, 15),
                    createdAt: DateTime(2026),
                  ),
                  for (final year in [2024, 2025])
                    LifeEvent(
                      id: 'b$year',
                      type: LifeEventType.born,
                      on: PartialDate.year(year),
                      createdAt: DateTime(2026),
                    ),
                ],
              );
      // Any overflow fails the test by itself.
      await _pumpSmall(tester, cat, locale: locale);
      await _tapShown(tester, find.text(es ? 'Mapa' : 'Map'));
      expect(find.byType(PlaceMap), findsOneWidget);
      expect(
        find.textContaining(es ? '¿añadir' : 'Ear-tipped:'),
        findsOneWidget,
      );
      await _tapShown(tester, find.text('By the wall'));
      expect(editEncounterButton(es ? 'Editar' : 'Edit'), findsOneWidget);

      // The edit sheet, with the keyboard up.
      await _tapShown(tester, editCatButton);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(340),
      );
      await tester.ensureVisible(find.text(es ? 'Atigrado' : 'Tabby'));
      await tester.pumpAndSettle();
    });
  }
}
