import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// How far a photo can be zoomed in, over just covering its space.
const maxPhotoZoom = 4.0;

/// The scale at which an [image] just covers a [box].
double coverScale(Size box, Size image) =>
    math.max(box.width / image.width, box.height / image.height);

/// How much of the photo does not show, across and down.
Offset spareOf(Size box, Size image, double zoom) {
  final shown = image * (coverScale(box, image) * zoom);
  return Offset(
    math.max(0, shown.width - box.width),
    math.max(0, shown.height - box.height),
  );
}

/// The zoom and alignment of a photo after what was at [from] in its [box]
/// is taken to [to] and made [factor] times as big. The photo goes on
/// covering the box.
(double, Alignment) reframe({
  required Size box,
  required Size image,
  required double zoom,
  required Alignment alignment,
  required Offset from,
  required Offset to,
  double factor = 1,
}) {
  final newZoom = (zoom * factor).clamp(1.0, maxPhotoZoom);
  final was = spareOf(box, image, zoom);
  final now = spareOf(box, image, newZoom);
  final grown = newZoom / zoom;
  double axis(double a, double was, double now, double from, double to) {
    // Nothing to choose this way: where it was is kept for when there is.
    if (now <= 0.5) return a;
    final corner = -was * (a + 1) / 2;
    final newCorner = to - (from - corner) * grown;
    return (-2 * newCorner / now - 1).clamp(-1.0, 1.0);
  }

  return (
    newZoom,
    Alignment(
      axis(alignment.x, was.dx, now.dx, from.dx, to.dx),
      axis(alignment.y, was.dy, now.dy, from.dy, to.dy),
    ),
  );
}

/// The fingers on a photo: one drags it, two pinch it about the point between
/// them, a double tap puts it back.
///
/// It goes round the page that scrolls under it, not round the photo, as a
/// page being scrolled lets nothing inside it be touched, and a second finger
/// may well come then. It takes only the fingers that come down on [photo],
/// and reports them in the photo's own pixels, so the photo follows them
/// however small it is drawn.
class PhotoFraming extends StatelessWidget {
  const PhotoFraming({
    super.key,
    required this.photo,
    required this.spare,
    required this.onMove,
    required this.onReset,
    required this.onFingers,
    required this.child,
  });

  /// On the widget that is the photo's space.
  final GlobalKey photo;

  /// How much of the photo does not show, across and down. One finger takes
  /// hold only along these; any other swipe is left to the page.
  final ValueGetter<Offset> spare;
  final void Function(Offset from, Offset to, double factor) onMove;
  final VoidCallback onReset;

  /// How many fingers are on the photo, as that changes.
  final ValueChanged<int> onFingers;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      gestures: {
        _FramingRecognizer:
            GestureRecognizerFactoryWithHandlers<_FramingRecognizer>(
              _FramingRecognizer.new,
              (r) => r
                ..photo = photo
                ..spare = spare
                ..onMove = onMove
                ..onReset = onReset
                ..onFingers = onFingers
                ..gestureSettings = settings,
            ),
      },
      child: child,
    );
  }
}

/// Follows every finger on the photo, also one the page has already taken, so
/// that a second finger can come late. It claims the fingers once there are
/// two; one finger at once where the photo can go up or down, so that the
/// page does not take it, and otherwise once it has moved across.
class _FramingRecognizer extends OneSequenceGestureRecognizer {
  late GlobalKey photo;
  late ValueGetter<Offset> spare;
  late void Function(Offset from, Offset to, double factor) onMove;
  late VoidCallback onReset;
  late ValueChanged<int> onFingers;

  /// Where each finger is, and where it came down, on the screen.
  final _at = <int, Offset>{};
  final _down = <int, Offset>{};

  /// Fingers that are scrolling the page.
  final _lost = <int>{};
  bool _claimed = false;

  /// The fingers have done more than tap.
  bool _used = false;

  /// Where the last tap was, while a second one would make a double tap.
  Offset? _tapped;
  Timer? _forget;

  RenderBox? get _photo {
    final box = photo.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    final box = _photo;
    return box != null &&
        box.size.contains(box.globalToLocal(event.position)) &&
        super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _at[event.pointer] = _down[event.pointer] = event.position;
    if (_at.length > 1) _used = true;
    if (_at.length > 1 || spare().dy > 1) _claim();
    onFingers(_at.length);
  }

  void _claim() {
    _claimed = true;
    resolve(GestureDisposition.accepted);
  }

  Offset get _middle =>
      _at.values.reduce((a, b) => a + b) / _at.length.toDouble();

  double _spread(Offset middle) =>
      _at.values.fold(0.0, (sum, p) => sum + (p - middle).distance) /
      _at.length;

  /// Moves the photo as the fingers went from [from] to [to], on the screen.
  void _move(Offset from, Offset to, double factor) {
    final box = _photo;
    if (box == null) return;
    onMove(box.globalToLocal(from), box.globalToLocal(to), factor);
  }

  @override
  void handleEvent(PointerEvent event) {
    final pointer = event.pointer;
    if (event is PointerMoveEvent && _at.containsKey(pointer)) {
      final from = _middle;
      final spread = _spread(from);
      _at[pointer] = event.position;
      final moved = event.position - _down[pointer]!;
      final slop = computeHitSlop(event.kind, gestureSettings);
      final far = moved.distance > slop;
      if (!_used && far) {
        _used = true;
        if (_claimed) {
          // All the way from where it came down.
          _move(_down[pointer]!, event.position, 1);
          return;
        }
      }
      if (_claimed) {
        // Until it has moved that far it may yet be a tap.
        if (!_used) return;
        final factor = _at.length > 1 && spread > 0
            ? _spread(_middle) / spread
            : 1.0;
        _move(from, _middle, factor);
      } else if (!_lost.contains(pointer) &&
          spare().dx > 1 &&
          moved.dx.abs() > slop) {
        _claim();
        _move(_down[pointer]!, event.position, 1);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_at.length == 1) {
        if (!_used && event is PointerUpEvent) _tap(event.position);
        if (!_claimed) resolve(GestureDisposition.rejected);
      }
      _at.remove(pointer);
      _down.remove(pointer);
      _lost.remove(pointer);
      stopTrackingPointer(pointer);
      onFingers(_at.length);
    }
  }

  void _tap(Offset at) {
    final last = _tapped;
    _forget?.cancel();
    _tapped = null;
    if (last != null && (at - last).distance <= kDoubleTapSlop) {
      onReset();
    } else {
      _tapped = at;
      _forget = Timer(kDoubleTapTimeout, () => _tapped = null);
    }
  }

  @override
  void rejectGesture(int pointer) {
    if (!_claimed) _lost.add(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _claimed = _used = false;

  @override
  void dispose() {
    _forget?.cancel();
    super.dispose();
  }

  @override
  String get debugDescription => 'photo framing';
}
