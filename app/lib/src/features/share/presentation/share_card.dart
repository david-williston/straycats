import 'dart:io';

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
/// was last seen in (never a point or an area) and whether it was sterilised.
/// No counts, no rankings.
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

  /// The words of the health and care row for [photo]; empty if there is
  /// nothing to say.
  List<String> healthOf(AppLocalizations l10n, SharePhoto photo) {
    final gender = sex?.name ?? 'other';
    return [
      if (vaccinated) l10n.shareCardVaccinated(gender),
      if (sterilised) lifeTypeName(l10n, LifeEventType.sterilised, sex: sex),
      if (checkedUp) l10n.shareCardCheckedUp,
      for (final c in photo.conditions)
        // In the cat's gender on the card, which the app's label is not.
        c == Condition.healthy ? l10n.shareCardHealthy(gender) : c.label(l10n),
      for (final c in photo.care) c.label(l10n),
    ];
  }

  /// The details there is something to say about, for [photo].
  Set<ShareDetail> available(AppLocalizations l10n, SharePhoto photo) => {
    if (catLooksSummary(l10n, sex, hair, colour) != null)
      ShareDetail.description,
    if (knownSince != null) ShareDetail.knownSince,
    if (neighbourhood != null) ShareDetail.neighbourhood,
    if (healthOf(l10n, photo).isNotEmpty) ShareDetail.health,
  };
}

const _cream = CatColors.lightBackground;

/// The band of film behind the name, as on the cat's page.
const _film = Color(0xFF2C2C2C);

const _side = 56.0;
const _iconSize = 44.0;
const _iconGap = 18.0;

/// The width of a detail's words.
final _textWidth = shareCardSize.width - 2 * _side - _iconSize - _iconGap;

/// The shareable cat card, laid out at [shareCardSize] in the light site
/// colours whatever the app's theme and text size, in the app's current
/// language: the photo, filling all the height left over, the name, the
/// ticked details, and where the card comes from. Draw it inside a
/// `RepaintBoundary` to turn it into an image.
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

  /// [items] on two lines at most, dropping whole ones from the end if they
  /// must.
  static String _twoLines(
    BuildContext context,
    List<String> items,
    TextStyle style,
  ) {
    for (var n = items.length; n > 1; n--) {
      final text = '${items.take(n).join(', ')}${n < items.length ? ' …' : ''}';
      if (_fits(context, text, style, _textWidth, 2)) return text;
    }
    return items.length > 1 ? '${items.first} …' : items.first;
  }

  /// The name in handwriting, smaller if it is long.
  Widget _name(BuildContext context, AppLocalizations l10n) {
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
      fontSize: 110,
      color: _cream,
      height: 1.2,
      decoration: TextDecoration.none,
    );
    while (style.fontSize! > 72 &&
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
            child: Icon(icon, size: _iconSize, color: CatColors.lightAccent),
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

  List<Widget> _rows(BuildContext context, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).toString();
    final shown = details.intersection(data.available(l10n, photo));
    final style = _style(40, FontWeight.w600, CatColors.lightContent);
    var words = message.replaceAll(RegExp(r'\s+'), ' ').trim();
    var wordsStyle = _style(
      40,
      FontWeight.w600,
      CatColors.lightPrimary,
    ).copyWith(fontStyle: FontStyle.italic);
    if (words.isNotEmpty) {
      words = l10n.shareCardQuote(words);
      while (wordsStyle.fontSize! > 34 &&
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
          _twoLines(context, data.healthOf(l10n, photo), style),
          style,
          lines: 2,
        ),
      if (words.isNotEmpty)
        _row(Icons.format_quote, words, wordsStyle, lines: 2),
    ];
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

  Widget _footer(AppLocalizations l10n) => ColoredBox(
    color: CatColors.lightAccent,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(_side, 22, 40, 24),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Image.asset('assets/icon/icon.png', width: 108, height: 108),
          ),
          const SizedBox(width: 28),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.shareCardBrand,
                  style: _style(40, FontWeight.w800, _cream),
                ),
                const SizedBox(height: 4),
                // Never cut off: it takes the lines it needs.
                Text(
                  l10n.shareCardMission,
                  style: _style(32, FontWeight.w600, _cream),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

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
                builder: (context) {
                  final rows = _rows(context, l10n);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _photo()),
                      ColoredBox(
                        color: _film,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            _side,
                            8,
                            _side,
                            12,
                          ),
                          child: _name(context, l10n),
                        ),
                      ),
                      if (rows.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            _side,
                            18,
                            _side,
                            18,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < rows.length; i++) ...[
                                if (i > 0) const SizedBox(height: 6),
                                rows[i],
                              ],
                            ],
                          ),
                        ),
                      _footer(l10n),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
