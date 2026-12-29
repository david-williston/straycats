import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/life_labels.dart';
import '../../cats/domain/cat_traits.dart';
import '../../cats/domain/life_event.dart';
import '../../cats/domain/partial_date.dart';
import '../domain/announcement.dart';

String _gender(CatSex? sex) => sex?.name ?? 'other';

/// The banner's background and the colour of the words on it: at least 4.5:1,
/// and never the only sign of the occasion, which the headline says.
(Color, Color) bannerColors(AnnouncementKind kind) {
  const light = Color(0xFFFBF6EF);
  const teal = Color(0xFF0F6E56);
  return switch (kind) {
    AnnouncementKind.missing => (const Color(0xFFA32D2D), light),
    AnnouncementKind.found => (const Color(0xFF3B6D11), light),
    AnnouncementKind.birthday => (
      const Color(0xFFF2A45A),
      const Color(0xFF2B211B),
    ),
    AnnouncementKind.sterilised || AnnouncementKind.vaccinated => (teal, light),
    AnnouncementKind.memory => (const Color(0xFF444444), light),
  };
}

/// The name of an announcement among the share screen's choices.
String occasionName(
  AppLocalizations l10n,
  AnnouncementKind kind,
  CatSex? sex,
) => switch (kind) {
  AnnouncementKind.missing => l10n.occasionMissing,
  AnnouncementKind.found => l10n.occasionFound,
  AnnouncementKind.birthday => l10n.occasionBirthday,
  AnnouncementKind.sterilised => lifeTypeName(
    l10n,
    LifeEventType.sterilised,
    sex: sex,
  ),
  AnnouncementKind.vaccinated => l10n.occasionVaccinated,
  AnnouncementKind.memory => l10n.announceMemory,
};

/// The big words on the banner.
String announcementHeadline(
  AppLocalizations l10n,
  AnnouncementKind kind,
  CatSex? sex,
) => switch (kind) {
  AnnouncementKind.missing => l10n.announceMissing(_gender(sex)),
  AnnouncementKind.found => l10n.announceFound,
  AnnouncementKind.birthday => l10n.announceBirthday,
  AnnouncementKind.sterilised => occasionName(l10n, kind, sex),
  AnnouncementKind.vaccinated => l10n.shareCardVaccinated(_gender(sex)),
  AnnouncementKind.memory => l10n.announceMemory,
};

/// The main lines under the name, the first the largest, each date as exact
/// as it was given. With [showPlace], a missing cat's last-seen
/// neighbourhood is one of them.
List<String> announcementLines(
  AppLocalizations l10n,
  String locale,
  Announcement news,
  CatSex? sex, {
  bool showPlace = true,
}) {
  final on = news.event.on;
  String sentence() => lifeEventLabel(l10n, news.event, locale, sex: sex);
  switch (news.kind) {
    case AnnouncementKind.missing:
      return [
        sentence(),
        if (showPlace && news.place != null)
          l10n.shareCardLastSeen(news.place!),
      ];
    case AnnouncementKind.found:
      final gone = news.missing?.on;
      return [
        gone == null
            ? sentence()
            : l10n.announceFoundBoth(
                l10n.announceWentMissing(gone.kind, gone.format(locale)),
                l10n.announceThenFound(on.kind, on.format(locale)),
              ),
        if (news.days != null) l10n.announceHomeAfter(news.days!),
      ];
    case AnnouncementKind.birthday:
      final day = news.birthday!;
      final date = PartialDate.day(day.year, day.month, day.day).format(locale);
      return [
        switch (news.daysAway!) {
          0 => l10n.announceYearsToday(news.age!),
          > 0 => l10n.announceTurns(news.age!, date),
          _ => l10n.announceTurned(news.age!, date),
        },
      ];
    case AnnouncementKind.sterilised:
      return [sentence()];
    case AnnouncementKind.vaccinated:
      return [
        l10n.announceVaccinatedOn(
          on.kind,
          on.format(locale),
          l10n.announceVaccinatedWord(_gender(sex)),
        ),
      ];
    case AnnouncementKind.memory:
      final born = news.born?.on;
      String year(PartialDate d) =>
          d.around ? l10n.lifeRangeAround('${d.year}') : '${d.year}';
      final since = news.knownSince;
      String years(PartialDate born) {
        final text = l10n.lifeRememberedDates(year(born), year(on));
        // The line may start with "around".
        return text[0].toUpperCase() + text.substring(1);
      }

      return [
        born == null ? sentence() : years(born),
        if (since != null)
          l10n.announceLovedSince(
            _gender(sex),
            DateFormat.yMMMM(locale).format(since),
          ),
      ];
  }
}

/// "Seen her? …", the row that says how to reach the person sharing.
String announcementContact(
  AppLocalizations l10n,
  CatSex? sex,
  String contact,
) => l10n.announceSeen(_gender(sex), contact);

/// The words sent along with an announcement card: the news and where the
/// app is. No place, contact, note or date of birth.
String announcementMessage(
  AppLocalizations l10n,
  AnnouncementKind kind,
  String name,
  CatSex? sex,
) {
  final gender = _gender(sex);
  final subject = name.isEmpty ? l10n.shareNewsSubject(gender) : name;
  final news = switch (kind) {
    AnnouncementKind.missing => l10n.shareNewsMissing(subject, gender),
    AnnouncementKind.found => l10n.shareNewsFound(subject),
    AnnouncementKind.birthday =>
      name.isEmpty
          ? l10n.shareNewsBirthdayNoName
          : l10n.shareNewsBirthday(name),
    AnnouncementKind.sterilised => l10n.shareNewsSterilised(subject, gender),
    AnnouncementKind.vaccinated => l10n.shareNewsVaccinated(subject, gender),
    AnnouncementKind.memory =>
      name.isEmpty ? l10n.shareNewsMemoryNoName : l10n.shareNewsMemory(name),
  };
  return '$news ${l10n.shareNewsTail}';
}
