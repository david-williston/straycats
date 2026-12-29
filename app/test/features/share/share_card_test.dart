import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:straycats/src/features/auth/data/fake_auth_repository.dart';
import 'package:straycats/src/features/cats/domain/cat.dart';
import 'package:straycats/src/features/cats/domain/cat_traits.dart';
import 'package:straycats/src/features/cats/domain/encounter.dart';
import 'package:straycats/src/features/cats/domain/encounter_details.dart';
import 'package:straycats/src/features/cats/domain/life_event.dart';
import 'package:straycats/src/features/cats/domain/partial_date.dart';
import 'package:straycats/src/features/cats/presentation/cat_card.dart';
import 'package:straycats/src/features/cats/presentation/film_strip.dart';
import 'package:straycats/src/features/places/domain/coarse_area.dart';
import 'package:straycats/src/features/places/domain/place.dart';
import 'package:straycats/src/features/places/presentation/place_map.dart';
import 'package:straycats/src/features/share/data/card_image.dart';
import 'package:straycats/src/features/share/data/card_sharer.dart';
import 'package:straycats/src/features/share/data/share_choices_repository.dart';
import 'package:straycats/src/features/share/presentation/photo_framing.dart';
import 'package:straycats/src/features/share/presentation/share_card.dart';
import 'package:straycats/src/features/share/presentation/share_card_page.dart';
import 'package:straycats/src/localization/app_localizations.dart';
import 'package:straycats/src/localization/encounter_labels.dart';
import 'package:straycats/src/theme/app_theme.dart';

import '../../helpers.dart';

/// A photo that is there at once.
class _Picture extends ImageProvider<_Picture> {
  _Picture(this.image);
  final ui.Image image;

  @override
  Future<_Picture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_Picture key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image.clone())),
      );
}

/// A photo that is never decoded, or fails to be.
class _NoPicture extends ImageProvider<_NoPicture> {
  _NoPicture({this.fails = false});
  final bool fails;

  @override
  Future<_NoPicture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_NoPicture key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        fails
            ? Future<ImageInfo>.error(const FileSystemException('gone'))
            : Completer<ImageInfo>().future,
      );
}

class _FakeSharer extends CardSharer {
  final shared = <Uint8List>[];
  final texts = <String?>[];

  @override
  Future<File> share(Uint8List png, {String? text}) async {
    shared.add(png);
    texts.add(text);
    return File('/cache/cat-card-1.png');
  }
}

class _BrokenChoices implements ShareChoicesRepository {
  @override
  Future<Set<ShareDetail>> load() async =>
      throw const FileSystemException('no');

  @override
  Future<void> save(Set<ShareDetail> details) async =>
      throw const FileSystemException('no');
}

SharePhoto _photo(
  String id, {
  List<Condition> conditions = const [],
  List<Care> care = const [],
}) => SharePhoto(
  id: id,
  file: File('/cats/$id.jpg'),
  time: DateTime(2026, 11, 3),
  conditions: conditions,
  care: care,
);

ShareCardData _data({
  String name = 'Mountain Lion',
  String? neighbourhood = 'Roma Norte',
  List<SharePhoto>? photos,
  bool looks = true,
  bool sterilised = false,
  bool vaccinated = false,
  bool checkedUp = false,
  CatSex? sex = CatSex.female,
}) => ShareCardData(
  name: name,
  photos:
      photos ??
      [
        _photo('1', conditions: [Condition.healthy], care: [Care.fed]),
      ],
  sex: looks ? sex : null,
  hair: looks ? CatHair.short : null,
  colour: looks ? CatColour.tabby : null,
  knownSince: DateTime(2026, 11, 3),
  neighbourhood: neighbourhood,
  sterilised: sterilised,
  vaccinated: vaccinated,
  checkedUp: checkedUp,
);

const _everything = {
  ShareDetail.description,
  ShareDetail.knownSince,
  ShareDetail.neighbourhood,
  ShareDetail.health,
};

late ui.Image _landscape;
late ui.Image _portrait;

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
}) => MaterialApp(
  theme: theme,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Future<void> _pumpCard(
  WidgetTester tester,
  ShareCardData data, {
  Locale locale = const Locale('en'),
  Set<ShareDetail> details = defaultShareDetails,
  String message = '',
}) async {
  tester.view.physicalSize = const Size(1080, 1350);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      locale: locale,
      Scaffold(
        body: RepaintBoundary(
          child: ShareCard(
            data: data,
            photo: data.photos.first,
            image: _Picture(_landscape),
            details: details,
            message: message,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpPage(
  WidgetTester tester, {
  _FakeSharer? sharer,
  ShareCardData? data,
  String? initialPhoto,
  ShareChoicesRepository? choices,
  ImageProvider Function(SharePhoto)? image,
  ImageProvider Function(SharePhoto)? largeImage,
  ThemeData? theme,
  Locale locale = const Locale('en'),
  Size size = const Size(412, 923),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final landscape = _Picture(_landscape);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        cardSharerProvider.overrideWithValue(sharer ?? _FakeSharer()),
        shareChoicesRepositoryProvider.overrideWithValue(
          choices ?? FakeShareChoicesRepository(),
        ),
      ],
      child: _app(
        locale: locale,
        theme: theme,
        ShareCardPage(
          data: data ?? _data(),
          largeImage: largeImage,
          initialPhoto: initialPhoto,
          image: image ?? (_) => landscape,
          render: (_) async => Uint8List.fromList([1, 2, 3]),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

ShareCard _card(WidgetTester tester) =>
    tester.widget<ShareCard>(find.byType(ShareCard));

Finder _onCard(String text) => find.descendant(
  of: find.byType(ShareCard),
  matching: find.textContaining(text),
);

/// Every word on the card.
String _words(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(of: find.byType(ShareCard), matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .join('\n');

Future<void> _tick(WidgetTester tester, String label) async {
  final box = find.widgetWithText(CheckboxListTile, label);
  await tester.ensureVisible(box);
  await tester.pump();
  await tester.tap(box);
  await tester.pump();
}

bool _ticked(WidgetTester tester, String label) => tester
    .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, label))
    .value!;

Future<void> _tapShare(WidgetTester tester) async {
  await tester.tap(find.byType(FilledButton));
  await tester.pump();
  await tester.pump();
}

Future<void> _loadFont(String family, String file) async {
  final bytes = File('assets/fonts/$file').readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Real letters, so that what fits here fits on the phone.
    await _loadFont('Nunito', 'Nunito-Variable.ttf');
    await _loadFont('Dancing Script', 'DancingScript-Variable.ttf');
    _landscape = await createTestImage(width: 400, height: 200, cache: false);
    _portrait = await createTestImage(width: 200, height: 400, cache: false);
  });

  group('the card', () {
    testWidgets('has the description and month by default', (tester) async {
      await _pumpCard(tester, _data());
      expect(find.text('Mountain Lion'), findsOneWidget);
      expect(find.text('Female · short hair · tabby'), findsOneWidget);
      expect(find.text('Known since November 2026'), findsOneWidget);
      expect(_words(tester), isNot(contains('Roma Norte')));
      expect(_words(tester), isNot(contains('Fed')));
      expect(find.byType(PlaceMap), findsNothing);
    });

    testWidgets('has every detail when ticked', (tester) async {
      await _pumpCard(
        tester,
        _data(sterilised: true),
        details: _everything,
        message: 'My favourite neighbour',
      );
      expect(find.text('Last seen around Roma Norte'), findsOneWidget);
      expect(find.text('Spayed, Looks healthy, Fed it'), findsOneWidget);
      expect(find.text('“My favourite neighbour”'), findsOneWidget);
    });

    testWidgets('puts health entries first, in the cat\'s gender', (
      tester,
    ) async {
      for (final (locale, sex, row) in [
        (
          'en',
          CatSex.female,
          'Vaccinated, Spayed, Had a check-up, Looks healthy, Fed it',
        ),
        ('es', CatSex.female, 'Vacunada, Esterilizada, Fue a revisión'),
        ('es', CatSex.male, 'Vacunado, Castrado, Fue a revisión'),
        ('es', null, 'Con vacunas, Esterilización, Fue a revisión'),
      ]) {
        await _pumpCard(
          tester,
          _data(sex: sex, vaccinated: true, sterilised: true, checkedUp: true),
          locale: Locale(locale),
          details: {ShareDetail.health},
        );
        await tester.pump();
        expect(_onCard(row), findsOneWidget, reason: '$locale $sex');
      }
    });

    testWidgets('calls a healthy cat healthy in her own gender', (
      tester,
    ) async {
      for (final (sex, words) in [
        (CatSex.female, 'Se ve sana'),
        (CatSex.male, 'Se ve sano'),
        (null, 'Se ve bien'),
      ]) {
        await _pumpCard(
          tester,
          _data(
            sex: sex,
            photos: [
              _photo('1', conditions: [Condition.healthy]),
            ],
          ),
          locale: const Locale('es'),
          details: {ShareDetail.health},
        );
        await tester.pump();
        expect(find.text(words), findsOneWidget);
      }
    });

    testWidgets('gives health two lines, then drops whole items', (
      tester,
    ) async {
      final full = _data(
        vaccinated: true,
        sterilised: true,
        checkedUp: true,
        photos: [_photo('1', conditions: Condition.values, care: Care.values)],
      );
      for (final locale in ['en', 'es']) {
        await _pumpCard(
          tester,
          full,
          locale: Locale(locale),
          details: _everything,
          message: 'w ' * (maxShareMessageLength ~/ 2),
        );
        await tester.pump();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(ShareCard)),
        );
        final row = tester.widget<Text>(
          find.textContaining(l10n.shareCardVaccinated('female')),
        );
        expect(row.maxLines, 2);
        expect(row.data, endsWith(' …'));
        final items = full.healthOf(l10n, full.photos.first);
        final kept = row.data!.replaceFirst(' …', '').split(', ');
        expect(kept, items.take(kept.length));
        expect(
          tester.getSize(find.byType(Image).first).height,
          greaterThanOrEqualTo(1350 * 0.45),
          reason: locale,
        );
      }
    });

    testWidgets('speaks Spanish when the app does', (tester) async {
      await _pumpCard(
        tester,
        _data(),
        locale: const Locale('es'),
        details: _everything,
      );
      expect(find.text('Conocido desde noviembre de 2026'), findsOneWidget);
      expect(find.text('Última vez por Roma Norte'), findsOneWidget);
      expect(find.text('App StrayCats · straycats.love'), findsOneWidget);
      expect(
        find.text(
          'Para que cuidar gatos sea más fácil, compartiendo sus historias.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('has no row for what is not known', (tester) async {
      await _pumpCard(
        tester,
        _data(looks: false, neighbourhood: null, photos: [_photo('1')]),
        details: _everything,
      );
      expect(find.byIcon(Icons.pets), findsNothing);
      expect(find.byIcon(Icons.place_outlined), findsNothing);
      expect(find.byIcon(Icons.favorite_border), findsNothing);
      expect(find.byIcon(Icons.format_quote), findsNothing);
      expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    });

    testWidgets('gives the photo the room left over', (tester) async {
      Size photo() => tester.getSize(find.byType(Image).first);

      await _pumpCard(tester, _data(), details: const {});
      final bare = photo().height;
      expect(photo().width, 1080);
      await _pumpCard(
        tester,
        _data(sterilised: true),
        details: _everything,
        message: 'w' * maxShareMessageLength,
        locale: const Locale('es'),
      );
      expect(photo().height, lessThan(bare));
      expect(photo().height, greaterThanOrEqualTo(1350 * 0.45));
      expect(tester.takeException(), isNull);
    });

    testWidgets('writes the name by hand, smaller when long', (tester) async {
      TextStyle style(String name) =>
          tester.widget<Text>(find.text(name)).style!;

      await _pumpCard(tester, _data(name: 'Güero'));
      expect(style('Güero').fontFamily, 'Dancing Script');
      expect(style('Güero').fontSize, 110);
      const long = 'Sir Bartholomew Whiskerton';
      await _pumpCard(tester, _data(name: long));
      expect(style(long).fontSize, lessThan(110));
      final longest = 'Sir Bartholomew Whiskerton ' * 3;
      await _pumpCard(tester, _data(name: longest));
      final text = tester.widget<Text>(find.text(longest.trim()));
      expect(text.style!.fontSize, 72);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says the cat has no name yet, in both languages', (
      tester,
    ) async {
      await _pumpCard(tester, _data(name: '  '));
      expect(find.text('A cat with no name yet'), findsOneWidget);
      await _pumpCard(tester, _data(name: ''), locale: const Locale('es'));
      await tester.pump();
      expect(find.text('Un gato sin nombre todavía'), findsOneWidget);
    });

    testWidgets('always says where it is from, never cut off', (tester) async {
      for (final (locale, brand, mission) in [
        (
          'en',
          'StrayCats app · straycats.love',
          'Making it easier to care for cats, by sharing their stories.',
        ),
        (
          'es',
          'App StrayCats · straycats.love',
          'Para que cuidar gatos sea más fácil, compartiendo sus historias.',
        ),
      ]) {
        await _pumpCard(
          tester,
          _data(),
          locale: Locale(locale),
          details: const {},
        );
        await tester.pump();
        for (final line in [brand, mission]) {
          final text = tester.widget<Text>(find.text(line));
          expect(text.maxLines, isNull);
          expect(text.overflow, isNull);
          expect(
            tester.getRect(find.text(line)).bottom,
            lessThanOrEqualTo(1350),
          );
        }
      }
    });

    testWidgets('shows no counts or rankings', (tester) async {
      await _pumpCard(tester, _data(), details: _everything);
      expect(find.textContaining(RegExp(r'\d+ (times|veces)')), findsNothing);
    });
  });

  group('the screen', () {
    testWidgets('starts with the defaults and ticking changes the card', (
      tester,
    ) async {
      await _pumpPage(tester);
      expect(_ticked(tester, 'Description'), isTrue);
      expect(_ticked(tester, 'Known since'), isTrue);
      expect(_ticked(tester, 'Neighbourhood'), isFalse);
      expect(_ticked(tester, 'Health and care'), isFalse);
      expect(_ticked(tester, 'A few words from you'), isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(_onCard('Roma Norte'), findsNothing);
      await _tick(tester, 'Neighbourhood');
      expect(_onCard('Last seen around Roma Norte'), findsOneWidget);
      await _tick(tester, 'Health and care');
      expect(_onCard('Looks healthy, Fed it'), findsOneWidget);
      await _tick(tester, 'Description');
      expect(_onCard('tabby'), findsNothing);
    });

    testWidgets('offers only what there is to say', (tester) async {
      await _pumpPage(
        tester,
        data: _data(looks: false, neighbourhood: null, photos: [_photo('1')]),
      );
      expect(find.text('Description'), findsNothing);
      expect(find.text('Neighbourhood'), findsNothing);
      expect(find.text('Health and care'), findsNothing);
      expect(find.text('Known since'), findsOneWidget);
      expect(find.text('A few words from you'), findsOneWidget);
    });

    testWidgets('puts the words typed on the card, and only those', (
      tester,
    ) async {
      await _pumpPage(tester);
      await _tick(tester, 'A few words from you');
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, isEmpty);
      expect(field.maxLength, maxShareMessageLength);
      expect(find.byIcon(Icons.format_quote), findsNothing);
      await tester.enterText(find.byType(TextField), 'Says hello daily');
      await tester.pump();
      expect(_onCard('“Says hello daily”'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await _tick(tester, 'A few words from you');
      expect(_onCard('Says hello daily'), findsNothing);
    });

    testWidgets('remembers the ticks, never the words', (tester) async {
      final choices = FakeShareChoicesRepository();
      await _pumpPage(tester, choices: choices);
      await _tick(tester, 'Neighbourhood');
      await _tick(tester, 'Known since');
      await _tick(tester, 'A few words from you');
      await tester.enterText(find.byType(TextField), 'secret');
      expect(choices.ticked, {
        ShareDetail.description,
        ShareDetail.neighbourhood,
      });

      // Another cat, later.
      await _pumpPage(tester, choices: choices);
      expect(_ticked(tester, 'Neighbourhood'), isTrue);
      expect(_ticked(tester, 'Known since'), isFalse);
      expect(_ticked(tester, 'A few words from you'), isFalse);
      expect(find.byType(TextField), findsNothing);
      expect(_onCard('secret'), findsNothing);
    });

    test('the ticks are kept on the phone', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final repo = DeviceShareChoicesRepository(SharedPreferencesAsync());
      expect(await repo.load(), defaultShareDetails);
      await repo.save({ShareDetail.health});
      expect(await repo.load(), {ShareDetail.health});
      await repo.save({});
      expect(await repo.load(), isEmpty);
    });

    testWidgets('works when nothing can be remembered', (tester) async {
      final sharer = _FakeSharer();
      await _pumpPage(tester, sharer: sharer, choices: _BrokenChoices());
      await _tick(tester, 'Neighbourhood');
      expect(_onCard('Roma Norte'), findsOneWidget);
      await _tapShare(tester);
      expect(sharer.shared, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('opens on the given photo, which can be changed', (
      tester,
    ) async {
      final data = _data(
        photos: [
          _photo('1', care: [Care.fed]),
          _photo('2', conditions: [Condition.thin]),
        ],
      );
      await _pumpPage(tester, data: data, initialPhoto: '2');
      expect(_card(tester).photo.id, '2');
      await _tick(tester, 'Health and care');
      expect(_onCard('Thin'), findsOneWidget);
      final first = find.byKey(const ValueKey('thumb-1'));
      await tester.ensureVisible(first);
      await tester.pump();
      await tester.tap(first);
      await tester.pump();
      expect(_card(tester).photo.id, '1');
      expect(_onCard('Fed it'), findsOneWidget);
      expect(_onCard('Thin'), findsNothing);
    });

    testWidgets('has no thumbnails for a single photo', (tester) async {
      await _pumpPage(tester);
      expect(find.byKey(const ValueKey('thumb-1')), findsNothing);
    });

    testWidgets('a drag moves the crop with the finger, to the edges', (
      tester,
    ) async {
      final data = _data(photos: [_photo('1'), _photo('2')]);
      final pictures = {'1': _Picture(_landscape), '2': _Picture(_portrait)};
      // Small enough for the page to have to scroll.
      await _pumpPage(
        tester,
        data: data,
        image: (p) => pictures[p.id]!,
        size: const Size(360, 640),
      );
      final photo = find.byKey(const ValueKey('share-photo'));
      // How much smaller the preview is than the card.
      final scale = tester.getRect(find.byType(ShareCard)).width / 1080;
      final box = tester.getSize(photo);
      final spare = box.height * 2 - box.width;
      expect(_card(tester).alignment, Alignment.center);
      await tester.drag(photo, const Offset(40, 0));
      await tester.pump();
      expect(
        _card(tester).alignment.x,
        moreOrLessEquals(-2 * 40 / scale / spare, epsilon: 0.01),
      );
      expect(_card(tester).alignment.y, 0);
      await tester.drag(photo, const Offset(-2000, 0));
      await tester.pump();
      expect(_card(tester).alignment, Alignment.centerRight);

      // No spare height: a drag up scrolls the page.
      double scrolled() => tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .pixels;
      await tester.drag(photo, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(scrolled(), greaterThan(0));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();

      // Another photo starts in the middle, and moves up and down.
      await tester.ensureVisible(find.byKey(const ValueKey('thumb-2')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('thumb-2')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(_card(tester).alignment, Alignment.center);
      await tester.drag(photo, const Offset(0, -2000));
      await tester.pump();
      expect(_card(tester).alignment, Alignment.bottomCenter);
      expect(scrolled(), 0);
    });

    testWidgets('keeps its hint out of the image', (tester) async {
      await _pumpPage(tester);
      final hint = find.text('Drag and pinch the photo to frame it');
      expect(hint, findsOneWidget);
      // The boundary the image is made of is the one round the card.
      final boundary = find
          .ancestor(
            of: find.byType(ShareCard),
            matching: find.byType(RepaintBoundary),
          )
          .first;
      for (final outside in [hint, find.byType(Checkbox)]) {
        expect(find.descendant(of: boundary, matching: outside), findsNothing);
      }
      expect(tester.getSize(boundary), shareCardSize);
    });

    testWidgets('fits a small phone, large text and the keyboard', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _pumpPage(
        tester,
        data: _data(photos: [_photo('1'), _photo('2')]),
        size: const Size(360, 640),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
      await _tick(tester, 'A few words from you');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CheckboxListTile), findsNothing);
      await tester.enterText(find.byType(TextField), 'Hello there');
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(TextField)).bottom, lessThan(360));
      // The words on the card are on screen too, above the field.
      final words = tester.getRect(_onCard('Hello there'));
      expect(words.top, greaterThan(56));
      expect(
        words.bottom,
        lessThan(tester.getRect(find.byType(TextField)).top),
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsWidgets);
      expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('framing the photo', () {
    const small = Size(360, 640);
    final photo = find.byKey(const ValueKey('share-photo'));

    /// Where on the card a point of the screen is, from the photo's corner.
    Offset onCard(WidgetTester tester, Offset screen) {
      final rect = tester.getRect(photo);
      return (screen - rect.topLeft) *
          (tester.getSize(photo).width / rect.width);
    }

    /// The point of the picture, as a share of it, under a point of the
    /// screen.
    Offset under(WidgetTester tester, Offset screen) {
      final card = _card(tester);
      final box = tester.getSize(photo);
      const picture = Size(400, 200);
      final shown = picture * (coverScale(box, picture) * card.zoom);
      final spare = spareOf(box, picture, card.zoom);
      final a = card.alignment;
      final at = onCard(tester, screen);
      return Offset(
        (at.dx + spare.dx * (a.x + 1) / 2) / shown.width,
        (at.dy + spare.dy * (a.y + 1) / 2) / shown.height,
      );
    }

    /// Two fingers [from] apart around [middle], moved to [to] apart.
    Future<void> pinch(
      WidgetTester tester,
      Offset middle,
      double from,
      double to,
    ) async {
      final a = await tester.startGesture(middle - Offset(from / 2, 0));
      final b = await tester.startGesture(middle + Offset(from / 2, 0));
      await a.moveTo(middle - Offset(to / 2, 0));
      await b.moveTo(middle + Offset(to / 2, 0));
      await a.up();
      await b.up();
      await tester.pump(const Duration(seconds: 1));
    }

    double scrolled(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;

    testWidgets('a pinch zooms about the point between the fingers', (
      tester,
    ) async {
      await _pumpPage(tester, size: small);
      final middle = tester.getCenter(photo) + const Offset(30, -20);
      final before = under(tester, middle);
      await pinch(tester, middle, 40, 80);
      expect(_card(tester).zoom, moreOrLessEquals(2, epsilon: 0.001));
      final after = under(tester, middle);
      expect(after.dx, moreOrLessEquals(before.dx, epsilon: 0.001));
      expect(after.dy, moreOrLessEquals(before.dy, epsilon: 0.001));
      expect(scrolled(tester), 0);
    });

    testWidgets('stops at just covering and at four times, with no gaps', (
      tester,
    ) async {
      await _pumpPage(tester, size: small);
      final middle = tester.getCenter(photo);
      await pinch(tester, middle, 10, 200);
      expect(_card(tester).zoom, maxPhotoZoom);
      // Zoomed in, one finger moves it both ways, to the edges and no more.
      await tester.drag(photo, const Offset(3000, 3000));
      await tester.pump(const Duration(seconds: 1));
      expect(_card(tester).alignment, Alignment.topLeft);
      await tester.drag(photo, const Offset(-3000, -3000));
      await tester.pump(const Duration(seconds: 1));
      expect(_card(tester).alignment, Alignment.bottomRight);
      expect(scrolled(tester), 0);

      // Another height for the photo: the framing stays.
      await _tick(tester, 'Neighbourhood');
      await _tick(tester, 'Health and care');
      expect(_card(tester).zoom, maxPhotoZoom);
      expect(_card(tester).alignment, Alignment.bottomRight);
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();

      await pinch(tester, tester.getCenter(photo), 150, 10);
      expect(_card(tester).zoom, 1);
      final a = _card(tester).alignment;
      expect(a.x.abs(), lessThanOrEqualTo(1));
      expect(a.y.abs(), lessThanOrEqualTo(1));
    });

    test('never leaves an edge of the box bare', () {
      const box = Size(1080, 700);
      const image = Size(400, 200);
      var zoom = 1.0;
      var alignment = Alignment.center;
      for (var i = 0; i < 200; i++) {
        (zoom, alignment) = reframe(
          box: box,
          image: image,
          zoom: zoom,
          alignment: alignment,
          from: Offset(i * 37 % 1080, i * 53 % 700),
          to: Offset(i * 71 % 1080, i * 11 % 700),
          factor: const [0.3, 1.7, 1.0, 2.5][i % 4],
        );
        expect(zoom, inInclusiveRange(1, maxPhotoZoom));
        expect(alignment.x, inInclusiveRange(-1, 1));
        expect(alignment.y, inInclusiveRange(-1, 1));
      }
    });

    testWidgets('a late second finger still zooms, and the page holds still', (
      tester,
    ) async {
      // The first finger barely moves, then moves far enough to scroll.
      for (final first in [8.0, 60.0]) {
        await _pumpPage(tester, size: small);
        final middle = tester.getCenter(photo);
        final a = await tester.startGesture(middle);
        await a.moveBy(Offset(0, -first));
        await tester.pump();
        final b = await tester.startGesture(middle + const Offset(60, 0));
        await tester.pump();
        final held = scrolled(tester);
        await a.moveBy(const Offset(-30, -40));
        await b.moveBy(const Offset(30, -40));
        await tester.pump();
        expect(_card(tester).zoom, greaterThan(1.5), reason: '$first');
        expect(scrolled(tester), held);
        if (first < 18) expect(held, 0);

        // Lifting a finger changes nothing; the other goes on dragging.
        final zoom = _card(tester).zoom;
        final alignment = _card(tester).alignment;
        await b.up();
        await tester.pump();
        expect(_card(tester).alignment, alignment);
        await a.moveBy(const Offset(5, 0));
        await tester.pump();
        expect(_card(tester).zoom, zoom);
        expect(_card(tester).alignment.x, lessThan(alignment.x));
        expect(
          _card(tester).alignment.y,
          moreOrLessEquals(alignment.y, epsilon: 1e-9),
        );
        await a.up();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('starts again on a double tap or another photo', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        size: small,
        data: _data(photos: [_photo('1'), _photo('2')]),
      );
      await pinch(tester, tester.getCenter(photo), 40, 120);
      await tester.tap(photo);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(photo);
      await tester.pump(const Duration(seconds: 1));
      expect(_card(tester).zoom, 1);
      expect(_card(tester).alignment, Alignment.center);

      await pinch(tester, tester.getCenter(photo), 40, 120);
      final thumb = find.byKey(const ValueKey('thumb-2'));
      await tester.ensureVisible(thumb);
      await tester.pump();
      await tester.tap(thumb);
      await tester.pump();
      expect(_card(tester).zoom, 1);
      expect(_card(tester).alignment, Alignment.center);
    });

    testWidgets('can be zoomed by a screen reader', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpPage(tester);
      final node = tester.getSemantics(find.bySemanticsLabel('Photo zoom'));
      expect(node.value, '100%');
      tester.platformDispatcher.onSemanticsActionEvent!(
        ui.SemanticsActionEvent(
          type: ui.SemanticsAction.increase,
          viewId: tester.view.viewId,
          nodeId: node.id,
        ),
      );
      await tester.pump();
      expect(_card(tester).zoom, 1.25);
      semantics.dispose();
    });

    testWidgets('decodes it larger once zoomed past its pixels', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      var wanted = 0;
      final large = _Picture(_landscape);
      await _pumpPage(
        tester,
        sharer: sharer,
        largeImage: (_) {
          wanted++;
          return large;
        },
      );
      final small = _card(tester).image;
      // The test picture is smaller than the card, so it is wanted at once
      // when the framing changes.
      expect(wanted, 0);
      await pinch(tester, tester.getCenter(photo), 40, 120);
      await tester.pump();
      expect(wanted, greaterThan(0));
      expect(_card(tester).image, same(large));
      expect(_card(tester).image, isNot(same(small)));
      await _tapShare(tester);
      expect(sharer.shared, hasLength(1));
    });

    testWidgets('the image shows the framing the preview does', (tester) async {
      // Red on the left, blue on the right.
      final halves = (await tester.runAsync(() {
        final recorder = ui.PictureRecorder();
        Canvas(recorder)
          ..drawRect(
            const Rect.fromLTWH(0, 0, 200, 200),
            Paint()..color = const Color(0xFFFF0000),
          )
          ..drawRect(
            const Rect.fromLTWH(200, 0, 200, 200),
            Paint()..color = const Color(0xFF0000FF),
          );
        return recorder.endRecording().toImage(400, 200);
      }))!;
      final picture = _Picture(halves);
      await _pumpPage(tester, image: (_) => picture);

      Future<List<int>> leftOfMiddle() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find
              .ancestor(
                of: find.byType(ShareCard),
                matching: find.byType(RepaintBoundary),
              )
              .first,
        );
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          final bytes = (await image.toByteData())!;
          final i = (300 * image.width + 300) * 4;
          return [bytes.getUint8(i), bytes.getUint8(i + 2)];
        }))!;
      }

      expect(await leftOfMiddle(), [255, 0]);
      await tester.drag(photo, const Offset(-3000, 0));
      await tester.pump(const Duration(seconds: 1));
      expect(await leftOfMiddle(), [0, 255]);
    });

    testWidgets('leaves the whole page on a Pixel 9 without scrolling', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 50, bottom: 24);
      for (final locale in ['en', 'es']) {
        await _pumpPage(
          tester,
          locale: Locale(locale),
          data: _data(
            photos: [
              _photo('1', care: [Care.fed]),
              _photo('2'),
            ],
          ),
          theme: lightTheme(),
        );
        await tester.pumpAndSettle();
        final page = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        expect(page.maxScrollExtent, 0, reason: locale);
        expect(find.byType(CheckboxListTile), findsNWidgets(5));
        for (var i = 0; i < 5; i++) {
          final row = find.byType(CheckboxListTile).at(i);
          expect(row.hitTestable(), findsOneWidget);
          expect(tester.getSize(row).height, greaterThanOrEqualTo(44));
        }
        expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
        final preview = tester.getRect(find.byType(ShareCard)).height;
        expect(preview, inInclusiveRange(220, 360));
      }
    });
  });

  group('sharing', () {
    testWidgets('sends the card with a message, and never a place', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      await _pumpPage(tester, sharer: sharer);
      await _tick(tester, 'Neighbourhood');
      await _tapShare(tester);
      expect(sharer.shared, hasLength(1));
      expect(
        sharer.texts.single,
        ('Meet Mountain Lion, a cat I know. StrayCats: making it easier to '
            'care for cats, by sharing their stories. https://straycats.love'),
      );
    });

    testWidgets('writes the message in Spanish, with or without a name', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      await _pumpPage(
        tester,
        sharer: sharer,
        data: _data(name: ''),
        locale: const Locale('es'),
      );
      await _tapShare(tester);
      expect(
        sharer.texts.single,
        ('Te presento a un gato que conozco. StrayCats: para que cuidar gatos '
            'sea más fácil, compartiendo sus historias. '
            'https://straycats.love/es/'),
      );
    });

    testWidgets('decodes the file big enough to cover the card', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('photo');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/1.png');
      await tester.runAsync(() async {
        final big = await createTestImage(
          width: 2400,
          height: 3200,
          cache: false,
        );
        final png = await big.toByteData(format: ui.ImageByteFormat.png);
        file.writeAsBytesSync(png!.buffer.asUint8List());
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            shareChoicesRepositoryProvider.overrideWithValue(
              FakeShareChoicesRepository(),
            ),
          ],
          child: _app(
            ShareCardPage(
              data: _data(
                photos: [SharePhoto(id: '1', file: file, time: DateTime(2026))],
              ),
            ),
          ),
        ),
      );
      final image = _card(tester).image;
      // The page's own decoding is stuck in the test's clock; start afresh.
      imageCache
        ..clear()
        ..clearLiveImages();
      final size = await tester.runAsync(() {
        final done = Completer<Size>();
        image
            .resolve(ImageConfiguration.empty)
            .addListener(
              ImageStreamListener((info, _) {
                if (!done.isCompleted) {
                  done.complete(
                    Size(
                      info.image.width.toDouble(),
                      info.image.height.toDouble(),
                    ),
                  );
                }
                info.dispose();
              }),
            );
        return done.future.timeout(
          const Duration(seconds: 2),
          onTimeout: () => Size.zero,
        );
      });
      expect(size, const Size(1440, 1920));
    });

    testWidgets('waits for the photo, and gives up in the end', (tester) async {
      final sharer = _FakeSharer();
      final never = _NoPicture();
      await _pumpPage(tester, sharer: sharer, image: (_) => never);
      await _tapShare(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      await tester.pump(photoPatience);
      await tester.pumpAndSettle();
      expect(sharer.shared, isEmpty);
      expect(
        find.text('The card could not be shared. Please try again.'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('says so when the photo cannot be read', (tester) async {
      final sharer = _FakeSharer();
      final broken = _NoPicture(fails: true);
      await _pumpPage(tester, sharer: sharer, image: (_) => broken);
      await _tapShare(tester);
      await tester.pumpAndSettle();
      expect(sharer.shared, isEmpty);
      expect(
        find.text('The card could not be shared. Please try again.'),
        findsOneWidget,
      );
    });
  });

  group('the image', () {
    testWidgets('is a PNG with no metadata chunks', (tester) async {
      await _pumpCard(tester, _data(), details: _everything);
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byType(RepaintBoundary).first,
      );
      final png = (await tester.runAsync(() => renderCardPng(boundary)))!;
      expect(png.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final types = pngChunkTypes(png);
      expect(types.first, 'IHDR');
      expect(types.last, 'IEND');
      expect(types, everyElement(isIn({'IHDR', 'IDAT', 'IEND'})));
      final text = String.fromCharCodes(png);
      for (final marker in ['Exif', 'eXIf', 'GPS', 'tEXt', 'iTXt', 'XML']) {
        expect(text.contains(marker), isFalse, reason: marker);
      }
    });

    test('stripping removes EXIF, text and profile chunks', () {
      Uint8List chunk(String type, List<int> data) {
        final b = BytesBuilder();
        b.add((ByteData(4)..setUint32(0, data.length)).buffer.asUint8List());
        b.add(type.codeUnits);
        b.add(data);
        b.add([0, 0, 0, 0]); // CRC, not checked
        return b.toBytes();
      }

      final png = BytesBuilder()
        ..add([137, 80, 78, 71, 13, 10, 26, 10])
        ..add(chunk('IHDR', List.filled(13, 0)))
        ..add(chunk('eXIf', 'GPSLatitude'.codeUnits))
        ..add(chunk('tEXt', 'Comment\x00hi'.codeUnits))
        ..add(chunk('iCCP', [1, 2]))
        ..add(chunk('IDAT', [9, 9]))
        ..add(chunk('IEND', []));
      final clean = stripPngMetadata(png.toBytes());
      expect(pngChunkTypes(clean), ['IHDR', 'IDAT', 'IEND']);
      expect(String.fromCharCodes(clean).contains('GPS'), isFalse);
    });
  });

  group('the file', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('cards'));
    tearDown(() => dir.deleteSync(recursive: true));

    test(
      'is written to the cache folder, old cards deleted, then shared',
      () async {
        File('${dir.path}/cat-card-1.png').writeAsBytesSync([1]);
        File('${dir.path}/other.txt').writeAsBytesSync([1]);
        String? sent;
        String? message;
        final sharer = CardSharer(
          cacheDir: () async => dir,
          send: (path, text) async {
            sent = path;
            message = text;
          },
          now: () => DateTime.fromMillisecondsSinceEpoch(2),
        );
        final file = await sharer.share(
          Uint8List.fromList([7, 7]),
          text: 'hello',
        );
        expect(message, 'hello');
        expect(sent, file.path);
        expect(file.path, '${dir.path}/cat-card-2.png');
        expect(file.readAsBytesSync(), [7, 7]);
        expect(File('${dir.path}/cat-card-1.png').existsSync(), isFalse);
        expect(File('${dir.path}/other.txt').existsSync(), isTrue);
      },
    );
  });

  group('on the cat card', () {
    Future<void> pumpCatCard(
      WidgetTester tester, {
      String? ownerUid,
      bool future = false,
    }) async {
      Encounter met(String id, int month) => Encounter(
        id: id,
        photoId: id,
        time: DateTime(2026, month, 1),
        details: const EncounterDetails(
          conditions: [Condition.thin],
          note: 'PRIVATE NOTE',
        ),
        place: Place(
          area: CoarseArea.fromGeohash('9g3qrj'),
          neighbourhood: 'Roma Norte',
        ),
      );
      final c = Cat(
        id: '1',
        name: 'Güero',
        encounters: [met('a', 1), met('b', 3)],
        events: [
          for (final kind in [null, ...HealthKind.values])
            LifeEvent(
              id: 'health-${kind?.name}',
              type: LifeEventType.health,
              kind: kind,
              on: const PartialDate.day(2026, 4, 1),
              note: 'PRIVATE HEALTH',
            ),
          if (future)
            LifeEvent(
              id: 'later',
              type: LifeEventType.sterilised,
              on: PartialDate.year(DateTime.now().year + 1),
            ),
          for (final type in [
            LifeEventType.missing,
            LifeEventType.died,
            if (!future) LifeEventType.sterilised,
          ])
            LifeEvent(
              id: type.name,
              type: type,
              on: const PartialDate.day(2026, 4, 1),
              note: 'PRIVATE ENTRY',
            ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: fakeOverrides(
            db: FakeFirebaseFirestore(),
            auth: FakeAuthRepository(uid: 'test-uid'),
          ),
          child: _app(CatCard(cat: c, ownerUid: ownerUid)),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('shares the photo in the middle of the strip', (tester) async {
      await pumpCatCard(tester);
      await tester.drag(find.byType(FilmStrip), const Offset(-400, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Share this cat'));
      await tester.pumpAndSettle();
      expect(find.byType(ShareCardPage), findsOneWidget);
      expect(_card(tester).photo.id, 'a');
      expect(_card(tester).data.photos.map((p) => p.id), ['b', 'a']);
      expect(_card(tester).data.knownSince, DateTime(2026));
    });

    testWidgets('keeps notes, places and sad news off the card', (
      tester,
    ) async {
      await pumpCatCard(tester);
      await tester.tap(find.byTooltip('Share this cat'));
      await tester.pumpAndSettle();
      await _tick(tester, 'Neighbourhood');
      await _tick(tester, 'Health and care');
      await _tick(tester, 'A few words from you');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      final words = _words(tester);
      final l10n = AppLocalizations.of(tester.element(find.byType(ShareCard)));
      expect(words, contains('Last seen around Roma Norte'));
      expect(
        words,
        contains(
          'Vaccinated, Sterilised, Had a check-up, '
          '${Condition.thin.label(l10n)}',
        ),
      );
      for (final kind in ['Dental', 'Tests', 'Surgery', 'Other', '2026, A']) {
        expect(words, isNot(contains(kind)), reason: kind);
      }
      expect(RegExp('Vaccinated').allMatches(words), hasLength(1));
      for (final never in [
        'PRIVATE',
        'Passed away',
        'Missing',
        '9g3qrj',
        RegExp(r'\d+\.\d+'),
      ]) {
        expect(words, isNot(contains(never)), reason: '$never');
      }
    });

    testWidgets('leaves out what is dated in the future', (tester) async {
      await pumpCatCard(tester, future: true);
      await tester.tap(find.byTooltip('Share this cat'));
      await tester.pumpAndSettle();
      expect(_card(tester).data.sterilised, isFalse);
      expect(_card(tester).data.vaccinated, isTrue);
    });

    testWidgets("an admin viewing someone else's cat cannot share", (
      tester,
    ) async {
      await pumpCatCard(tester, ownerUid: 'u1');
      expect(find.byTooltip('Share this cat'), findsNothing);
      expect(find.byIcon(Icons.ios_share), findsNothing);
    });
  });
}
