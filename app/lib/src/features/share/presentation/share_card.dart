import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/encounter_labels.dart';
import '../../../localization/life_labels.dart';
import '../../../theme/app_theme.dart';
import '../../cats/domain/cat_traits.dart';
import '../../cats/domain/encounter_details.dart';
import '../../cats/domain/life_event.dart';
import '../data/share_choices_repository.dart';
import '../domain/announcement.dart';
import 'announcement_text.dart';

/// The size of the card image, in pixels.
const shareCardSize = Size(1080, 1350);

/// One photo that can go on a card, with how the cat looked and what was done
/// for it then. Never the note.
class SharePhoto {
  const SharePhoto({
    required this.id,
    required this.file,
    required this.time,
    this.conditions = const [],
    this.care = const [],
  });

  /// The encounter's id.
  final String id;
  final File file;
  final DateTime time;
  final List<Condition> conditions;
  final List<Care> care;
}

/// What may go on a card, and nothing more: the photos, the person's name for
/// the cat, its looks, when it was first met, the name of the neighbourhood it
/// was last seen in (never a point or an area), whether it was sterilised,
/// vaccinated or checked over, and what its story has to announce. No counts
/// of sightings, no rankings.
class ShareCardData {
  const ShareCardData({
    required this.name,
    required this.photos,
    this.sex,
    this.hair,
    this.colour,
    this.knownSince,
    this.neighbourhood,
    this.sterilised = false,
    this.vaccinated = false,
    this.checkedUp = false,
    this.announcements = const [],
  });

  final String name;

  /// Newest first; never empty.
  final List<SharePhoto> photos;
  final CatSex? sex;
  final CatHair? hair;
  final CatColour? colour;
  final DateTime? knownSince;
  final String? neighbourhood;
  final bool sterilised;

  /// Whether the story has a vaccination, and a check-up. Its other health
  /// entries are not for sharing.
  final bool vaccinated;
  final bool checkedUp;

  /// The announcements the card can be made into.
  final List<Announcement> announcements;

  /// The words of the health and care row for [photo]; empty if there is
  /// nothing to say. What [news] already announces is not said again.
  List<String> healthOf(
    AppLocalizations l10n,
    SharePhoto photo, {
    AnnouncementKind? news,
  }) {
    final gender = sex?.name ?? 'other';
    return [
      if (vaccinated && news != AnnouncementKind.vaccinated)
        l10n.shareCardVaccinated(gender),
      if (sterilised && news != AnnouncementKind.sterilised)
        lifeTypeName(l10n, LifeEventType.sterilised, sex: sex),
      if (checkedUp) l10n.shareCardCheckedUp,
      for (final c in photo.conditions)
        // In the cat's gender on the card, which the app's label is not.
        c == Condition.healthy ? l10n.shareCardHealthy(gender) : c.label(l10n),
      for (final c in photo.care) c.label(l10n),
    ];
  }

  /// The details there is something to say about, for [photo] on the card
  /// that announces [news], or on the everyday card. A memory keeps to the
  /// looks.
  Set<ShareDetail> available(
    AppLocalizations l10n,
    SharePhoto photo, {
    Announcement? news,
  }) {
    final memory = news?.kind == AnnouncementKind.memory;
    final place = news?.kind == AnnouncementKind.missing
        ? news!.place
        : neighbourhood;
    return {
      if (catLooksSummary(l10n, sex, hair, colour) != null)
        ShareDetail.description,
      if (!memory) ...[
        if (knownSince != null) ShareDetail.knownSince,
        if (place != null) ShareDetail.neighbourhood,
        if (healthOf(l10n, photo, news: news?.kind).isNotEmpty)
          ShareDetail.health,
      ],
    };
  }
}

const _cream = CatColors.lightBackground;

/// The band of film behind the name, as on the cat's page.
const _film = Color(0xFF2C2C2C);

const _side = 56.0;
const _iconSize = 44.0;
const _iconGap = 18.0;

/// The width of a detail's words.
final _textWidth = shareCardSize.width - 2 * _side - _iconSize - _iconGap;

/// The height an announcement leaves to everything but the photo.
final _newsRoom = shareCardSize.height * 0.6;

/// The sizes of an announcement's words: the detail rows, the lines its
/// health row gets, the first and other news lines, and the smallest the
/// contact goes. Tried in order until the photo keeps its share of the card.
const _newsFits = [
  (rows: 40.0, health: 2, first: 46.0, other: 40.0, contact: 36.0),
  (rows: 37.0, health: 2, first: 46.0, other: 40.0, contact: 36.0),
  (rows: 34.0, health: 2, first: 46.0, other: 40.0, contact: 36.0),
  (rows: 34.0, health: 1, first: 46.0, other: 40.0, contact: 34.0),
  (rows: 31.0, health: 1, first: 42.0, other: 36.0, contact: 30.0),
];

/// The room for the words of the contact row, inside its border.
final _contactWidth = shareCardSize.width - 2 * _side - 2 * 24 - 4 * 2;

/// The shareable cat card, laid out at [shareCardSize] in the light site
/// colours whatever the app's theme and text size, in the app's current
/// language: the photo, filling all the height left over, the name, the
/// ticked details, and where the card comes from. With [news] it is an
/// announcement: the same card under a coloured banner, with the news above
/// the details. Draw it inside a `RepaintBoundary` to turn it into an image.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.data,
    required this.photo,
    required this.image,
    this.details = defaultShareDetails,
    this.message = '',
    this.alignment = Alignment.center,
    this.zoom = 1,
    this.frame,
    this.news,
    this.contact = '',
  });

  final ShareCardData data;
  final SharePhoto photo;

  /// The picture of [photo].
  final ImageProvider image;
  final Set<ShareDetail> details;

  /// The person's own words; no row when empty.
  final String message;

  /// Which part of the photo shows where it does not all fit.
  final Alignment alignment;

  /// How much bigger the photo is than it needs to be to cover its space;
  /// at least 1.
  final double zoom;

  /// Wraps the photo, given the size of its space on the card.
  final Widget Function(Size size, Widget child)? frame;

  /// What the card announces; null for the everyday card.
  final Announcement? news;

  /// How to reach the person sharing; only on a missing cat's card, and no
  /// row when empty.
  final String contact;

  static TextStyle _style(double size, FontWeight weight, Color color) =>
      TextStyle(
        fontFamily: 'Nunito',
        fontSize: size,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', weight.value.toDouble())],
        color: color,
        height: 1.2,
        decoration: TextDecoration.none,
      );

  static bool _fits(
    BuildContext context,
    String text,
    TextStyle style,
    double width, [
    int lines = 1,
  ]) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      locale: Localizations.localeOf(context),
      maxLines: lines,
    )..layout(maxWidth: width);
    final fits = !painter.didExceedMaxLines;
    painter.dispose();
    return fits;
  }

  /// [items] on [lines] lines at most, dropping whole ones from the end if
  /// they must.
  static String _onLines(
    BuildContext context,
    List<String> items,
    TextStyle style,
    int lines,
  ) {
    for (var n = items.length; n > 1; n--) {
      final text = '${items.take(n).join(', ')}${n < items.length ? ' …' : ''}';
      if (_fits(context, text, style, _textWidth, lines)) return text;
    }
    return items.length > 1 ? '${items.first} …' : items.first;
  }

  /// The name in handwriting, [size] big, smaller if it is long.
  Widget _name(BuildContext context, AppLocalizations l10n, double size) {
    final name = data.name.trim();
    if (name.isEmpty) {
      return Text(
        l10n.shareCardNoName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: _style(52, FontWeight.w600, _cream),
      );
    }
    var style = catNameStyle(lightTheme().colorScheme).copyWith(
      fontSize: size,
      color: _cream,
      height: 1.2,
      decoration: TextDecoration.none,
    );
    while (style.fontSize! > size * 72 / 110 &&
        !_fits(context, name, style, shareCardSize.width - 2 * _side)) {
      style = style.copyWith(fontSize: style.fontSize! - 2);
    }
    return Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: style,
    );
  }

  Widget _row(IconData icon, String text, TextStyle style, {int lines = 1}) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(
              icon,
              size: _iconSize,
              // Restrained in memory of a cat.
              color: news?.kind == AnnouncementKind.memory
                  ? CatColors.lightSecondary
                  : CatColors.lightAccent,
            ),
          ),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(
              text,
              maxLines: lines,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      );

  List<Widget> _rows(
    BuildContext context,
    AppLocalizations l10n, {
    double size = 40,
    int healthLines = 2,
  }) {
    final locale = Localizations.localeOf(context).toString();
    final shown = details.intersection(data.available(l10n, photo, news: news));
    // A missing cat's last-seen place is one of the news lines instead.
    if (news?.kind == AnnouncementKind.missing) {
      shown.remove(ShareDetail.neighbourhood);
    }
    final style = _style(size, FontWeight.w600, CatColors.lightContent);
    var words = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    var wordsStyle = _style(
      size,
      FontWeight.w600,
      CatColors.lightPrimary,
    ).copyWith(fontStyle: FontStyle.italic);
    if (words.isNotEmpty) {
      words = l10n.shareCardQuote(words);
      while (wordsStyle.fontSize! > math.min(34, size) &&
          !_fits(context, words, wordsStyle, _textWidth, 2)) {
        wordsStyle = wordsStyle.copyWith(fontSize: wordsStyle.fontSize! - 2);
      }
    }
    return [
      if (shown.contains(ShareDetail.description))
        _row(
          Icons.pets,
          catLooksSummary(l10n, data.sex, data.hair, data.colour)!,
          style,
        ),
      if (shown.contains(ShareDetail.knownSince))
        _row(
          Icons.event_outlined,
          l10n.shareCardKnownSince(
            DateFormat.yMMMM(locale).format(data.knownSince!),
          ),
          style,
        ),
      if (shown.contains(ShareDetail.neighbourhood))
        _row(
          Icons.place_outlined,
          l10n.shareCardLastSeen(data.neighbourhood!),
          style,
        ),
      if (shown.contains(ShareDetail.health))
        _row(
          Icons.favorite_border,
          _onLines(
            context,
            data.healthOf(l10n, photo, news: news?.kind),
            style,
            healthLines,
          ),
          style,
          lines: healthLines,
        ),
      if (words.isNotEmpty)
        _row(Icons.format_quote, words, wordsStyle, lines: 2),
    ];
  }

  static double _height(
    BuildContext context,
    String text,
    TextStyle style,
    double width, [
    int? lines,
  ]) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      locale: Localizations.localeOf(context),
      maxLines: lines,
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  /// The coloured band across the top: the headline, on one line.
  (Widget, double) _banner(
    BuildContext context,
    AppLocalizations l10n,
    Announcement news,
  ) {
    final (background, foreground) = bannerColors(news.kind);
    final text = announcementHeadline(l10n, news.kind, data.sex);
    final width = shareCardSize.width - 2 * _side;
    var style = _style(92, FontWeight.w800, foreground);
    while (style.fontSize! > 56 && !_fits(context, text, style, width)) {
      style = style.copyWith(fontSize: style.fontSize! - 2);
    }
    const pad = 11.0;
    return (
      ColoredBox(
        color: background,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side, vertical: pad),
          child: Text(
            text,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: style,
          ),
        ),
      ),
      _height(context, text, style, width, 1) + 2 * pad,
    );
  }

  /// The announcement's main lines, the first the largest, and their height.
  (List<Widget>, double) _newsLines(
    BuildContext context,
    AppLocalizations l10n,
    Announcement news, {
    required double first,
    required double other,
  }) {
    final locale = Localizations.localeOf(context).toString();
    final width = shareCardSize.width - 2 * _side;
    final lines = announcementLines(
      l10n,
      locale,
      news,
      data.sex,
      showPlace: details.contains(ShareDetail.neighbourhood),
    );
    final widgets = <Widget>[];
    var height = 0.0;
    for (var i = 0; i < lines.length; i++) {
      var style = i == 0
          ? _style(first, FontWeight.w800, CatColors.lightPrimary)
          : _style(other, FontWeight.w600, CatColors.lightContent);
      while (style.fontSize! > 36 &&
          !_fits(context, lines[i], style, width, 2)) {
        style = style.copyWith(fontSize: style.fontSize! - 2);
      }
      widgets.add(
        Text(
          lines[i],
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: style,
        ),
      );
      height += _height(context, lines[i], style, width, 2);
    }
    return (widgets, height);
  }

  /// "Seen her? …", set apart so that it is not missed, and never cut off;
  /// with its height.
  (Widget, double)? _contactRow(
    BuildContext context,
    AppLocalizations l10n,
    double smallest,
  ) {
    final words = contact.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (news?.kind != AnnouncementKind.missing || words.isEmpty) return null;
    final text = announcementContact(l10n, data.sex, words);
    final (accent, _) = bannerColors(AnnouncementKind.missing);
    var style = _style(44, FontWeight.w800, CatColors.lightPrimary);
    while (style.fontSize! > smallest &&
        !_fits(context, text, style, _contactWidth, 2)) {
      style = style.copyWith(fontSize: style.fontSize! - 2);
    }
    const pad = 10.0;
    return (
      DecoratedBox(
        key: const ValueKey('card-contact'),
        decoration: BoxDecoration(
          color: Color.alphaBlend(accent.withValues(alpha: 0.08), _cream),
          border: Border.all(color: accent, width: 4),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: pad + 4,
          ),
          child: Text(text, textAlign: TextAlign.center, style: style),
        ),
      ),
      _height(context, text, style, _contactWidth) + 2 * (pad + 4),
    );
  }

  /// The height of rows as laid out: each as tall as its words or its icon.
  double _rowsHeight(BuildContext context, List<Widget> rows) {
    var height = 6.0 * (rows.length - 1);
    for (final row in rows.cast<Row>()) {
      final text = (row.children.last as Expanded).child as Text;
      height += math.max(
        _iconSize + 3,
        _height(context, text.data!, text.style!, _textWidth, text.maxLines),
      );
    }
    return height;
  }

  Widget _photo() => LayoutBuilder(
    builder: (context, constraints) {
      final picture = ColoredBox(
        color: _film,
        child: SizedBox.expand(
          // Scaled about the same point it is aligned to, the photo still
          // covers its space, wherever that is.
          child: ClipRect(
            child: Transform.scale(
              scale: zoom,
              alignment: alignment,
              child: Image(
                image: image,
                fit: BoxFit.cover,
                alignment: alignment,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(Icons.pets, size: 160, color: _cream),
                ),
              ),
            ),
          ),
        ),
      );
      return frame?.call(constraints.biggest, picture) ?? picture;
    },
  );

  static const _smallIcon = 92.0;

  static TextStyle _brandStyle(bool small) =>
      _style(small ? 36 : 40, FontWeight.w800, _cream);

  static TextStyle _missionStyle(bool small) =>
      _style(small ? 29 : 32, FontWeight.w600, _cream);

  double _smallFooterHeight(BuildContext context, AppLocalizations l10n) {
    final width = shareCardSize.width - _side - 40 - _smallIcon - 28;
    final words =
        _height(context, l10n.shareCardBrand, _brandStyle(true), width) +
        4 +
        _height(context, l10n.shareCardMission, _missionStyle(true), width);
    return math.max(_smallIcon, words) + 16 + 18;
  }

  /// Where the card comes from; [small] leaves an announcement more room.
  Widget _footer(AppLocalizations l10n, {bool small = false}) => ColoredBox(
    color: CatColors.lightAccent,
    child: Padding(
      padding: small
          ? const EdgeInsets.fromLTRB(_side, 16, 40, 18)
          : const EdgeInsets.fromLTRB(_side, 22, 40, 24),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset(
              'assets/icon/icon.png',
              width: small ? _smallIcon : 108,
              height: small ? _smallIcon : 108,
            ),
          ),
          const SizedBox(width: 28),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.shareCardBrand, style: _brandStyle(small)),
                const SizedBox(height: 4),
                // Never cut off: it takes the lines it needs.
                Text(l10n.shareCardMission, style: _missionStyle(small)),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _nameBand(
    BuildContext context,
    AppLocalizations l10n, {
    double size = 110,
  }) => ColoredBox(
    color: _film,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(_side, 8, _side, 12),
      child: _name(context, l10n, size),
    ),
  );

  Widget _detailRows(List<Widget> rows) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) const SizedBox(height: 6),
        rows[i],
      ],
    ],
  );

  Widget _everyday(BuildContext context, AppLocalizations l10n) {
    final rows = _rows(context, l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _photo()),
        _nameBand(context, l10n),
        if (rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(_side, 18, _side, 18),
            child: _detailRows(rows),
          ),
        _footer(l10n),
      ],
    );
  }

  Widget _announcement(
    BuildContext context,
    AppLocalizations l10n,
    Announcement news,
  ) {
    const nameSize = 84.0;
    const gap = 10.0;
    final (banner, bannerHeight) = _banner(context, l10n, news);
    final fixed =
        bannerHeight +
        (nameSize * 1.2 + 20) +
        _smallFooterHeight(context, l10n) +
        2 * gap;
    var lines = <Widget>[];
    (Widget, double)? contactRow;
    var rows = <Widget>[];
    for (final fit in _newsFits) {
      final double linesHeight;
      (lines, linesHeight) = _newsLines(
        context,
        l10n,
        news,
        first: fit.first,
        other: fit.other,
      );
      contactRow = _contactRow(context, l10n, fit.contact);
      rows = _rows(context, l10n, size: fit.rows, healthLines: fit.health);
      final height =
          fixed +
          linesHeight +
          (contactRow == null ? 0 : gap + contactRow.$2) +
          (rows.isEmpty ? 0 : gap + _rowsHeight(context, rows));
      if (height <= _newsRoom) break;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        banner,
        Expanded(child: _photo()),
        _nameBand(context, l10n, size: nameSize),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side, vertical: gap),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...lines,
              if (contactRow != null) ...[
                const SizedBox(height: gap),
                contactRow.$1,
              ],
              if (rows.isNotEmpty) ...[
                const SizedBox(height: gap),
                _detailRows(rows),
              ],
            ],
          ),
        ),
        _footer(l10n, small: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.maybeOf(context) ?? const MediaQueryData();
    return Theme(
      data: lightTheme(),
      // The image is the same whatever the phone's text settings.
      child: MediaQuery(
        data: media.copyWith(textScaler: TextScaler.noScaling, boldText: false),
        child: DefaultTextStyle(
          style: _style(40, FontWeight.w600, CatColors.lightContent),
          child: SizedBox.fromSize(
            size: shareCardSize,
            child: ColoredBox(
              color: _cream,
              child: Builder(
                builder: (context) => switch (news) {
                  null => _everyday(context, l10n),
                  final news => _announcement(context, l10n, news),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
