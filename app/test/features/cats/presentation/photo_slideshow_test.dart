import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/common_widgets/cat_photo.dart';
import 'package:straycats/src/features/cats/presentation/cat_card.dart';

import '../../../helpers.dart';
import 'photo_test_helpers.dart';

final _viewer = find.byType(InteractiveViewer);

/// The card, then full screen on the middle photo, paused.
Future<void> _open(WidgetTester tester) async {
  await pumpCard(tester);
  await tapAndFinish(tester, centrePhoto);
  expect(fullScreen, findsOneWidget);
}

Future<void> _play(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Play'));
  await tester.pump();
}

/// Two fingers apart: zooms the photo in.
Future<void> _pinch(WidgetTester tester) async {
  final centre = tester.getCenter(_viewer);
  final a = await tester.startGesture(centre - const Offset(20, 0));
  final b = await tester.startGesture(centre + const Offset(20, 0));
  await tester.pump();
  for (var i = 0; i < 5; i++) {
    await a.moveBy(const Offset(-15, 0));
    await b.moveBy(const Offset(15, 0));
    await tester.pump();
  }
  await a.up();
  await b.up();
  await finish(tester);
}

void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  group('opening and closing', () {
    testWidgets('a tap opens the middle photo, paused; a second closes', (
      tester,
    ) async {
      await pumpCard(tester);
      await swipe(tester);
      await tapAndFinish(tester, centrePhoto);
      expect(fullScreen, findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('Ciccio')),
        findsOneWidget,
      );
      expect(shownPhoto(tester), 'two');
      expect(find.byTooltip('Play'), findsOneWidget);
      await wait(tester, 10000);
      expect(shownPhoto(tester), 'two');
      await tapAndFinish(tester, centrePhoto);
      expect(fullScreen, findsNothing);
      expect(shownPhoto(tester), 'two');
    });

    testWidgets('a tap on the dark around the photo closes too', (
      tester,
    ) async {
      await seedPhotos(tester, [gridPhotoWidth, 923]);
      for (final at in const [Offset(206, 100), Offset(20, 900)]) {
        await _open(tester);
        await tester.tapAt(at);
        await finish(tester);
        expect(fullScreen, findsNothing, reason: '$at');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the tap is "Close" to a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await _open(tester);
      // The photo and the X.
      expect(find.semantics.byLabel('Close'), findsAtLeast(1));
      expect(
        tester.getSemantics(centrePhoto),
        isSemantics(label: 'Close', isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('the X and system back still close', (tester) async {
      await _open(tester);
      await tapAndFinish(tester, find.byType(CloseButton));
      expect(fullScreen, findsNothing);
      await tapAndFinish(tester, centrePhoto);
      await tester.binding.handlePopRoute();
      await finish(tester);
      expect(fullScreen, findsNothing);
      expect(find.byType(CatCard), findsOneWidget);
    });

    testWidgets('two taps at once close only the photo', (tester) async {
      await _open(tester);
      await tester.tap(centrePhoto);
      await tester.tap(centrePhoto, warnIfMissed: false);
      await finish(tester);
      expect(find.byType(CatCard), findsOneWidget);
    });

    testWidgets('the card is left on the photo it ended on', (tester) async {
      await _open(tester);
      await swipe(tester);
      await swipe(tester);
      expect(shownPhoto(tester), 'one');
      await tester.tap(centrePhoto);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      // Already there as it closes, with no scroll to be seen.
      final story = tester
          .state<ScrollableState>(
            find.byType(Scrollable, skipOffstage: false).at(2),
          )
          .position;
      final at = story.pixels;
      await finish(tester);
      expect(story.pixels, at);
      expect(shownPhoto(tester), 'one');
      expect(tester.getCenter(centrePhoto).dx, closeTo(206, 0.01));
      expect(
        find.ancestor(
          of: editEncounterButton(),
          matching: find.widgetWithText(Card, 'Jan 1, 2026'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the photo grows from the strip and shrinks back', (
      tester,
    ) async {
      await seedPhotos(tester, [gridPhotoWidth, 923]);
      await pumpCard(tester);
      final small = tester.getRect(centrePhoto);
      await tester.tap(centrePhoto);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // In flight: neither as small as in the strip nor full size.
      Size flying() => tester.getSize(find.byType(CatPhoto).last);
      expect(flying().width, inExclusiveRange(small.width, 412));
      await finish(tester);
      expect(tester.getSize(find.byType(CatPhoto).first).width, 412);
      await tester.tap(centrePhoto);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(flying().width, inExclusiveRange(small.width, 412));
      await finish(tester);
    });

    testWidgets('at once, with no flight, with reduced motion', (tester) async {
      _reduceMotion(tester);
      await pumpCard(tester);
      await tester.tap(centrePhoto);
      await tester.pump();
      await tester.pump();
      expect(fullScreen, findsOneWidget);
      expect(find.byType(Hero), findsNothing);
      await tester.tap(centrePhoto);
      await tester.pump();
      await tester.pump();
      expect(fullScreen, findsNothing);
    });
  });

  group('playing', () {
    testWidgets('goes older every 4 s and loops', (tester) async {
      await _open(tester);
      await _play(tester);
      await wait(tester, 3900);
      expect(shownPhoto(tester), 'three');
      await wait(tester, 100);
      expect(shownPhoto(tester), 'two');
      // One fades into the other.
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(CatPhoto), findsNWidgets(2));
      await wait(tester, 3700);
      expect(shownPhoto(tester), 'one');
      await wait(tester, 4000);
      expect(shownPhoto(tester), 'three');
      await tapAndFinish(tester, find.byTooltip('Pause'));
      await wait(tester, 10000);
      expect(shownPhoto(tester), 'three');
      // The play button is no tap on the photo.
      expect(fullScreen, findsOneWidget);
    });

    testWidgets('a swipe pauses and loops; it does not close', (tester) async {
      await _open(tester);
      await _play(tester);
      await swipe(tester, back: true);
      expect(shownPhoto(tester), 'one');
      expect(find.byTooltip('Play'), findsOneWidget);
      await swipe(tester);
      expect(shownPhoto(tester), 'three');
      // A short drag goes back where it was.
      await tester.drag(centrePhoto, const Offset(-60, 0));
      await finish(tester);
      expect(shownPhoto(tester), 'three');
      expect(fullScreen, findsOneWidget);
    });

    testWidgets('the time starts again after a pause', (tester) async {
      await _open(tester);
      await _play(tester);
      await wait(tester, 3000);
      await tester.tap(find.byTooltip('Pause'));
      await tester.pump();
      await _play(tester);
      await wait(tester, 3900);
      expect(shownPhoto(tester), 'three');
      await wait(tester, 100);
      expect(shownPhoto(tester), 'two');
    });

    testWidgets('waits in the background, then goes on', (tester) async {
      await _open(tester);
      await _play(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(seconds: 10));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(shownPhoto(tester), 'three');
      await wait(tester, 4000);
      expect(shownPhoto(tester), 'two');
    });

    testWidgets('waits under another page, then goes on', (tester) async {
      await _open(tester);
      await _play(tester);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await finish(tester);
      await wait(tester, 10000);
      navigator.pop();
      await finish(tester);
      expect(shownPhoto(tester), 'three');
      await wait(tester, 4000);
      expect(shownPhoto(tester), 'two');
    });

    testWidgets('closing while playing leaves nothing running', (tester) async {
      await _open(tester);
      await _play(tester);
      await wait(tester, 4000);
      await tapAndFinish(tester, centrePhoto);
      expect(fullScreen, findsNothing);
      await wait(tester, 10000);
      expect(shownPhoto(tester), 'two');
      // It opens paused again.
      await tapAndFinish(tester, centrePhoto);
      expect(find.byTooltip('Play'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('does not fade with reduced motion', (tester) async {
      _reduceMotion(tester);
      await _open(tester);
      await _play(tester);
      await wait(tester, 4000);
      expect(shownPhoto(tester), 'two');
      expect(find.byType(CatPhoto), findsOneWidget);
    });
  });

  group('zoom', () {
    testWidgets('a pinch pauses and does not close; then a tap does', (
      tester,
    ) async {
      await seedPhotos(tester, [gridPhotoWidth, 923]);
      await _open(tester);
      await _play(tester);
      final zoom = tester
          .widget<InteractiveViewer>(_viewer)
          .transformationController!;
      await _pinch(tester);
      expect(fullScreen, findsOneWidget);
      expect(zoom.value.getMaxScaleOnAxis(), greaterThan(1.1));
      expect(find.byTooltip('Play'), findsOneWidget);
      expect(shownPhoto(tester), 'three');

      // Zoomed, a finger pans, and neither swipes nor closes.
      final before = zoom.value.getTranslation().x;
      await tester.drag(_viewer, const Offset(-150, 0));
      await finish(tester);
      expect(shownPhoto(tester), 'three');
      expect(zoom.value.getTranslation().x, lessThan(before));
      expect(fullScreen, findsOneWidget);

      await tester.tapAt(tester.getCenter(_viewer));
      await finish(tester);
      expect(fullScreen, findsNothing);
    });

    testWidgets('a pinch by one finger alone does not close', (tester) async {
      await _open(tester);
      final centre = tester.getCenter(_viewer);
      // The first finger stays put, and lifts last or first.
      for (final firstLiftsFirst in [false, true]) {
        final a = await tester.startGesture(centre - const Offset(20, 0));
        final b = await tester.startGesture(
          centre + const Offset(20, 0),
          pointer: 9,
        );
        await b.moveBy(const Offset(10, 0));
        await (firstLiftsFirst ? a : b).up();
        await (firstLiftsFirst ? b : a).up();
        await finish(tester);
        expect(fullScreen, findsOneWidget);
      }
    });

    testWidgets('another photo starts unzoomed and swipes again', (
      tester,
    ) async {
      await _open(tester);
      final zoom = tester
          .widget<InteractiveViewer>(_viewer)
          .transformationController!;
      await _pinch(tester);
      await _play(tester);
      await wait(tester, 4000);
      await finish(tester);
      expect(shownPhoto(tester), 'two');
      expect(zoom.value.getMaxScaleOnAxis(), 1);
      await tester.drag(_viewer, const Offset(-250, 0));
      await finish(tester);
      expect(shownPhoto(tester), 'one');
    });

    testWidgets('a second finger drops a swipe already begun', (tester) async {
      await _open(tester);
      final centre = tester.getCenter(_viewer);
      final a = await tester.startGesture(centre);
      await a.moveBy(const Offset(-40, 0));
      await a.moveBy(const Offset(-200, 0));
      await tester.pump();
      final b = await tester.startGesture(centre + const Offset(0, 60));
      await tester.pump();
      await a.up();
      await b.up();
      await finish(tester);
      expect(shownPhoto(tester), 'three');
      expect(fullScreen, findsOneWidget);
    });
  });

  testWidgets('read only opens the same way', (tester) async {
    await pumpCard(tester, ownerUid: 'u1');
    await tapAndFinish(tester, centrePhoto);
    expect(find.byTooltip('Play'), findsOneWidget);
    await tapAndFinish(tester, centrePhoto);
    expect(fullScreen, findsNothing);
    expect(editCatButton, findsNothing);
  });
}
