import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/common_widgets/cat_photo.dart';
import 'package:straycats/src/features/cats/domain/cat.dart';
import 'package:straycats/src/features/cats/domain/cat_traits.dart';
import 'package:straycats/src/features/cats/domain/encounter.dart';
import 'package:straycats/src/features/cats/domain/encounter_details.dart';
import 'package:straycats/src/features/cats/domain/life_event.dart';
import 'package:straycats/src/features/cats/domain/partial_date.dart';
import 'package:straycats/src/features/cats/presentation/film_strip.dart';
import 'package:straycats/src/features/places/domain/coarse_area.dart';
import 'package:straycats/src/features/places/domain/place.dart';
import 'package:straycats/src/features/places/presentation/place_map.dart';

import '../../../helpers.dart';
import 'photo_test_helpers.dart';

final _strip = find.byType(FilmStrip);
final _pages = find.descendant(of: _strip, matching: find.byType(PageView));

/// The card of the story with this date.
Finder _card(String date) => find.widgetWithText(Card, date);

/// The story card with the Edit button.
Finder _marked(String date) =>
    find.ancestor(of: editEncounterButton(), matching: _card(date));

ScrollPosition _page(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).first).position;

ScrollPosition _stories(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable).last).position;

void main() {
  testWidgets("shows the grid's copy until the photo is decoded", (
    tester,
  ) async {
    await seedPhotos(tester, [gridPhotoWidth]);
    await pumpCard(tester, ratio: 2.625);
    final photo = find.descendant(
      of: centrePhoto,
      matching: find.byType(CatPhoto),
    );
    expect(tester.widget<CatPhoto>(photo).cacheWidth, gridPhotoWidth);
  });

  group('the strip', () {
    testWidgets('starts on the newest, in the middle, neighbours in view', (
      tester,
    ) async {
      await pumpCard(tester);
      expect(shownPhoto(tester), 'three');
      final frame = tester.getRect(centrePhoto);
      expect(frame.center.dx, closeTo(206, 0.5));
      // Two by three, but never so wide that the neighbours are lost.
      expect(
        frame.width,
        closeTo(math.min(frame.height * 2 / 3, 412 * 0.65), 0.5),
      );
      expect(frame.width, inInclusiveRange(412 * 0.5, 412 * 0.65));
      await swipe(tester);
      // The one before and the one after peek in at the sides.
      final next = find.descendant(of: _pages, matching: find.byType(CatPhoto));
      final visible = [
        for (var i = 0; i < next.evaluate().length; i++)
          tester.getRect(next.at(i)),
      ].where((r) => r.right > 0 && r.left < 412);
      expect(visible, hasLength(3));
    });

    testWidgets('never moves by itself and has no buttons', (tester) async {
      await pumpCard(tester);
      for (final tip in ['Pause', 'Play']) {
        expect(find.byTooltip(tip), findsNothing);
      }
      await wait(tester, 20000);
      expect(shownPhoto(tester), 'three');
      // Its dates are on the story cards only.
      expect(
        find.descendant(of: _strip, matching: find.byType(Text)),
        findsNothing,
      );
    });

    testWidgets('goes one photo a swipe and stops at both ends', (
      tester,
    ) async {
      await pumpCard(tester);
      await swipe(tester, back: true);
      expect(shownPhoto(tester), 'three');
      // Far enough for two.
      await tester.drag(centrePhoto, const Offset(-700, 0));
      await finish(tester);
      expect(shownPhoto(tester), 'two');
      await tester.fling(centrePhoto, const Offset(-200, 0), 6000);
      await finish(tester);
      expect(shownPhoto(tester), 'one');
      await swipe(tester);
      expect(shownPhoto(tester), 'one');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      // A short drag goes back where it was.
      await tester.drag(centrePhoto, const Offset(60, 0));
      await finish(tester);
      expect(shownPhoto(tester), 'one');
      // A short fling is enough.
      await tester.fling(centrePhoto, const Offset(60, 0), 1000);
      await finish(tester);
      expect(shownPhoto(tester), 'two');
    });

    testWidgets('a tap on a neighbour brings it to the middle', (tester) async {
      await pumpCard(tester);
      await tester.tapAt(Offset(405, tester.getCenter(centrePhoto).dy));
      await finish(tester);
      expect(fullScreen, findsNothing);
      expect(shownPhoto(tester), 'two');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
    });

    testWidgets('a vertical drag on it scrolls the page', (tester) async {
      await pumpCard(tester, size: const Size(412, 500));
      await tester.drag(centrePhoto, const Offset(0, -80));
      await finish(tester);
      expect(_page(tester).pixels, greaterThan(0));
      expect(shownPhoto(tester), 'three');
    });

    testWidgets('each photo is labelled, and can be moved to and opened', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpCard(tester);
      final first = find.semantics.byLabel('Photo 1 of 3, Mar 1, 2026');
      final second = find.semantics.byLabel('Photo 2 of 3, Feb 1, 2026');
      expect(first, findsOne);
      expect(second, findsOne);
      tester.semantics.tap(second);
      await finish(tester);
      expect(shownPhoto(tester), 'two');
      tester.semantics.tap(find.semantics.byLabel('Photo 2 of 3, Feb 1, 2026'));
      await finish(tester);
      expect(fullScreen, findsOneWidget);
      semantics.dispose();
    });

    testWidgets('one photo is a single frame that does not swipe', (
      tester,
    ) async {
      await pumpCard(
        tester,
        cat: Cat(id: '1', name: 'Ciccio', encounters: [met('one', 1)]),
      );
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      await tester.drag(centrePhoto, const Offset(-250, 0));
      await tester.pump();
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      expect(editEncounterButton(), findsOneWidget);
      await tapAndFinish(tester, centrePhoto);
      expect(fullScreen, findsOneWidget);
      expect(find.byTooltip('Play'), findsNothing);
    });

    testWidgets('no photo: a placeholder that opens nothing', (tester) async {
      await pumpCard(
        tester,
        cat: const Cat(id: '1', name: 'Ciccio', encounters: []),
      );
      expect(_pages, findsNothing);
      expect(
        find.descendant(of: _strip, matching: find.byIcon(Icons.broken_image)),
        findsOneWidget,
      );
      await tester.tap(_strip);
      await finish(tester);
      expect(fullScreen, findsNothing);
    });

    testWidgets('leaving the page leaves nothing running', (tester) async {
      await pumpCard(tester);
      await swipe(tester);
      await tester.pumpWidget(const SizedBox());
      // A timer still pending would fail the test.
    });
  });

  group('the strip and the story', () {
    testWidgets('a swipe marks the card, at the same height', (tester) async {
      await pumpCard(tester);
      expect(_marked('Mar 1, 2026'), findsOneWidget);
      final height = tester.getSize(_card('Mar 1, 2026')).height;
      await swipe(tester);
      expect(_marked('Feb 1, 2026'), findsOneWidget);
      expect(editEncounterButton(), findsOneWidget);
      expect(tester.getSize(_card('Mar 1, 2026')).height, height);
      expect(tester.getSize(editEncounterButton()), const Size(48, 48));
    });

    testWidgets('a tap on a card brings its photo to the middle', (
      tester,
    ) async {
      await pumpCard(tester);
      // Two along, and it does not stop at the one between.
      await _stories(tester).moveTo(_stories(tester).maxScrollExtent - 250);
      await tester.pump();
      await tapAndFinish(tester, _card('Jan 1, 2026'));
      expect(shownPhoto(tester), 'one');
      expect(_marked('Jan 1, 2026'), findsOneWidget);
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      expect(fullScreen, findsNothing);
    });

    testWidgets('a second card tapped on the way wins', (tester) async {
      await pumpCard(tester);
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(-200, 0),
      );
      await finish(tester);
      await tester.tap(_card('Jan 1, 2026'));
      await tester.pump();
      // Past the middle photo, then back to it.
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(_card('Feb 1, 2026'));
      await finish(tester);
      expect(shownPhoto(tester), 'two');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      expect(_marked('Feb 1, 2026'), findsOneWidget);
    });

    testWidgets('a swipe scrolls the story sideways, not the page', (
      tester,
    ) async {
      await pumpCard(tester, size: const Size(360, 640));
      final before = _stories(tester).pixels;
      await swipe(tester);
      await swipe(tester);
      expect(shownPhoto(tester), 'one');
      expect(_stories(tester).pixels, greaterThan(before));
      expect(
        tester.getRect(_card('Jan 1, 2026')).right,
        lessThanOrEqualTo(360),
      );
      expect(_page(tester).pixels, 0);
    });

    testWidgets('a new encounter does not move the shown photo', (
      tester,
    ) async {
      final repo = await pumpCard(tester);
      await swipe(tester);
      await repo.addEncounter('1', met('four', 4));
      await finish(tester);
      expect(shownPhoto(tester), 'two');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
      expect(_marked('Feb 1, 2026'), findsOneWidget);
    });

    testWidgets('deleting the shown encounter shows the nearest', (
      tester,
    ) async {
      final repo = await pumpCard(tester);
      await swipe(tester);
      await swipe(tester); // the oldest
      await tester.ensureVisible(editEncounterButton());
      await finish(tester);
      await tapAndFinish(tester, editEncounterButton());
      await tapAndFinish(tester, find.text('Delete'));
      await tapAndFinish(tester, find.widgetWithText(FilledButton, 'Delete'));
      expect(repo.deleted, ['one']);
      expect(shownPhoto(tester), 'two');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.5));
    });

    testWidgets('read only marks a card, with no Edit', (tester) async {
      await pumpCard(tester, ownerUid: 'u1');
      // The owner's photos never arrive here, so there is no picture to read.
      await swipe(tester);
      final marked = tester
          .widgetList<Card>(find.byType(Card))
          .where((c) => c.color != null);
      expect(marked, hasLength(1));
      expect(tester.widget<Card>(_card('Feb 1, 2026')), same(marked.single));
      expect(editEncounterButton(), findsNothing);
    });
  });

  // A cat with everything on its page: a badge, a notice, long words.
  Cat full() {
    Encounter at(String id, int month, String note) => Encounter(
      id: id,
      photoId: id,
      time: DateTime(2026, month, 1),
      details: EncounterDetails(
        conditions: const [Condition.earTipped, Condition.thin],
        note: note,
      ),
      place: Place(
        area: CoarseArea.fromGeohash('9g3qrj'),
        neighbourhood: 'Santa María la Ribera',
      ),
    );
    return Cat(
          id: '1',
          name: 'Princess Buttercup of the Market Stalls the Third',
          encounters: [
            at('one', 1, 'By the wall'),
            at('two', 2, 'On the roof'),
          ],
        )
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
  }

  for (final size in const [Size(360, 640), Size(640, 360)]) {
    for (final locale in const [Locale('en'), Locale('es')]) {
      testWidgets('fits $size with large text ($locale)', (tester) async {
        final es = locale.languageCode == 'es';
        // Any overflow fails the test by itself.
        await pumpCard(
          tester,
          cat: full(),
          size: size,
          textScale: 1.3,
          locale: locale,
        );
        expect(tester.getSize(centrePhoto).height, greaterThanOrEqualTo(200));
        final map = find.byTooltip(es ? 'Mapa' : 'Map');
        await tester.ensureVisible(map);
        await finish(tester);
        await tapAndFinish(tester, map);
        expect(find.byType(PlaceMap), findsOneWidget);
        await tester.ensureVisible(
          editEncounterButton(es ? 'Editar encuentro' : 'Edit encounter'),
        );
        await finish(tester);
        await tester.ensureVisible(centrePhoto);
        await finish(tester);
        await tapAndFinish(tester, centrePhoto);
        expect(fullScreen, findsOneWidget);
        // Close and play.
        expect(find.byType(IconButton), findsNWidgets(2));
      });
    }
  }
}
