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
      find.descendant(
        of: find.byKey(const ValueKey('shown-photo')),
        matching: find.byType(CatPhoto),
      ),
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
      expect(
        tester
            .widget<Text>(find.text('Give this cat a name'))
            .style!
            .fontFamily,
        'Nunito',
      );
    });

    testWidgets('is in the middle of the app bar, in the script face', (
      tester,
    ) async {
      await _open(tester);
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Ciccio'),
      );
      final style = tester.widget<Text>(title).style!;
      expect(style.fontFamily, 'Dancing Script');
      expect(style.fontWeight, FontWeight.w700);
      expect(style.fontSize, 34);
      final width = tester.getSize(find.byType(AppBar)).width;
      expect(tester.getCenter(title).dx, closeTo(width / 2, 1));
    });

    testWidgets('a long one stays on one line, clear of the buttons', (
      tester,
    ) async {
      final name = 'Princess Buttercup of the Market Stalls the Third ' * 2;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final shown = _ciccio(name: name);
      await pumpApp(tester, cats: FakeCatRepository([shown]));
      await tester.pump();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.text(name),
      );
      // The box as drawn, shrunk to the bar.
      final box = tester.getRect(
        find.ancestor(of: title, matching: find.byType(FittedBox)),
      );
      expect(
        box.left,
        greaterThanOrEqualTo(tester.getRect(find.byType(BackButton)).right),
      );
      expect(
        box.right,
        lessThanOrEqualTo(
          tester.getRect(find.byTooltip('Share this cat')).left,
        ),
      );
      expect(tester.widget<Text>(title).maxLines, 1);
    });
  });

  group('the info cards', () {
    final about = find.byKey(const ValueKey('about-card'));
    final lastSeen = find.byKey(const ValueKey('last-seen-card'));

    /// A cat met once, with a place of this [name] unless [placed] is false.
    Cat met({bool looks = true, bool placed = true, String? name}) {
      final cat = Cat(
        id: '1',
        name: 'Ciccio',
        encounters: [
          Encounter(
            id: 'one',
            photoId: 'one',
            time: DateTime(2026),
            place: placed
                ? Place(
                    area: CoarseArea.fromGeohash('9g3qrj'),
                    neighbourhood: name,
                  )
                : null,
          ),
        ],
      );
      return looks
          ? cat.withLooks(
              sex: CatSex.female,
              hair: CatHair.short,
              colour: CatColour.calicoTortie,
            )
          : cat;
    }

    for (final (locale, heading, seen, here, none, edit) in const [
      (
        Locale('en'),
        'About',
        'Last seen around',
        'Here (approx. 1 km)',
        'No description yet',
        'Edit',
      ),
      (
        Locale('es'),
        'Cómo es',
        'Última vez por',
        'Esta zona (aprox. 1 km)',
        'Sin descripción todavía',
        'Editar',
      ),
    ]) {
      testWidgets('side by side, alike in size ($locale)', (tester) async {
        await _pumpSmall(tester, met(name: 'Roma Norte'), locale: locale);
        expect(find.text(heading), findsOneWidget);
        expect(find.text(seen), findsOneWidget);
        expect(find.text('Roma Norte'), findsNWidgets(2));
        final a = tester.getRect(about), b = tester.getRect(lastSeen);
        expect(a.top, b.top);
        expect(a.size, b.size);
        expect(b.left - a.right, 8);
        expect(find.byTooltip(edit), findsOneWidget);
        expect(
          tester.getSize(
            find.widgetWithIcon(IconButton, Icons.edit_outlined).first,
          ),
          const Size(48, 48),
        );
      });

      testWidgets('no looks, and a place with no name ($locale)', (
        tester,
      ) async {
        await _pumpSmall(tester, met(looks: false), locale: locale);
        expect(
          find.descendant(of: about, matching: find.text(none)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: lastSeen, matching: find.text(here)),
          findsOneWidget,
        );
      });
    }

    testWidgets('with no place, "About" is across the page', (tester) async {
      await _pumpSmall(tester, met(placed: false));
      expect(lastSeen, findsNothing);
      expect(tester.getSize(about).width, 360 - 24);
    });

    testWidgets('the whole card does what its button does', (tester) async {
      await _pumpSmall(tester, met(name: 'Roma Norte'));
      await _tapShown(tester, find.text('About'));
      expect(find.byType(BottomSheet), findsOneWidget);
      await _tapShown(tester, find.text('Done'));
      await _tapShown(tester, find.text('Last seen around'));
      expect(find.byType(PlaceMap), findsOneWidget);
      // Below both cards, across the page.
      final map = tester.getRect(find.byType(PlaceMap));
      expect(map.top, greaterThanOrEqualTo(tester.getRect(about).bottom));
      expect(map.width, 360 - 24);
    });

    testWidgets('one button each to a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpSmall(tester, met(name: 'Roma Norte'));
      for (final (finder, label) in [(about, 'Edit'), (lastSeen, 'Map')]) {
        final button = find.descendant(
          of: finder,
          matching: find.byType(IconButton),
        );
        expect(
          tester.getSemantics(button),
          isSemantics(tooltip: label, isButton: true, hasTapAction: true),
        );
      }
      semantics.dispose();
    });

    testWidgets('read only: no Edit', (tester) async {
      await _pumpSmall(tester, met(name: 'Roma Norte'), ownerUid: 'u1');
      expect(about, findsOneWidget);
      expect(find.byTooltip('Edit'), findsNothing);
      await _tapShown(tester, find.text('About'));
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('read only with no looks: no "About"', (tester) async {
      await _pumpSmall(tester, met(looks: false), ownerUid: 'u1');
      expect(about, findsNothing);
      expect(tester.getSize(lastSeen).width, 360 - 24);
    });

    testWidgets('read only with neither: no row', (tester) async {
      await _pumpSmall(
        tester,
        met(looks: false, placed: false),
        ownerUid: 'u1',
      );
      expect(about, findsNothing);
      expect(lastSeen, findsNothing);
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
      final button = find.widgetWithIcon(IconButton, Icons.edit_outlined).last;
      expect(tester.getSize(button), const Size(48, 48));
      await editShownEncounter(tester);
      expect(find.text('Edit encounter'), findsOneWidget);
    });
  });

  testWidgets('the map icon shows and hides the area', (tester) async {
    await _open(tester);
    expect(find.byType(PlaceMap), findsNothing);
    expect(find.byIcon(Icons.map), findsNothing);
    final button = find.widgetWithIcon(IconButton, Icons.map_outlined);
    expect(tester.getSize(button), const Size(48, 48));
    await _tapShown(tester, find.byTooltip('Map'));
    expect(find.byType(PlaceMap), findsOneWidget);
    expect(find.byIcon(Icons.map), findsOneWidget);
    expect(find.byIcon(Icons.map_outlined), findsNothing);
    await _tapShown(tester, find.byTooltip('Hide map'));
    expect(find.byType(PlaceMap), findsNothing);
    expect(find.byIcon(Icons.map_outlined), findsOneWidget);
  });

  group('the map opening and closing', () {
    /// The height of the part of the page the map is uncovered in.
    double uncovered(WidgetTester tester) => tester
        .getSize(
          find
              .ancestor(
                of: find.byType(PlaceMap),
                matching: find.byType(ClipRect),
              )
              .first,
        )
        .height;

    /// Half of the 250 ms, in frames of 1/60 s or so.
    Future<void> halfway(WidgetTester tester) async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    testWidgets('grows and shrinks, then the map is gone', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Map'));
      await tester.pump();
      expect(find.byTooltip('Hide map'), findsOneWidget);
      await halfway(tester);
      expect(uncovered(tester), inExclusiveRange(20, 150));
      // The map keeps its own size while it is uncovered.
      expect(tester.getSize(find.byType(PlaceMap)).height, 160);
      await tester.pumpAndSettle();
      expect(uncovered(tester), 168);

      await tester.tap(find.byTooltip('Hide map'));
      await tester.pump();
      expect(find.byTooltip('Map'), findsOneWidget);
      await halfway(tester);
      final half = uncovered(tester);
      expect(half, inExclusiveRange(20, 150));

      // A tap part way turns it round from where it is.
      await tester.tap(find.byTooltip('Map'));
      await tester.pump();
      expect(uncovered(tester), closeTo(half, 1));
      await tester.pumpAndSettle();
      expect(uncovered(tester), 168);

      await tester.tap(find.byTooltip('Hide map'));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceMap), findsNothing);
    });

    testWidgets('does not jump open when a frame is slow', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Map'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(uncovered(tester), lessThan(20));
      await tester.pumpAndSettle();
      expect(uncovered(tester), 168);
    });

    testWidgets('at once with reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _open(tester);
      await tester.tap(find.byTooltip('Map'));
      await tester.pump();
      expect(uncovered(tester), 168);
      await tester.tap(find.byTooltip('Hide map'));
      await tester.pump();
      expect(find.byType(PlaceMap), findsNothing);
    });
  });

  group('the cat-head button', () {
    for (final (locale, name, title, words) in const [
      (Locale('en'), 'Ciccio', "Add to Ciccio's story", 'Add to story'),
      (Locale('en'), '', 'Add to story', 'Add to story'),
      (
        Locale('es'),
        'Ciccio',
        'Añadir a la historia de Ciccio',
        'Añadir a su historia',
      ),
      (Locale('es'), '', 'Añadir a su historia', 'Añadir a su historia'),
    ]) {
      testWidgets('opens the choices, titled "$title" ($locale)', (
        tester,
      ) async {
        await _pumpSmall(tester, _ciccio(name: name), locale: locale);
        final inSheet = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(title),
        );
        // Its words are its tooltip, not written on the page.
        expect(find.text(words), findsNothing);
        expect(find.byTooltip(words), findsOneWidget);
        await tester.tap(addToStoryButton);
        await tester.pumpAndSettle();
        expect(inSheet, findsOneWidget);
      });
    }

    testWidgets('is one button to a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      expect(find.semantics.byLabel('Add to story'), findsOne);
      expect(
        tester.getSemantics(addToStoryButton),
        isSemantics(label: 'Add to story', isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('is only touched inside the head', (tester) async {
      await _open(tester);
      final head = find.descendant(
        of: addToStoryButton,
        matching: find.byType(CustomPaint),
      );
      expect(tester.getSize(head.last), const Size(70, 63));
      // Between the ears and beside the chin is not the cat.
      final box = tester.getRect(head.last);
      await tester.tapAt(box.topCenter + const Offset(0, 4));
      await tester.tapAt(box.bottomLeft + const Offset(2, -2));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tapAt(box.center);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('floats over the middle of the page, above the bottom', (
      tester,
    ) async {
      await _pumpSmall(tester, _ciccio());
      final button = tester.getRect(addToStoryButton);
      expect(button.center.dx, 180);
      expect(button.bottom, 640 - 16);
      // The page goes on under it, to the bottom.
      expect(
        tester.getRect(find.byType(SingleChildScrollView).first).bottom,
        640,
      );
    });

    for (final (name, cat) in [
      ('the first and last cards', _ciccio()),
      (
        'an only card',
        Cat(
          id: '1',
          name: 'Ciccio',
          encounters: [_met('new', DateTime(2026, 2, 1), note: 'On the roof')],
        ),
      ),
    ]) {
      testWidgets('$name can be moved clear of it', (tester) async {
        await _pumpSmall(tester, cat);
        final page = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        final story = tester
            .state<ScrollableState>(find.byType(Scrollable).last)
            .position;
        // It starts with the first card at the edge.
        expect(tester.getRect(find.byType(Card).at(2)).left, 16);
        final button = tester.getRect(addToStoryButton);
        final cards = find.byType(Card).evaluate().length;
        for (final n in {2, cards - 1}) {
          final card = find.byType(Card).at(n);
          // Up: the page scrolls until the whole row is above it.
          page.jumpTo(page.maxScrollExtent);
          await tester.pump();
          expect(tester.getRect(card).bottom, lessThanOrEqualTo(button.top));
          // Sideways: to the right of it, or all but to the left.
          page.jumpTo(0);
          await tester.pump();
          story.jumpTo(
            story.pixels + tester.getRect(card).left - (button.right + 4),
          );
          await tester.pump();
          expect(tester.getRect(card).left, greaterThan(button.right));
          story.jumpTo(
            story.pixels + tester.getRect(card).right - (button.left - 4),
          );
          await tester.pump();
          expect(tester.getRect(card).right, lessThan(button.left));
        }
      });
    }
  });

  testWidgets('read only: no editing, adding or sharing', (tester) async {
    await _pumpSmall(tester, _ciccio(name: ''), ownerUid: 'u1');
    expect(find.text('A cat with no name yet'), findsOneWidget);
    expect(editCatButton, findsNothing);
    expect(addToStoryButton, findsNothing);
    expect(find.text('Add to story'), findsNothing);
    expect(find.byTooltip('Share this cat'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.textContaining('Ear-tipped'), findsNothing);
    expect(find.byTooltip('Edit'), findsNothing);
    expect(find.byTooltip('Edit encounter'), findsNothing);
    expect(find.byTooltip('Map'), findsOneWidget);
    expect(find.text('No description yet'), findsNothing);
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
      // The choices for the story, with the long name, scroll.
      await tester.tap(addToStoryButton);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(es ? 'Salud' : 'Health'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await _tapShown(tester, find.byTooltip(es ? 'Mapa' : 'Map'));
      expect(find.byType(PlaceMap), findsOneWidget);
      expect(
        find.textContaining(es ? '¿añadir' : 'Ear-tipped:'),
        findsOneWidget,
      );
      await _tapShown(tester, find.text('By the wall'));
      expect(
        editEncounterButton(es ? 'Editar encuentro' : 'Edit encounter'),
        findsOneWidget,
      );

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
