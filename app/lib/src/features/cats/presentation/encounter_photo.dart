import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../common_widgets/cat_photo.dart';
import '../../../theme/app_theme.dart';
import '../../admin/data/other_photo_cache.dart';
import '../data/local_photo_cache.dart';
import '../domain/encounter.dart';

/// The encounter whose photo is being shown, if any. The film strip on the
/// cat card, its story and the full-screen view share one.
class ShownPhoto extends ChangeNotifier {
  /// The id of the shown encounter, null when there is none.
  String? get id => _id;
  String? _id;
  int _index = 0;

  /// Keeps to the same encounter as [history] changes and returns where it
  /// is. If it is gone, the one now in its place is shown.
  int sync(List<Encounter> history) {
    if (history.isEmpty) {
      _id = null;
      return _index = 0;
    }
    var i = history.indexWhere((e) => e.id == _id);
    if (i < 0) i = math.min(_index, history.length - 1);
    _id = history[i].id;
    return _index = i;
  }

  void show(String id) {
    if (id == _id) return;
    _id = id;
    notifyListeners();
  }
}

/// The photo of [e], from this person's store or, with [ownerUid], from the
/// cache of that owner's.
AsyncValue<File?> watchPhoto(WidgetRef ref, Encounter e, String? ownerUid) =>
    ref.watch(
      ownerUid == null
          ? photoFileProvider(e.photoId)
          : ownerPhotoFileProvider(ownerUid, e.photoId),
    );

/// The Hero tag of the shown photo, the same on the cat card and full screen.
/// The newest one's is [gridTag], so it also flies to and from the grid.
Object photoHeroTag(Object gridTag, List<Encounter> history, int i) =>
    i == 0 ? gridTag : '$gridTag-${history[i].id}';

/// A photo with rounded corners that flies between two places. Its crop and
/// its corners change evenly on the way.
class PhotoHero extends StatelessWidget {
  const PhotoHero({
    super.key,
    required this.tag,
    required this.radius,
    required this.child,
  });

  /// Null for a photo that does not fly.
  final Object? tag;
  final double radius;
  final Widget child;

  static Widget _shuttle(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext fromContext,
    BuildContext toContext,
  ) {
    final from = (fromContext.widget as Hero).child;
    final to = (toContext.widget as Hero).child;
    // The grid's Hero is clipped from outside.
    double radiusOf(Widget w) => w is ClipRRect
        ? (w.borderRadius as BorderRadius).topLeft.x
        : catRadius - 1;
    return AnimatedBuilder(
      animation: animation,
      // The photo left is the one already decoded.
      child: from is ClipRRect ? from.child : from,
      builder: (context, child) => ClipRRect(
        borderRadius: BorderRadius.circular(
          lerpDouble(
            radiusOf(from),
            radiusOf(to),
            direction == HeroFlightDirection.push
                ? animation.value
                : 1 - animation.value,
          )!,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: child,
    );
    final tag = this.tag;
    if (tag == null) return clipped;
    return Hero(tag: tag, flightShuttleBuilder: _shuttle, child: clipped);
  }
}

/// Where a photo would be, when there is none.
class PhotoPlaceholder extends StatelessWidget {
  const PhotoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(catRadius * 1.5),
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const CatPhoto(null),
    ),
  );
}

/// Decodes [file] at [width]. Until that is done, a smaller copy of it, most
/// often in memory already, takes its place: the one [standIn] pixels wide.
/// [builder] is given the photo, covering its box, and its width over height
/// once that is known.
class DecodedPhoto extends StatefulWidget {
  const DecodedPhoto(
    this.file, {
    super.key,
    required this.width,
    required this.builder,
    this.standIn = gridPhotoWidth,
  });

  final File file;
  final int width;
  final int standIn;
  final Widget Function(BuildContext context, Widget photo, double? aspect)
  builder;

  @override
  State<DecodedPhoto> createState() => _DecodedPhotoState();
}

class _DecodedPhotoState extends State<DecodedPhoto> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener((info, synchronous) {
    final aspect = info.image.width / info.image.height;
    info.dispose();
    _set(() {
      _aspect = aspect;
      _ready = true;
    }, synchronous);
  }, onError: (_, _) => _set(() => _failed = true, false));

  /// The smaller copy, wanted only while the photo itself is not [_ready].
  ImageStream? _small;
  late final _smallListener = ImageStreamListener((info, synchronous) {
    final aspect = info.image.width / info.image.height;
    info.dispose();
    _set(() => _aspect ??= aspect, synchronous);
  }, onError: (_, _) {});

  double? _aspect;
  bool _ready = false;
  bool _failed = false;

  void _set(VoidCallback change, bool synchronous) {
    if (synchronous) {
      change();
    } else if (mounted) {
      setState(change);
    }
  }

  ImageStream _decode(int width) => ResizeImage(
    FileImage(widget.file),
    width: width,
  ).resolve(createLocalImageConfiguration(context));

  void _resolve() {
    final stream = _decode(widget.width);
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _small?.removeListener(_smallListener);
    _small = null;
    _aspect = null;
    _ready = false;
    _failed = false;
    _stream = stream..addListener(_listener);
    if (!_ready) {
      _small = _decode(widget.standIn)..addListener(_smallListener);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(DecodedPhoto old) {
    super.didUpdateWidget(old);
    _resolve();
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _small?.removeListener(_smallListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    CatPhoto(
      widget.file,
      cacheWidth: _ready || _failed ? widget.width : widget.standIn,
    ),
    _aspect,
  );
}
