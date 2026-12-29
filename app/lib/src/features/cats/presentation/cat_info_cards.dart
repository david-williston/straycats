import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/life_labels.dart';
import '../../places/domain/coarse_area.dart';
import '../../places/presentation/place_map.dart';
import '../domain/cat.dart';
import 'cat_looks.dart';

/// On the cat card, side by side: "About", what is known of the cat ("Female
/// · short hair · tabby"), with the Edit button for the name and looks
/// ([editCat]); and "Last seen around", the latest neighbourhood, with a
/// button that shows below, on a small map, the approximate areas the cat has
/// been in, the latest one standing out.
///
/// A cat never met at a known place has only the first, across the page. When
/// [readOnly] there is no Edit, and no "About" card for a cat with no looks.
class CatInfoCards extends StatefulWidget {
  const CatInfoCards({super.key, required this.cat, this.readOnly = false});

  final Cat cat;
  final bool readOnly;

  @override
  State<CatInfoCards> createState() => _CatInfoCardsState();
}

class _CatInfoCardsState extends State<CatInfoCards> {
  bool _showMap = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cat = widget.cat;
    final readOnly = widget.readOnly;
    final looks = catLooksSummary(l10n, cat.sex, cat.hair, cat.colour);
    final places = [
      for (final e in cat.history)
        if (e.place != null) e.place!,
    ];
    final areas = <CoarseArea>[];
    for (final p in places) {
      if (!areas.contains(p.area)) areas.add(p.area);
    }
    final cards = [
      if (looks != null || !readOnly)
        _InfoCard(
          key: const ValueKey('about-card'),
          heading: l10n.aboutHeading,
          text: looks ?? l10n.noDescription,
          icon: Icons.edit_outlined,
          tooltip: l10n.edit,
          onPressed: readOnly ? null : () => editCat(context, cat),
        ),
      if (places.isNotEmpty)
        _InfoCard(
          key: const ValueKey('last-seen-card'),
          heading: l10n.lastSeenHeading,
          text: places.first.neighbourhood ?? l10n.lastSeenHere,
          icon: _showMap ? Icons.map : Icons.map_outlined,
          tooltip: _showMap ? l10n.hideMap : l10n.showMap,
          onPressed: () => setState(() => _showMap = !_showMap),
        ),
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
          ),
          if (places.isNotEmpty)
            _Reveal(
              open: _showMap,
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: PlaceMap(
                  areas: areas,
                  latest: places.first.area,
                  height: 160,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A small heading, a line or three under it and, unless [onPressed] is null,
/// a button in the corner. The whole card does what the button does.
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    super.key,
    required this.heading,
    required this.text,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final String heading;
  final String text;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      semanticContainer: false,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // For a finger only: a screen reader has the button.
          InkWell(
            onTap: onPressed,
            excludeFromSemantics: true,
            canRequestFocus: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(right: onPressed == null ? 0 : 34),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 24),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        heightFactor: 1,
                        child: Text(
                          heading,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onPressed != null)
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                icon: Icon(icon),
                iconSize: 20,
                color: theme.colorScheme.primary,
                tooltip: tooltip,
                onPressed: onPressed,
              ),
            ),
        ],
      ),
    );
  }
}

/// Shows [child] when [open], growing and fading it in and out. The child
/// keeps its full size and is uncovered from the top; once closed it is
/// removed. With reduced motion it opens and closes at once.
///
/// It moves by at most [_longestStep] a frame. The first frames of a map take
/// long to draw, and a clock-driven animation would be over by then, so the
/// map would jump open.
class _Reveal extends StatefulWidget {
  const _Reveal({required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 250);
  static const _longestStep = Duration(milliseconds: 20);

  late final Ticker _ticker;
  late double _progress = _target;
  Duration _last = Duration.zero;

  double get _target => widget.open ? 1 : 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  void _tick(Duration elapsed) {
    final passed = elapsed - _last;
    _last = elapsed;
    final step = passed < _longestStep ? passed : _longestStep;
    final by = step.inMicroseconds / _duration.inMicroseconds;
    setState(() {
      _progress = (_progress + (widget.open ? by : -by)).clamp(0.0, 1.0);
    });
    if (_progress == _target) _ticker.stop();
  }

  @override
  void didUpdateWidget(_Reveal old) {
    super.didUpdateWidget(old);
    if (widget.open == old.open) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _progress = _target;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_progress == 0 && !widget.open) return const SizedBox.shrink();
    final shown = Curves.easeInOutCubic.transform(_progress);
    return ClipRect(
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: shown,
        child: Opacity(
          opacity: shown,
          child: SizedBox(width: double.infinity, child: widget.child),
        ),
      ),
    );
  }
}
