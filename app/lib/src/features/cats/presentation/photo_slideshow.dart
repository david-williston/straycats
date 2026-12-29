import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../domain/encounter.dart';
import 'encounter_photo.dart';

/// How long each photo is shown while playing.
const slideDuration = Duration(seconds: 4);

const _fadeDuration = Duration(milliseconds: 600);
const _settleDuration = Duration(milliseconds: 250);

/// The full-screen photos of [history], one per encounter, newest first,
/// with a play and pause button beneath when there are several. It starts
/// paused. While playing, each crossfades to the next older one, round and
/// round; a swipe pauses and goes to its neighbour. It waits while another
/// route covers it or the app is in the background.
///
/// A photo can be pinched and, once zoomed in, moved about. A single tap, on
/// it or on the dark around it, calls [onClose].
class PhotoSlideshow extends ConsumerStatefulWidget {
  const PhotoSlideshow({
    super.key,
    required this.shown,
    required this.history,
    required this.onClose,
    required this.standInWidth,
    this.ownerUid,
    this.heroTag,
  });

  final ShownPhoto shown;
  final List<Encounter> history;
  final String? ownerUid;

  /// The tag of the newest photo's Hero.
  final Object? heroTag;

  /// The width the film strip's copies are decoded at, shown until the larger
  /// ones are ready.
  final int standInWidth;
  final VoidCallback onClose;

  @override
  ConsumerState<PhotoSlideshow> createState() => _PhotoSlideshowState();
}

class _PhotoSlideshowState extends ConsumerState<PhotoSlideshow>
    with TickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: _fadeDuration,
    value: 1,
  );

  /// How far the photo has been swiped, in pixels.
  late final _slide = AnimationController.unbounded(vsync: this);
  final _zoom = TransformationController();
  late final AppLifecycleListener _lifecycle;

  Timer? _timer;

  /// The encounter the running [_timer] is for.
  String? _timed;

  /// The encounter drawn, and the one fading out under it.
  String? _displayed;
  String? _from;

  bool _playing = false;

  /// Whether two fingers have been down since the first one was.
  bool _pinched = false;
  bool _onTop = true;
  bool _awake = true;
  bool _reducedMotion = false;
  bool _dragging = false;
  bool _zoomed = false;
  int _fingers = 0;
  double _width = 0;

  @override
  void initState() {
    super.initState();
    _awake = switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed => true,
      _ => false,
    };
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _awake = state == AppLifecycleState.resumed;
        _arm();
      },
    );
    widget.shown.addListener(_onChange);
    _zoom.addListener(_onZoom);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _onTop = ModalRoute.isCurrentOf(context) ?? true;
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    _follow();
    _arm();
  }

  @override
  void didUpdateWidget(PhotoSlideshow old) {
    super.didUpdateWidget(old);
    _follow();
    _arm();
  }

  void _onChange() {
    setState(_follow);
    _arm();
  }

  void _setPlaying(bool playing) {
    if (playing == _playing) return;
    setState(() => _playing = playing);
    _arm();
  }

  void _close() {
    if (!_pinched) widget.onClose();
  }

  /// Draws the shown photo, fading from the one before. A change seen on
  /// return from another page is already done.
  void _follow() {
    widget.shown.sync(widget.history);
    final id = widget.shown.id;
    if (id == _displayed) return;
    final fade =
        _onTop &&
        !_reducedMotion &&
        widget.history.any((e) => e.id == _displayed);
    _from = fade ? _displayed : null;
    _displayed = id;
    _dragging = false;
    _slide.value = 0;
    // Another photo starts unzoomed.
    _zoomed = false;
    _zoom.value = Matrix4.identity();
    if (fade) {
      _fade.forward(from: 0);
    } else {
      _fade.value = 1;
    }
  }

  /// Starts, keeps or stops the timer to the next photo. A new photo, or a
  /// return to it, has the whole of its time.
  void _arm() {
    final run =
        _playing && widget.history.length > 1 && _onTop && _awake && !_dragging;
    if (run && _timer != null && _timed == _displayed) return;
    _timer?.cancel();
    _timer = null;
    if (!run) return;
    _timed = _displayed;
    _timer = Timer(slideDuration, () {
      _timer = null;
      final history = widget.history;
      final next = (widget.shown.sync(history) + 1) % history.length;
      widget.shown.show(history[next].id);
    });
  }

  void _onZoom() {
    final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    if (zoomed) _setPlaying(false);
  }

  void _dragStart(DragStartDetails _) {
    _slide.stop();
    _dragging = true;
    _from = null;
    _fade.value = 1;
    _setPlaying(false);
    _arm();
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (_dragging) _slide.value += details.primaryDelta ?? 0;
  }

  /// Counts the fingers on the photo. A second one is a pinch, which is no
  /// tap and drops any swipe begun: its recognizer goes without saying how it
  /// ended.
  void _touch(int by) {
    setState(() => _fingers += by);
    if (by > 0) _pinched = _fingers > 1;
    if (_fingers > 1 && _dragging) {
      _dragging = false;
      _slide.value = 0;
      _arm();
    }
  }

  /// Goes on to the neighbouring photo after a long enough swipe or a fling,
  /// else back.
  void _dragEnd(double velocity) {
    if (!_dragging) return;
    final offset = _slide.value;
    final far = offset.abs() > _width / 3;
    final flung = velocity.abs() > 300 && velocity.sign == offset.sign;
    final history = widget.history;
    String? target;
    if (offset != 0 && (far || flung)) {
      final by = offset < 0 ? 1 : -1;
      final i = widget.shown.sync(history);
      target = history[(i + by) % history.length].id;
    }
    void arrive() {
      if (!mounted) return;
      _dragging = false;
      if (target != null) {
        setState(() {
          _displayed = target;
          _zoom.value = Matrix4.identity();
        });
        widget.shown.show(target);
      }
      _slide.value = 0;
      _arm();
    }

    if (_reducedMotion) {
      arrive();
    } else {
      _slide
          .animateTo(
            target == null ? 0 : _width * offset.sign,
            duration: _settleDuration,
            curve: Curves.easeOut,
          )
          .then((_) => arrive());
    }
  }

  /// The width photos are decoded at: enough for the screen, well under a
  /// camera's full size.
  int _cacheWidth(BuildContext context) => math.min(
    2400,
    (MediaQuery.sizeOf(context).longestSide *
            MediaQuery.devicePixelRatioOf(context))
        .round(),
  );

  /// A photo as large as fits, with rounded corners that follow the photo and
  /// not the space around it.
  Widget _hugged(File? file, int cacheWidth, Object? tag) {
    if (file == null) return const PhotoPlaceholder();
    return DecodedPhoto(
      file,
      width: cacheWidth,
      standIn: widget.standInWidth,
      builder: (context, photo, aspect) => LayoutBuilder(
        builder: (context, constraints) => Center(
          child: AspectRatio(
            aspectRatio:
                aspect ??
                math.max(1, constraints.maxWidth) /
                    math.max(1, constraints.maxHeight),
            // With reduced motion the photo does not fly.
            child: PhotoHero(
              tag: _reducedMotion ? null : tag,
              radius: catRadius * 1.5,
              child: photo,
            ),
          ),
        ),
      ),
    );
  }

  Widget _stage(BuildContext context) {
    final history = widget.history;
    final n = history.length;
    if (n == 0) {
      return const PhotoPlaceholder();
    }
    final cacheWidth = _cacheWidth(context);
    final shown = widget.shown.sync(history);
    final files = <int, AsyncValue<File?>>{};
    for (final i in [shown, (shown + 1) % n, (shown - 1) % n]) {
      files[i] ??= watchPhoto(ref, history[i], widget.ownerUid);
      // The neighbours are decoded before they are wanted.
      final file = files[i]!.value;
      if (i != shown && file != null) {
        precacheImage(
          ResizeImage(FileImage(file), width: cacheWidth),
          context,
          onError: (_, _) {},
        );
      }
    }
    final from = history.indexWhere((e) => e.id == _from);
    if (from >= 0) {
      files[from] ??= watchPhoto(ref, history[from], widget.ownerUid);
    }

    Widget slide(int i, {double dx = 0, double opacity = 1}) {
      final file = files[i]!;
      return Transform.translate(
        key: ValueKey(history[i].id),
        offset: Offset(dx, 0),
        child: Opacity(
          opacity: opacity,
          child: KeyedSubtree(
            key: i == shown ? const ValueKey('shown-photo') : null,
            child: file.isLoading && !file.hasValue
                ? const SizedBox.shrink()
                : _hugged(
                    file.value,
                    cacheWidth,
                    i == shown && widget.heroTag != null
                        ? photoHeroTag(widget.heroTag!, history, i)
                        : null,
                  ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return ClipRect(
          child: AnimatedBuilder(
            animation: Listenable.merge([_fade, _slide]),
            builder: (context, _) {
              final dx = _reducedMotion ? 0.0 : _slide.value;
              final t = _fade.value;
              final fading = dx == 0 && from >= 0 && from != shown && t < 1;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (fading) slide(from, opacity: 1 - t),
                  slide(shown, dx: dx, opacity: fading ? t : 1),
                  if (dx != 0 && n > 1)
                    slide(
                      (shown + (dx < 0 ? 1 : -1)) % n,
                      dx: dx < 0 ? dx + _width : dx - _width,
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// The photo area with its gestures.
  Widget _photoArea(BuildContext context) {
    // A zoomed photo, or two fingers, move the photo and do not swipe.
    final swipes = widget.history.length > 1 && !_zoomed && _fingers < 2;
    return Listener(
      onPointerDown: (_) => _touch(1),
      onPointerUp: (_) => _touch(-1),
      onPointerCancel: (_) => _touch(-1),
      child: InteractiveViewer(
        transformationController: _zoom,
        panEnabled: _zoomed,
        maxScale: 4,
        child: Semantics(
          button: true,
          label: MaterialLocalizations.of(context).closeButtonTooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            onHorizontalDragStart: swipes ? _dragStart : null,
            onHorizontalDragUpdate: swipes ? _dragUpdate : null,
            onHorizontalDragEnd: swipes
                ? (d) => _dragEnd(d.primaryVelocity ?? 0)
                : null,
            onHorizontalDragCancel: swipes ? () => _dragEnd(0) : null,
            child: _stage(context),
          ),
        ),
      ),
    );
  }

  /// Play or pause. A swipe goes to another photo.
  Widget _playButton(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      heightFactor: 1,
      child: IconButton(
        icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
        tooltip: _playing ? l10n.pauseSlideshow : l10n.playSlideshow,
        onPressed: () => _setPlaying(!_playing),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // The dark beside the play button closes too.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _photoArea(context)),
          if (widget.history.length > 1) _playButton(context),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    widget.shown.removeListener(_onChange);
    _fade.dispose();
    _slide.dispose();
    _zoom.dispose();
    super.dispose();
  }
}
