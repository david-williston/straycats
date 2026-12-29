import 'package:flutter/foundation.dart';

import '../../cats/domain/cat.dart';
import '../../cats/domain/life.dart';
import '../../cats/domain/life_event.dart';
import '../../cats/domain/partial_date.dart';

/// The news a share card can announce, in the order they are offered.
enum AnnouncementKind {
  missing,
  found,
  birthday,
  sterilised,
  vaccinated,
  memory,
}

/// How many days before and after a birthday it can be announced.
const birthdayWindowDays = 7;

/// One thing a cat's story has to announce, with the entries and dates its
/// card is written from. The entries' notes are private and never shown.
@immutable
class Announcement {
  const Announcement(
    this.kind, {
    required this.event,
    this.missing,
    this.born,
    this.place,
    this.days,
    this.birthday,
    this.age,
    this.daysAway,
    this.knownSince,
    this.current = false,
  });

  final AnnouncementKind kind;

  /// The entry it is about: the missing, found, birth, sterilisation,
  /// vaccination or death.
  final LifeEvent event;

  /// For [AnnouncementKind.found]: when the cat went missing, if recorded.
  final LifeEvent? missing;

  /// For [AnnouncementKind.memory]: the birth, when recorded and agreed.
  final LifeEvent? born;

  /// For [AnnouncementKind.missing]: the neighbourhood's name where the cat
  /// was last seen. Never a point or an area.
  final String? place;

  /// For [AnnouncementKind.found]: days from going missing to being found,
  /// only when both days are known.
  final int? days;

  /// For [AnnouncementKind.birthday]: the anniversary, the age it marks, and
  /// how many days from today it is (negative once past).
  final DateTime? birthday;
  final int? age;
  final int? daysAway;

  /// For [AnnouncementKind.memory]: when the cat was first met.
  final DateTime? knownSince;

  /// Whether this is what is happening now, so the share screen opens on it.
  final bool current;
}

/// Whole calendar days from [from] to [to], whatever the clocks did between.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// The anniversary of [born] (an exact day) in [year]; 29 February falls on
/// the 28th in other years.
DateTime _anniversary(PartialDate born, int year) {
  final last = DateTime(year, born.month! + 1, 0).day;
  return DateTime(year, born.month!, born.day! > last ? last : born.day!);
}

/// What can be announced about [cat] on [now]. Entries dated in the future
/// count for nothing, and nothing is built on entries that conflict (except
/// that missing follows the derived state). For a cat that has passed away
/// only its memory is offered.
List<Announcement> announcementsFor(Cat cat, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final past = cat.events.where((e) => !e.on.isInFuture(today));
  final life = lifeOf(past, [
    for (final e in cat.encounters) e.time,
  ], now: today);
  final seenIn = cat.history
      .map((e) => e.place?.neighbourhood)
      .nonNulls
      .firstOrNull;

  /// The latest entry of [type], unless it conflicts with another.
  LifeEvent? agreed(LifeEventType type) {
    final latest = life.latestOf(type);
    return latest == null || life.inConflict(latest) ? null : latest;
  }

  if (life.state == LifeState.remembered) {
    final died = agreed(LifeEventType.died);
    return [
      if (died != null)
        Announcement(
          AnnouncementKind.memory,
          event: died,
          born: agreed(LifeEventType.born),
          knownSince: cat.firstMet,
        ),
    ];
  }

  Announcement? missing;
  if (life.state == LifeState.missing) {
    final event = life.stateEvent!;
    missing = Announcement(
      AnnouncementKind.missing,
      event: event,
      place: event.place?.neighbourhood ?? seenIn,
      current: true,
    );
  }

  Announcement? found;
  final turns = [
    for (final e in life.events)
      if (e.type == LifeEventType.missing || e.type == LifeEventType.found) e,
  ];
  if (turns.lastOrNull case final event?
      when event.type == LifeEventType.found && !life.inConflict(event)) {
    final gone = turns.where((e) => e.type == LifeEventType.missing).lastOrNull;
    final exact =
        gone != null &&
        gone.on.precision == DatePrecision.day &&
        event.on.precision == DatePrecision.day;
    final days = exact ? _daysBetween(gone.on.start, event.on.start) : null;
    found = Announcement(
      AnnouncementKind.found,
      event: event,
      missing: gone,
      days: days != null && days >= 0 ? days : null,
      current: life.state == LifeState.found,
    );
  }

  Announcement? birthday;
  final born = agreed(LifeEventType.born);
  if (life.state != LifeState.missing &&
      born != null &&
      born.on.precision == DatePrecision.day) {
    for (final year in [today.year - 1, today.year, today.year + 1]) {
      final day = _anniversary(born.on, year);
      final away = _daysBetween(today, day);
      final age = year - born.on.year;
      if (away.abs() <= birthdayWindowDays && age >= 1) {
        birthday = Announcement(
          AnnouncementKind.birthday,
          event: born,
          birthday: day,
          age: age,
          daysAway: away,
        );
      }
    }
  }

  final sterilised = agreed(LifeEventType.sterilised);
  final vaccination = life.events
      .where(
        (e) =>
            e.type == LifeEventType.health && e.kind == HealthKind.vaccination,
      )
      .lastOrNull;

  return [
    ?missing,
    ?found,
    ?birthday,
    if (sterilised != null)
      Announcement(AnnouncementKind.sterilised, event: sterilised),
    if (vaccination != null)
      Announcement(AnnouncementKind.vaccinated, event: vaccination),
  ];
}
