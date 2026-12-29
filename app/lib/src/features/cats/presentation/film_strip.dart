import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/cat_photo.dart';
import '../../../localization/app_localizations.dart';
import '../domain/encounter.dart';
import 'encounter_photo.dart';

/// The band of film, dark in both themes, and what is on it.
const _film = Color(0xFF2C2C2C);
const _emptyFrame = Color(0xFF484440);
const _holeColour = Color(0xFFE8E2D8);

/// The height of each row of sprocket holes.
const _edge = 18.0;

/// The space between two frames.
const _gap = 10.0;

/// A frame's width over its height: portrait, as most photos are.
const _frameAspect = 2 / 3;
const _frameRadius = 8.0;
const _moveDuration = Duration(milliseconds: 300);

/// The photos of [history], one per encounter, newest first, as a strip of
/// film. The shown one is in the middle, its neighbours at the sides; a swipe
/// goes one photo along, and the strip stops at both ends. Nothing moves by
/// itself. A tap on the middle photo calls [onOpen], with the width it is
/// decoded at; a tap on a neighbour brings it to the middle.
class FilmStrip extends ConsumerStatefulWidget {
  const FilmStrip({
    super.key,
    required this.shown,
    required this.history,
    required this.height,
    this.ownerUid,
    this.heroTag,
    this.onOpen,
  });

  final ShownPhoto shown;
  final List<Encounter> history;

  /// The height of the photos. The strip is taller by its two edges.
  final double height;
  final String? ownerUid;

  /// The tag of the newest photo's Hero.
  final Object? heroTag;
  final ValueChanged<int>? onOpen;

  @override
  ConsumerState<FilmStrip> createState() => _FilmStripState();
}

class _FilmStripState extends ConsumerState<FilmStrip> {
  PageController? _pages;
  double _fraction = 0;
  List<String> _ids = const [];

  /// The photo a scroll set off from, and the one the strip is being taken
  /// to, if it is.
  int _from = 0;
  int? _target;

  @override
  void initState() {
    super.initState();
    widget.shown.addListener(_onShown);
  }

  /// Another photo is wanted: the strip goes to it, unseen under another
  /// page. A swipe that got there by itself is left alone.
  void _onShown() {
    setState(() {});
    final pages = _pages;
    if (pages == null || !pages.hasClients) return;
    final to = widget.shown.sync(widget.history);
    // Where it is, or is going.
    if (to == (_target ?? pages.page?.round())) return;
    _target = to;
    _from = to;
    if (!(ModalRoute.of(context)?.isCurrent ?? true) ||
        MediaQuery.disableAnimationsOf(context)) {
      pages.jumpToPage(to);
      _target = null;
    } else {
      pages
          .animateToPage(to, duration: _moveDuration, curve: Curves.easeInOut)
          .whenComplete(() {
            if (_target == to) _target = null;
          });
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n is ScrollStartNotification) {
      if (n.dragDetails != null) _target = null;
      // On the way to a photo, that is as far as it may settle.
      if (_target == null) _from = _pages?.page?.round() ?? _from;
    }
    return false;
  }

  /// A fresh controller when the frames change size or the photos change, so
  /// that the shown one is in the middle at once.
  PageController _controller(double fraction, int shown) {
    final ids = [for (final e in widget.history) e.id];
    final old = _pages;
    if (old != null && fraction == _fraction && listEquals(ids, _ids)) {
      return old;
    }
    _fraction = fraction;
    _ids = ids;
    _from = shown;
    _target = null;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    return _pages = PageController(
      initialPage: shown,
      viewportFraction: fraction,
      keepPage: false,
    );
  }

  /// The width photos are decoded at: enough for a frame, also when a photo
  /// wider than it is cut at the sides.
  int _cacheWidth(BuildContext context) => math.min(
    1600,
    math.max(
      gridPhotoWidth,
      (widget.height * MediaQuery.devicePixelRatioOf(context)).round(),
    ),
  );

  Widget _frame(BuildContext context, int i, int shown, int cacheWidth) {
    final history = widget.history;
    final file = watchPhoto(ref, history[i], widget.ownerUid);
    final tag = i == shown && widget.heroTag != null
        ? photoHeroTag(widget.heroTag!, history, i)
        : null;
    if (file.isLoading && !file.hasValue) return const SizedBox.expand();
    final value = file.value;
    Widget photo(Widget child) =>
        PhotoHero(tag: tag, radius: _frameRadius, child: child);
    return SizedBox.expand(
      child: value == null
          ? photo(const ColoredBox(color: _emptyFrame, child: CatPhoto(null)))
          : DecodedPhoto(
              value,
              width: cacheWidth,
              builder: (context, image, aspect) =>
                  photo(ColoredBox(color: _emptyFrame, child: image)),
            ),
    );
  }

  Widget _photo(
    BuildContext context,
    int i,
    int shown,
    double width,
    int cacheWidth,
  ) {
    final l10n = AppLocalizations.of(context);
    final history = widget.history;
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .format(history[i].time);
    final open = widget.onOpen;
    void tap() {
      if (i != shown) {
        widget.shown.show(history[i].id);
      } else {
        open?.call(cacheWidth);
      }
    }

    return Center(
      child: Semantics(
        container: true,
        button: true,
        image: true,
        label: l10n.catPhotoLabel(date, i + 1, history.length),
        onTap: tap,
        onTapHint: i == shown ? l10n.openFullScreen : null,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: SizedBox(
            key: i == shown ? const ValueKey('shown-photo') : null,
            width: width,
            height: widget.height,
            child: _frame(context, i, shown, cacheWidth),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.history;
    final n = history.length;
    final shown = widget.shown.sync(history);
    final cacheWidth = _cacheWidth(context);
    // The photos about to come into view are decoded before they are wanted.
    for (var i = shown - 2; i <= shown + 2; i++) {
      if (i < 0 || i >= n || i == shown) continue;
      final file = watchPhoto(ref, history[i], widget.ownerUid).value;
      if (file != null) {
        precacheImage(
          ResizeImage(FileImage(file), width: cacheWidth),
          context,
          onError: (_, _) {},
        );
      }
    }
    return SizedBox(
      height: widget.height + 2 * _edge,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final across = constraints.maxWidth;
          final width = math.min(widget.height * _frameAspect, across * 0.65);
          final fraction = (width + _gap) / across;
          final pages = n == 0 ? null : _controller(fraction, shown);
          return ColoredBox(
            color: _film,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: CustomPaint(painter: _SprocketPainter(pages)),
                ),
                if (pages == null)
                  Center(
                    child: SizedBox(
                      width: width,
                      height: widget.height,
                      child: const PhotoPlaceholder(),
                    ),
                  )
                else
                  IconTheme(
                    // For a photo that cannot be shown, on its dark frame.
                    data: const IconThemeData(color: _holeColour),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context)
                            .copyWith(overscroll: false),
                        child: PageView.builder(
                          key: ObjectKey(pages),
                          controller: pages,
                          pageSnapping: false,
                          allowImplicitScrolling: true,
                          physics: n == 1
                              ? const NeverScrollableScrollPhysics()
                              : _OneAtATime(
                                  fraction: fraction,
                                  from: () => _from,
                                ),
                          onPageChanged: (i) {
                            if (_target == null) {
                              widget.shown.show(history[i].id);
                            }
                          },
                          itemCount: n,
                          itemBuilder: (context, i) => _photo(
                            context,
                            i,
                            widget.shown.sync(history),
                            width,
                            cacheWidth,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    widget.shown.removeListener(_onShown);
    _pages?.dispose();
    super.dispose();
  }
}

/// Settles on a photo, at most one along from where the swipe began, and
/// stops at both ends.
class _OneAtATime extends ClampingScrollPhysics {
  const _OneAtATime({required this.fraction, required this.from, super.parent});

  /// The share of the strip's width one photo takes.
  final double fraction;
  final ValueGetter<int> from;

  @override
  _OneAtATime applyTo(ScrollPhysics? ancestor) => _OneAtATime(
    fraction: fraction,
    from: from,
    parent: buildParent(ancestor),
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final step = position.viewportDimension * fraction;
    var page = position.pixels / step;
    if (velocity.abs() > tolerance.velocity) page += 0.5 * velocity.sign;
    final start = from();
    final to = (page.round().clamp(start - 1, start + 1) * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((to - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      to,
      velocity,
      tolerance: tolerance,
    );
  }
}

/// The holes along both edges of the film, moving with the photos.
class _SprocketPainter extends CustomPainter {
  _SprocketPainter(this.pages) : super(repaint: pages);

  final PageController? pages;

  static const _hole = Size(8, 8);
  static const _every = 18.0;

  @override
  void paint(Canvas canvas, Size size) {
    final pages = this.pages;
    final moved = pages != null && pages.hasClients
        ? pages.position.pixels
        : 0.0;
    final paint = Paint()..color = _holeColour;
    for (var x = -(moved % _every); x < size.width; x += _every) {
      for (final y in [
        (_edge - _hole.height) / 2,
        size.height - (_edge + _hole.height) / 2,
      ]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Offset(x + 5, y) & _hole,
            const Radius.circular(2),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SprocketPainter old) => old.pages != pages;
}
