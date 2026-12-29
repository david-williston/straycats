import 'package:flutter_test/flutter_test.dart';
import 'package:straycats/src/features/cats/domain/cat.dart';
import 'package:straycats/src/features/cats/domain/encounter.dart';
import 'package:straycats/src/features/cats/domain/life_event.dart';
import 'package:straycats/src/features/cats/domain/partial_date.dart';
import 'package:straycats/src/features/places/domain/coarse_area.dart';
import 'package:straycats/src/features/places/domain/place.dart';
import 'package:straycats/src/features/share/domain/announcement.dart';

final _now = DateTime(2026, 12, 29);

Place _place(String name) =>
    Place(area: CoarseArea.fromGeohash('9g3qrj'), neighbourhood: name);

LifeEvent _ev(
  LifeEventType type,
  PartialDate on, {
  String? id,
  HealthKind? kind,
  Place? place,
}) => LifeEvent(
  id: id ?? '${type.name}-${on.stored}',
  type: type,
  on: on,
  kind: kind,
  place: place,
);

PartialDate _day(int y, int m, int d) => PartialDate.day(y, m, d);

Cat _cat(List<LifeEvent> events, {List<(DateTime, String?)>? met}) => Cat(
  id: '1',
  name: 'Lucia',
  events: events,
  encounters: [
    for (final (time, hood) in met ?? [(DateTime(2025, 3, 2), 'Roma Norte')])
      Encounter(
        id: '${time.millisecondsSinceEpoch}',
        photoId: 'p',
        time: time,
        place: hood == null ? null : _place(hood),
      ),
  ],
);

List<AnnouncementKind> _kinds(List<LifeEvent> events, {DateTime? now}) => [
  for (final a in announcementsFor(_cat(events), now: now ?? _now)) a.kind,
];

Announcement _one(
  List<LifeEvent> events,
  AnnouncementKind kind, {
  DateTime? now,
}) => announcementsFor(
  _cat(events),
  now: now ?? _now,
).singleWhere((a) => a.kind == kind);

void main() {
  test('a cat with no story has nothing to announce', () {
    expect(_kinds([]), isEmpty);
  });

  group('missing', () {
    test('is offered and current while the cat is missing', () {
      final news = _one([
        _ev(LifeEventType.missing, _day(2026, 12, 3)),
      ], AnnouncementKind.missing);
      expect(news.current, isTrue);
      expect(news.event.on, _day(2026, 12, 3));
      expect(news.place, 'Roma Norte');
    });

    test('takes the entry place first, else the latest encounter', () {
      expect(
        _one([
          _ev(
            LifeEventType.missing,
            _day(2026, 12, 3),
            place: _place('Condesa'),
          ),
        ], AnnouncementKind.missing).place,
        'Condesa',
      );
      final cat = _cat(
        [_ev(LifeEventType.missing, _day(2026, 12, 3))],
        met: [(DateTime(2025, 3, 2), 'Old'), (DateTime(2026, 3, 2), 'New')],
      );
      expect(announcementsFor(cat, now: _now).single.place, 'New');
      final nowhere = _cat(
        [_ev(LifeEventType.missing, _day(2026, 12, 3))],
        met: [(DateTime(2025, 3, 2), null)],
      );
      expect(announcementsFor(nowhere, now: _now).single.place, isNull);
    });

    test('ends when found, and a future entry counts for nothing', () {
      expect(
        _kinds([
          _ev(LifeEventType.missing, _day(2026, 12, 3)),
          _ev(LifeEventType.found, _day(2026, 12, 9)),
        ]),
        [AnnouncementKind.found],
      );
      expect(_kinds([_ev(LifeEventType.missing, _day(2027, 1, 3))]), isEmpty);
      expect(
        _kinds([
          _ev(LifeEventType.missing, _day(2026, 12, 3)),
          _ev(LifeEventType.found, _day(2027, 1, 9)),
        ]),
        [AnnouncementKind.missing],
      );
    });
  });

  group('found', () {
    test('is current for thirty days, offered afterwards', () {
      final events = [
        _ev(LifeEventType.missing, _day(2026, 9, 1)),
        _ev(LifeEventType.found, _day(2026, 9, 3)),
      ];
      final soon = _one(
        events,
        AnnouncementKind.found,
        now: DateTime(2026, 9, 20),
      );
      expect(soon.current, isTrue);
      expect(soon.days, 2);
      expect(soon.missing!.on, _day(2026, 9, 1));
      expect(_one(events, AnnouncementKind.found).current, isFalse);
    });

    test('pairs with the latest missing before it', () {
      final news = _one([
        _ev(LifeEventType.missing, _day(2025, 1, 1)),
        _ev(LifeEventType.found, _day(2025, 1, 5)),
        _ev(LifeEventType.missing, _day(2026, 12, 1)),
        _ev(LifeEventType.found, _day(2026, 12, 1)),
      ], AnnouncementKind.found);
      expect(news.days, 0);
      expect(news.missing!.on, _day(2026, 12, 1));
    });

    test('has no day count unless both days are exact', () {
      for (final on in [
        const PartialDate.month(2026, 11),
        const PartialDate.year(2026, around: true),
      ]) {
        final news = _one([
          _ev(LifeEventType.missing, on),
          _ev(LifeEventType.found, _day(2026, 12, 9)),
        ], AnnouncementKind.found);
        expect(news.days, isNull);
        expect(news.missing!.on, on);
      }
      final alone = _one([
        _ev(LifeEventType.found, _day(2026, 12, 9)),
      ], AnnouncementKind.found);
      expect(alone.missing, isNull);
      expect(alone.days, isNull);
    });

    test('counts calendar days across clock changes', () {
      for (final (from, to, days) in [
        (_day(2026, 3, 1), _day(2026, 4, 10), 40),
        (_day(2026, 10, 1), _day(2026, 11, 10), 40),
      ]) {
        final news = _one([
          _ev(LifeEventType.missing, from),
          _ev(LifeEventType.found, to),
        ], AnnouncementKind.found);
        expect(news.days, days);
      }
    });
  });

  group('birthday', () {
    Announcement? birthday(PartialDate born, DateTime now) => announcementsFor(
      _cat([_ev(LifeEventType.born, born)]),
      now: now,
    ).where((a) => a.kind == AnnouncementKind.birthday).firstOrNull;

    test('runs from a week before to a week after', () {
      for (final (today, away) in [(3, 7), (10, 0), (17, -7)]) {
        final news = birthday(_day(2023, 6, 10), DateTime(2026, 6, today))!;
        expect(news.daysAway, away);
        expect(news.age, 3);
        expect(news.current, isFalse);
      }
      expect(birthday(_day(2023, 6, 10), DateTime(2026, 6, 2)), isNull);
      expect(birthday(_day(2023, 6, 10), DateTime(2026, 6, 18)), isNull);
    });

    test('crosses the new year both ways', () {
      final ahead = birthday(_day(2023, 1, 2), DateTime(2026, 12, 29))!;
      expect((ahead.daysAway, ahead.age), (4, 4));
      expect(ahead.birthday, DateTime(2027, 1, 2));
      final behind = birthday(_day(2023, 12, 30), DateTime(2027, 1, 3))!;
      expect((behind.daysAway, behind.age), (-4, 3));
    });

    test('29 February falls on the 28th in other years', () {
      final plain = birthday(_day(2024, 2, 29), DateTime(2026, 2, 28))!;
      expect((plain.daysAway, plain.age), (0, 2));
      final leap = birthday(_day(2024, 2, 29), DateTime(2028, 2, 29))!;
      expect((leap.daysAway, leap.age), (0, 4));
    });

    test('needs an exact day and a year of life', () {
      final now = DateTime(2026, 6, 10);
      expect(birthday(const PartialDate.month(2023, 6), now), isNull);
      expect(birthday(const PartialDate.year(2023), now), isNull);
      expect(birthday(_day(2026, 6, 8), now), isNull);
      expect(birthday(_day(2025, 6, 17), now)!.age, 1);
    });

    test('is not offered for a missing cat or one that has passed away', () {
      final born = _ev(LifeEventType.born, _day(2023, 12, 29));
      for (final other in [LifeEventType.missing, LifeEventType.died]) {
        expect(
          _kinds([born, _ev(other, _day(2026, 12, 1))]),
          isNot(contains(AnnouncementKind.birthday)),
        );
      }
    });
  });

  test('sterilised, and only the latest vaccination', () {
    final events = [
      _ev(LifeEventType.sterilised, const PartialDate.year(2025)),
      _ev(LifeEventType.health, _day(2025, 2, 1), kind: HealthKind.vaccination),
      _ev(LifeEventType.health, _day(2026, 2, 1), kind: HealthKind.vaccination),
      _ev(LifeEventType.health, _day(2026, 3, 1), kind: HealthKind.checkup),
      _ev(LifeEventType.health, _day(2027, 1, 1), kind: HealthKind.vaccination),
    ];
    expect(_kinds(events), [
      AnnouncementKind.sterilised,
      AnnouncementKind.vaccinated,
    ]);
    expect(
      _one(events, AnnouncementKind.vaccinated).event.on,
      _day(2026, 2, 1),
    );
  });

  group('passed away', () {
    test('offers only the memory, with the birth and first meeting', () {
      final events = [
        _ev(LifeEventType.born, _day(2019, 12, 29)),
        _ev(LifeEventType.sterilised, const PartialDate.year(2025)),
        _ev(LifeEventType.missing, _day(2026, 1, 1)),
        _ev(LifeEventType.found, _day(2026, 1, 2)),
        _ev(
          LifeEventType.health,
          _day(2026, 2, 1),
          kind: HealthKind.vaccination,
        ),
        _ev(LifeEventType.died, _day(2026, 9, 16)),
      ];
      expect(_kinds(events), [AnnouncementKind.memory]);
      final news = _one(events, AnnouncementKind.memory);
      expect(news.current, isFalse);
      expect(news.born!.on, _day(2019, 12, 29));
      expect(news.knownSince, DateTime(2025, 3, 2));
    });
  });

  group('conflicting entries', () {
    test('are not announced', () {
      expect(
        _kinds([
          _ev(LifeEventType.sterilised, const PartialDate.year(2024)),
          _ev(LifeEventType.sterilised, const PartialDate.year(2025)),
        ]),
        isEmpty,
      );
      expect(
        _kinds([
          _ev(LifeEventType.born, _day(2023, 12, 29)),
          _ev(LifeEventType.born, _day(2022, 12, 29)),
        ]),
        isEmpty,
      );
      expect(
        _kinds([
          _ev(LifeEventType.died, _day(2025, 1, 1)),
          _ev(LifeEventType.died, _day(2026, 1, 1)),
        ]),
        isEmpty,
      );
      expect(
        _kinds([
          _ev(LifeEventType.died, _day(2025, 1, 1)),
          _ev(LifeEventType.found, _day(2026, 1, 1)),
        ]),
        isEmpty,
      );
    });

    test('a doubtful birth is left out of the memory', () {
      final news = _one([
        _ev(LifeEventType.born, _day(2019, 1, 1)),
        _ev(LifeEventType.born, _day(2020, 1, 1)),
        _ev(LifeEventType.died, _day(2026, 9, 16)),
      ], AnnouncementKind.memory);
      expect(news.born, isNull);
    });
  });
}
