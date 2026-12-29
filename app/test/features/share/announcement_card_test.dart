import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/features/cats/data/fake_cat_repository.dart';
import 'package:straycats/src/features/cats/domain/cat_traits.dart';
import 'package:straycats/src/features/cats/domain/encounter_details.dart';
import 'package:straycats/src/features/cats/domain/life_event.dart';
import 'package:straycats/src/features/cats/domain/partial_date.dart';
import 'package:straycats/src/features/cats/presentation/story_widgets.dart';
import 'package:straycats/src/features/share/data/card_sharer.dart';
import 'package:straycats/src/features/share/data/share_choices_repository.dart';
import 'package:straycats/src/features/share/domain/announcement.dart';
import 'package:straycats/src/features/share/presentation/announcement_text.dart';
import 'package:straycats/src/features/share/presentation/share_card.dart';
import 'package:straycats/src/features/share/presentation/share_card_page.dart';
import 'package:straycats/src/localization/app_localizations.dart';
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

class _FakeSharer extends CardSharer {
  final texts = <String?>[];

  @override
  Future<File> share(Uint8List png, {String? text}) async {
    texts.add(text);
    return File('/cache/cat-card-1.png');
  }
}

/// Fails the test if announcements touch what is remembered.
class _UntouchedChoices implements ShareChoicesRepository {
  int saves = 0;

  @override
  Future<Set<ShareDetail>> load() async => {
    ShareDetail.knownSince,
    ShareDetail.health,
  };

  @override
  Future<void> save(Set<ShareDetail> details) async => saves++;
}

LifeEvent _ev(LifeEventType type, PartialDate on, {HealthKind? kind}) =>
    LifeEvent(
      id: '${type.name}-${on.stored}',
      type: type,
      on: on,
      kind: kind,
      note: 'PRIVATE NOTE',
    );

final _missingEvent = _ev(
  LifeEventType.missing,
  const PartialDate.day(2026, 12, 3),
);

final _missing = Announcement(
  AnnouncementKind.missing,
  event: _missingEvent,
  place: 'Condesa',
  current: true,
);

final _found = Announcement(
  AnnouncementKind.found,
  event: _ev(LifeEventType.found, const PartialDate.day(2026, 12, 12)),
  missing: _missingEvent,
  days: 9,
);

final _birthday = Announcement(
  AnnouncementKind.birthday,
  event: _ev(LifeEventType.born, const PartialDate.day(2023, 12, 29)),
  birthday: DateTime(2026, 12, 29),
  age: 3,
  daysAway: 0,
);

final _sterilised = Announcement(
  AnnouncementKind.sterilised,
  event: _ev(LifeEventType.sterilised, const PartialDate.month(2026, 10)),
);

final _vaccinated = Announcement(
  AnnouncementKind.vaccinated,
  event: _ev(
    LifeEventType.health,
    const PartialDate.day(2026, 12, 20),
    kind: HealthKind.vaccination,
  ),
);

final _memory = Announcement(
  AnnouncementKind.memory,
  event: _ev(LifeEventType.died, const PartialDate.day(2026, 9, 16)),
  born: _ev(LifeEventType.born, const PartialDate.year(2019, around: true)),
  knownSince: DateTime(2025, 3, 2),
);

final _all = [_missing, _found, _birthday, _sterilised, _vaccinated, _memory];

ShareCardData _data({
  String name = 'Lucia',
  CatSex? sex = CatSex.female,
  List<Announcement>? news,
}) => ShareCardData(
  name: name,
  photos: [
    SharePhoto(
      id: '1',
      file: File('/cats/1.jpg'),
      time: DateTime(2026, 11, 3),
      conditions: const [Condition.healthy],
      care: const [Care.fed, Care.gaveWater],
    ),
  ],
  sex: sex,
  hair: CatHair.short,
  colour: CatColour.tabby,
  knownSince: DateTime(2025, 3, 2),
  neighbourhood: 'Roma Norte',
  sterilised: true,
  vaccinated: true,
  checkedUp: true,
  announcements: news ?? _all,
);

late ui.Image _image;

Widget _app(Widget home, [String locale = 'en']) => MaterialApp(
  theme: lightTheme(),
  locale: Locale(locale),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

Future<void> _pumpCard(
  WidgetTester tester,
  Announcement news, {
  ShareCardData? data,
  String locale = 'en',
  Set<ShareDetail> details = const {ShareDetail.description},
  String contact = '',
  String message = '',
}) async {
  tester.view.physicalSize = shareCardSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final d = data ?? _data();
  await tester.pumpWidget(
    KeyedSubtree(
      key: UniqueKey(),
      child: _app(
        Material(
          child: ShareCard(
            data: d,
            photo: d.photos.first,
            image: _Picture(_image),
            news: news,
            details: details,
            contact: contact,
            message: message,
          ),
        ),
        locale,
      ),
    ),
  );
  await tester.pump();
}

Future<void> _pumpPage(
  WidgetTester tester, {
  ShareCardData? data,
  AnnouncementKind? occasion,
  ShareChoicesRepository? choices,
  _FakeSharer? sharer,
  String locale = 'en',
  Size size = const Size(412, 923),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final picture = _Picture(_image);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        cardSharerProvider.overrideWithValue(sharer ?? _FakeSharer()),
        shareChoicesRepositoryProvider.overrideWithValue(
          choices ?? FakeShareChoicesRepository(),
        ),
      ],
      child: _app(
        ShareCardPage(
          data: data ?? _data(),
          occasion: occasion,
          image: (_) => picture,
          render: (_) async => Uint8List.fromList([1]),
        ),
        locale,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// Every word on the card.
String _words(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(of: find.byType(ShareCard), matching: find.byType(Text)),
    )
    .map((t) => t.data)
    .join('\n');

ShareCard _card(WidgetTester tester) =>
    tester.widget<ShareCard>(find.byType(ShareCard));

double _photoShare(WidgetTester tester) =>
    tester.getSize(find.byType(Image).first).height / shareCardSize.height;

bool _ticked(WidgetTester tester, String label) => tester
    .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, label))
    .value!;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _chip(String kind) => find.byKey(ValueKey('occasion-$kind'));

final _contactField = find.byKey(const ValueKey('contact-field'));

Future<void> _loadFont(String family, String file) async {
  final bytes = File('assets/fonts/$file').readAsBytesSync();
  await (FontLoader(
    family,
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Nunito', 'Nunito-Variable.ttf');
    await _loadFont('Dancing Script', 'DancingScript-Variable.ttf');
    _image = await createTestImage(width: 400, height: 200, cache: false);
  });

  group('the announcement card', () {
    testWidgets('says each occasion in English', (tester) async {
      for (final (news, headline, lines) in [
        (
          _missing,
          'MISSING',
          ['Missing since Dec 3, 2026', 'Last seen around Condesa'],
        ),
        (
          _found,
          'FOUND!',
          [
            'Missing Dec 3, 2026,\nfound Dec 12, 2026',
            'Home again after 9 days',
          ],
        ),
        (_birthday, 'Happy birthday!', ['3 years old today']),
        (_sterilised, 'Spayed', ['Spayed in October 2026']),
        (_vaccinated, 'Vaccinated', ['Vaccinated Dec 20, 2026']),
        (
          _memory,
          'In loving memory',
          ['Around 2019 – 2026', 'Known and loved since March 2025'],
        ),
      ]) {
        await _pumpCard(
          tester,
          news,
          details: {ShareDetail.description, ShareDetail.neighbourhood},
        );
        expect(find.text(headline), findsOneWidget);
        for (final line in lines) {
          expect(find.text(line), findsOneWidget, reason: headline);
        }
        expect(_words(tester), isNot(contains('PRIVATE')));
        expect(_words(tester), contains('straycats.love'));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('speaks Spanish in the cat\'s gender', (tester) async {
      for (final (sex, headline, seen) in [
        (CatSex.female, 'PERDIDA', '¿La has visto? Ana'),
        (CatSex.male, 'PERDIDO', '¿Lo has visto? Ana'),
        (null, 'SE BUSCA', '¿Has visto a este gato? Ana'),
      ]) {
        await _pumpCard(
          tester,
          _missing,
          data: _data(sex: sex),
          locale: 'es',
          contact: 'Ana',
        );
        expect(find.text(headline), findsOneWidget);
        expect(find.text(seen), findsOneWidget);
        expect(find.text('Se perdió el 3 dic 2026'), findsOneWidget);
      }
      await _pumpCard(tester, _found, locale: 'es');
      expect(find.text('¡APARECIÓ!'), findsOneWidget);
      expect(find.text('De vuelta en casa después de 9 días'), findsOneWidget);
      await _pumpCard(tester, _vaccinated, locale: 'es');
      expect(find.text('Vacunada el 20 dic 2026'), findsOneWidget);
    });

    testWidgets('asks neutrally when the sex is not known', (tester) async {
      await _pumpCard(tester, _missing, data: _data(sex: null), contact: 'Ana');
      expect(find.text('MISSING'), findsOneWidget);
      expect(find.text('Seen this cat? Ana'), findsOneWidget);
    });

    testWidgets('manages with no name and with a long one', (tester) async {
      await _pumpCard(tester, _missing, data: _data(name: ''));
      expect(find.text('A cat with no name yet'), findsOneWidget);
      final long = 'Sir Bartholomew Whiskerton ' * 3;
      await _pumpCard(tester, _missing, data: _data(name: long));
      expect(find.text(long.trim()), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('says when a birthday is near', (tester) async {
      for (final (away, line) in [
        (3, 'Turns 3 on Jan 1, 2027'),
        (-3, 'Turned 3 on Jan 1, 2027'),
      ]) {
        await _pumpCard(
          tester,
          Announcement(
            AnnouncementKind.birthday,
            event: _birthday.event,
            birthday: DateTime(2027, 1, 1),
            age: 3,
            daysAway: away,
          ),
        );
        expect(find.text(line), findsOneWidget);
      }
    });

    testWidgets('counts the same day and a single one', (tester) async {
      for (final (days, line) in [
        (0, 'Home again the same day'),
        (1, 'Home again after 1 day'),
      ]) {
        await _pumpCard(
          tester,
          Announcement(
            AnnouncementKind.found,
            event: _found.event,
            missing: _missingEvent,
            days: days,
          ),
        );
        expect(find.text(line), findsOneWidget);
      }
    });

    testWidgets('keeps a memory gentle', (tester) async {
      await _pumpCard(
        tester,
        Announcement(AnnouncementKind.memory, event: _memory.event),
        details: ShareDetail.values.toSet(),
      );
      expect(find.text('Passed away Sep 16, 2026'), findsOneWidget);
      final words = _words(tester);
      for (final never in ['!', 'Roma Norte', 'Vaccinated', 'Known since']) {
        expect(words, isNot(contains(never)));
      }
    });

    testWidgets('does not repeat the news in the health row', (tester) async {
      await _pumpCard(tester, _sterilised, details: {ShareDetail.health});
      expect('Spayed'.allMatches(_words(tester)), hasLength(2));
      expect(find.textContaining('Vaccinated, Had a check-up'), findsOneWidget);
      await _pumpCard(tester, _vaccinated, details: {ShareDetail.health});
      expect(find.textContaining('Spayed, Had a check-up'), findsOneWidget);
    });

    testWidgets('has the contact only on a missing card', (tester) async {
      for (final news in _all) {
        await _pumpCard(tester, news, contact: 'Ana 5512');
        expect(
          _words(tester).contains('Ana 5512'),
          news.kind == AnnouncementKind.missing,
        );
      }
      await _pumpCard(tester, _missing, contact: '   ');
      expect(find.byKey(const ValueKey('card-contact')), findsNothing);
    });

    testWidgets('leaves the photo its share with everything on', (
      tester,
    ) async {
      for (final locale in ['en', 'es']) {
        for (final news in _all) {
          await _pumpCard(
            tester,
            news,
            locale: locale,
            details: ShareDetail.values.toSet(),
            contact: 'Ana, 55 1234 5678',
            message:
                'She is very shy, please do not chase her. She likes tuna.',
          );
          expect(
            _photoShare(tester),
            greaterThanOrEqualTo(0.39),
            reason: '$locale ${news.kind}',
          );
          expect(tester.takeException(), isNull);
        }
        // The longest of everything.
        await _pumpCard(
          tester,
          _missing,
          locale: locale,
          details: ShareDetail.values.toSet(),
          contact: 'w' * maxContactLength,
          message: 'w' * maxShareMessageLength,
        );
        expect(_photoShare(tester), greaterThanOrEqualTo(0.3), reason: locale);
        expect(
          tester.getRect(find.textContaining('straycats.love')).bottom,
          lessThan(shareCardSize.height),
        );
        expect(tester.takeException(), isNull);
      }
    });

    test('has banners that can be read', () {
      for (final kind in AnnouncementKind.values) {
        final (bg, fg) = bannerColors(kind);
        final a = bg.computeLuminance() + 0.05;
        final b = fg.computeLuminance() + 0.05;
        expect(
          a > b ? a / b : b / a,
          greaterThanOrEqualTo(4.5),
          reason: '$kind',
        );
      }
    });

    test('sends the news and the link, nothing else', () async {
      final en = await AppLocalizations.delegate.load(const Locale('en'));
      final es = await AppLocalizations.delegate.load(const Locale('es'));
      String say(AppLocalizations l10n, AnnouncementKind kind, CatSex? sex) =>
          announcementMessage(
            l10n,
            kind,
            'Lucia',
            sex,
          ).split(' StrayCats').first;
      expect(
        [for (final k in AnnouncementKind.values) say(en, k, CatSex.female)],
        [
          'Lucia is missing. Please look out for her.',
          'Lucia is home again!',
          'Happy birthday, Lucia!',
          'Lucia has been spayed.',
          'Lucia has been vaccinated.',
          'In loving memory of Lucia.',
        ],
      );
      expect(
        [for (final k in AnnouncementKind.values) say(es, k, CatSex.female)],
        [
          'Lucia se ha perdido. Si la ves, avisa, por favor.',
          '¡Lucia ya está en casa!',
          '¡Feliz cumpleaños, Lucia!',
          'Lucia ya está esterilizada.',
          'Lucia ya está vacunada.',
          'En memoria de Lucia.',
        ],
      );
      expect(
        say(en, AnnouncementKind.missing, null),
        'Lucia is missing. Please look out for this cat.',
      );
      expect(
        announcementMessage(en, AnnouncementKind.missing, '', CatSex.male),
        'A cat is missing. Please look out for him. StrayCats: making it '
        'easier to care for cats, by sharing their stories. '
        'https://straycats.love',
      );
      for (final k in AnnouncementKind.values) {
        for (final sex in [null, ...CatSex.values]) {
          expect(
            announcementMessage(es, k, '', sex),
            endsWith('https://straycats.love/es/'),
          );
          expect(
            announcementMessage(en, k, '', sex),
            isNot(matches(RegExp(r'\b(it|It)\b.*StrayCats:'))),
          );
        }
      }
    });
  });

  group('the screen', () {
    testWidgets('has no choices with nothing to announce', (tester) async {
      await _pumpPage(tester, data: _data(news: const []));
      expect(find.byType(ChoiceChip), findsNothing);
      expect(_card(tester).news, isNull);
    });

    testWidgets('opens on what is happening, or what is asked', (tester) async {
      await _pumpPage(tester);
      expect(_card(tester).news, same(_missing));
      final recent = Announcement(
        AnnouncementKind.found,
        event: _found.event,
        current: true,
      );
      await _pumpPage(tester, data: _data(news: [recent, _sterilised]));
      expect(_card(tester).news, same(recent));
      await _pumpPage(tester, data: _data(news: [_found, _memory]));
      expect(_card(tester).news, isNull);
      await _pumpPage(tester, occasion: AnnouncementKind.vaccinated);
      expect(_card(tester).news, same(_vaccinated));
      await _pumpPage(
        tester,
        data: _data(news: [_sterilised]),
        occasion: AnnouncementKind.vaccinated,
      );
      expect(_card(tester).news, isNull);
    });

    testWidgets('starts each announcement from its own ticks', (tester) async {
      final choices = _UntouchedChoices();
      await _pumpPage(tester, choices: choices);
      expect(_ticked(tester, 'Description'), isTrue);
      expect(_ticked(tester, 'Neighbourhood'), isTrue);
      expect(_ticked(tester, 'Known since'), isFalse);
      expect(_ticked(tester, 'Health and care'), isFalse);
      await _tap(tester, find.text('Neighbourhood'));
      expect(_words(tester), isNot(contains('Condesa')));
      await _tap(tester, find.text('Health and care'));

      await _tap(tester, _chip('found'));
      expect(_ticked(tester, 'Neighbourhood'), isFalse);
      expect(_ticked(tester, 'Health and care'), isFalse);
      expect(_ticked(tester, 'Known since'), isFalse);

      // The everyday card has what was remembered.
      await _tap(tester, _chip('everyday'));
      expect(_ticked(tester, 'Description'), isFalse);
      expect(_ticked(tester, 'Neighbourhood'), isFalse);
      expect(_ticked(tester, 'Known since'), isTrue);
      expect(_card(tester).news, isNull);
      expect(choices.saves, 0);
    });

    testWidgets('offers a memory only its looks and words', (tester) async {
      await _pumpPage(tester, data: _data(news: [_memory]));
      await _tap(tester, _chip('memory'));
      expect(find.byType(CheckboxListTile), findsNWidgets(2));
      expect(_contactField, findsNothing);
    });

    testWidgets('keeps the words and contact while switching', (tester) async {
      final sharer = _FakeSharer();
      final choices = FakeShareChoicesRepository();
      await _pumpPage(tester, sharer: sharer, choices: choices);
      final field = tester.widget<TextField>(_contactField);
      expect(field.controller!.text, isEmpty);
      expect(field.maxLength, maxContactLength);
      expect(
        find.text('Anyone who sees the card will see this'),
        findsOneWidget,
      );
      await tester.enterText(_contactField, 'Ana 5512');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(_words(tester), contains('Seen her? Ana 5512'));
      await _tap(tester, find.text('A few words from you'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Your message'),
        'Come home',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      await _tap(tester, _chip('found'));
      expect(_contactField, findsNothing);
      expect(_words(tester), isNot(contains('Ana 5512')));
      expect(_words(tester), contains('Come home'));
      await _tap(tester, _chip('missing'));
      expect(_words(tester), contains('Seen her? Ana 5512'));

      await _tap(tester, find.byType(FilledButton));
      expect(sharer.texts.single, startsWith('Lucia is missing.'));
      expect(sharer.texts.single, isNot(contains('Ana')));
      expect(sharer.texts.single, isNot(contains('Condesa')));
      expect(choices.ticked, defaultShareDetails);

      // Never kept.
      await _pumpPage(tester, choices: choices);
      expect(tester.widget<TextField>(_contactField).controller!.text, isEmpty);
    });

    testWidgets('keeps the everyday message for the everyday card', (
      tester,
    ) async {
      final sharer = _FakeSharer();
      await _pumpPage(tester, sharer: sharer);
      await _tap(tester, _chip('everyday'));
      await _tap(tester, find.byType(FilledButton));
      expect(sharer.texts.single, startsWith('Meet Lucia, a cat I know.'));
    });

    testWidgets('fits a Pixel 9 without scrolling', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 50, bottom: 24);
      for (final locale in ['en', 'es']) {
        for (final occasion in [AnnouncementKind.missing, null]) {
          await _pumpPage(
            tester,
            locale: locale,
            data: _data(news: [if (occasion != null) _missing, _vaccinated]),
          );
          await tester.pumpAndSettle();
          final page = tester.state<ScrollableState>(
            find
                .byWidgetPredicate(
                  (w) =>
                      w is Scrollable && w.axisDirection == AxisDirection.down,
                )
                .first,
          );
          expect(page.position.maxScrollExtent, 0, reason: '$locale $occasion');
          expect(
            tester.getRect(find.byType(ShareCard)).height,
            greaterThanOrEqualTo(220),
          );
        }
      }
    });

    testWidgets('fits a small phone, large text and the keyboard', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await _pumpPage(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_contactField);
      await tester.pumpAndSettle();
      await tester.tap(_contactField);
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      await tester.enterText(_contactField, 'Ana 5512');
      await tester.pumpAndSettle();
      expect(tester.getRect(_contactField).bottom, lessThanOrEqualTo(360));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('after adding to the story', () {
    Future<void> addEntry(
      WidgetTester tester,
      String choice, {
      List<LifeEvent> events = const [],
      String? kind,
    }) async {
      final repo = FakeCatRepository([
        cat('1', 'Ninja', [
          DateTime(2025, 3, 2).millisecondsSinceEpoch,
        ]).copyWith(events: events),
      ]);
      await pumpApp(tester, cats: repo);
      await tester.pump();
      await tester.tap(find.text('Ninja'));
      await tester.pumpAndSettle();
      await tester.tap(addToStoryButton);
      await tester.pumpAndSettle();
      await _tap(
        tester,
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(choice),
        ),
      );
      if (kind != null) await _tap(tester, find.text(kind));
      await _tap(tester, find.text('Save'));
      if (find.text('Wonderful').evaluate().isNotEmpty) {
        await _tap(tester, find.text('Wonderful'));
      }
    }

    testWidgets('offers to share the news', (tester) async {
      for (final (choice, kind, news) in [
        ('Went missing', null, AnnouncementKind.missing),
        ('Found', null, AnnouncementKind.found),
        ('Health', 'Vaccination', AnnouncementKind.vaccinated),
      ]) {
        await addEntry(tester, choice, kind: kind);
        expect(find.text('Added to the story'), findsOneWidget, reason: choice);
        final bar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(bar.persist, isFalse);
        expect(
          tester.getRect(find.byType(SnackBar)).top,
          lessThan(tester.getRect(addToStoryButton).top),
        );
        expect(find.byType(ShareCardPage), findsNothing);
        await tester.tap(find.text('Share this news'));
        await tester.pumpAndSettle();
        expect(_card(tester).news!.kind, news, reason: choice);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('offers it after "Found?" too', (tester) async {
      final met = DateTime(2025, 3, 2);
      final repo = FakeCatRepository([
        cat('1', 'Ninja', [met.millisecondsSinceEpoch]).copyWith(
          events: [
            _ev(LifeEventType.missing, const PartialDate.day(2025, 2, 20)),
          ],
        ),
      ]);
      await pumpApp(tester, cats: repo);
      await tester.pump();
      await tester.tap(find.text('Ninja'));
      await tester.pumpAndSettle();
      await _tap(tester, find.textContaining('Found?'));
      expect(find.byType(SnackBar), findsNothing);
      await _tap(tester, find.text('Wonderful'));
      await tester.tap(find.text('Share this news'));
      await tester.pumpAndSettle();
      expect(_card(tester).news!.kind, AnnouncementKind.found);
      expect(_card(tester).news!.days, 10);
    });

    testWidgets('found the day it went missing', (tester) async {
      final today = DateTime.now();
      await addEntry(
        tester,
        'Found',
        events: [
          LifeEvent(
            id: 'gone',
            type: LifeEventType.missing,
            on: PartialDate.day(today.year, today.month, today.day),
            createdAt: today,
          ),
        ],
      );
      final cards = tester
          .widgetList<StoryEventCard>(find.byType(StoryEventCard))
          .map((c) => c.event.type);
      expect(cards, [LifeEventType.found, LifeEventType.missing]);
      await tester.tap(find.text('Share this news'));
      await tester.pumpAndSettle();
      expect(_card(tester).news!.kind, AnnouncementKind.found);
      expect(_card(tester).news!.days, 0);
    });

    testWidgets('goes away by itself', (tester) async {
      await addEntry(tester, 'Went missing');
      // Long enough to read and reach.
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(SnackBar), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('can be read in both themes', (tester) async {
      for (final theme in [lightTheme(), darkTheme()]) {
        final scheme = theme.colorScheme;
        final a = scheme.inversePrimary.computeLuminance() + 0.05;
        final b = scheme.inverseSurface.computeLuminance() + 0.05;
        expect(a > b ? a / b : b / a, greaterThanOrEqualTo(4.5));
      }
    });

    testWidgets('offers nothing for other entries', (tester) async {
      await addEntry(tester, 'Passed away');
      expect(find.byType(SnackBar), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await addEntry(tester, 'Health', kind: 'Check-up');
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('offers nothing the card cannot announce', (tester) async {
      await addEntry(
        tester,
        'Went missing',
        events: [_ev(LifeEventType.died, const PartialDate.day(2026, 1, 1))],
      );
      expect(find.byType(SnackBar), findsNothing);
    });
  });
}
