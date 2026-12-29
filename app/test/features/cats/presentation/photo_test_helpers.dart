import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/common_widgets/cat_photo.dart';
import 'package:straycats/src/features/cats/data/fake_cat_repository.dart';
import 'package:straycats/src/features/cats/domain/cat.dart';
import 'package:straycats/src/features/cats/domain/encounter.dart';
import 'package:straycats/src/features/cats/presentation/cat_card.dart';
import 'package:straycats/src/features/cats/presentation/photo_full_screen.dart';
import 'package:straycats/src/features/places/domain/place.dart';
import 'package:straycats/src/localization/app_localizations.dart';
import 'package:straycats/src/theme/app_theme.dart';

import '../../../helpers.dart';

Encounter met(String id, int month, {Place? place}) => Encounter(
  id: id,
  photoId: id,
  time: DateTime(2026, month, 1),
  place: place,
);

/// Three photos, newest first: three, two, one.
Cat threeCats() => Cat(
  id: '1',
  name: 'Ciccio',
  encounters: [met('one', 1), met('two', 2), met('three', 3)],
);

/// The card on its own. Never settled with pumpAndSettle where photos play,
/// which would move the clock on by itself.
Future<FakeCatRepository> pumpCard(
  WidgetTester tester, {
  Cat? cat,
  Size size = const Size(412, 923),
  double textScale = 1,
  Locale locale = const Locale('en'),
  String? ownerUid,
  double ratio = 1,
}) async {
  final shown = cat ?? threeCats();
  final repo = FakeCatRepository([shown]);
  tester.view.physicalSize = size * ratio;
  tester.view.devicePixelRatio = ratio;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: fakeOverrides(cats: repo),
      child: MaterialApp(
        theme: lightTheme(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CatCard(cat: shown, ownerUid: ownerUid),
      ),
    ),
  );
  await tester.pump(); // the cats and the photo files arrive
  await tester.pump();
  return repo;
}

/// Lets a tap, a fade or a route finish, in under a second.
Future<void> finish(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapAndFinish(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await finish(tester);
}

/// Swipes to the next older photo, or with [back] to the newer one.
Future<void> swipe(WidgetTester tester, {bool back = false}) async {
  await tester.drag(centrePhoto, Offset(back ? 200 : -200, 0));
  await finish(tester);
}

Future<void> wait(WidgetTester tester, int milliseconds) async {
  await tester.pump(Duration(milliseconds: milliseconds));
  await tester.pump();
}

/// The id of the large photo, on the page in front.
String shownPhoto(WidgetTester tester) => tester
    .widget<CatPhoto>(
      find.descendant(
        of: find.byKey(const ValueKey('shown-photo')),
        matching: find.byType(CatPhoto),
      ),
    )
    .file!
    .uri
    .pathSegments
    .last
    .split('.')
    .first;

final centrePhoto = find.byKey(const ValueKey('shown-photo'));
final fullScreen = find.byType(PhotoFullScreenPage);

/// Puts a portrait picture in the image cache for each id, at [width], so
/// that the photos have a size.
Future<void> seedPhotos(WidgetTester tester, List<int> widths) async {
  final picture = (await tester.runAsync(
    () => createTestImage(width: 300, height: 400),
  ))!;
  imageCache
    ..clear()
    ..clearLiveImages();
  for (final id in ['one', 'two', 'three']) {
    for (final width in widths) {
      final key = await ResizeImage(
        FileImage(File('/cats/$id.jpg')),
        width: width,
      ).obtainKey(ImageConfiguration.empty);
      imageCache.putIfAbsent(
        key,
        () => OneFrameImageStreamCompleter(
          SynchronousFuture(ImageInfo(image: picture.clone())),
        ),
      );
    }
  }
  addTearDown(imageCache.clear);
}
