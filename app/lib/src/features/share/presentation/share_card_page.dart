import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/cat_photo.dart';
import '../../../localization/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../data/card_image.dart';
import '../data/card_sharer.dart';
import '../data/share_choices_repository.dart';
import 'photo_framing.dart';
import 'share_card.dart';

/// How long the photo gets to be decoded before sharing gives up.
const photoPatience = Duration(seconds: 10);

/// The longest message that can be put on a card.
const maxShareMessageLength = 100;

/// The photo as decoded for the card: big enough to cover its width, and no
/// bigger than it has to be.
ImageProvider _decoded(SharePhoto photo) => ResizeImage(
  FileImage(photo.file),
  width: 2160,
  height: 1920,
  policy: ResizeImagePolicy.fit,
);

/// The photo with pixels to spare for zooming in: a camera's 12 million at
/// most, about 50 MB.
ImageProvider _decodedLarge(SharePhoto photo) => ResizeImage(
  FileImage(photo.file),
  width: 4096,
  height: 4096,
  policy: ResizeImagePolicy.fit,
);

/// A preview of the cat's card, what to put on it, and a Share button. The
/// card is drawn here, made into an image on the device, and handed to the
/// share sheet; it is never uploaded.
class ShareCardPage extends ConsumerStatefulWidget {
  const ShareCardPage({
    super.key,
    required this.data,
    this.initialPhoto,
    this.image,
    this.largeImage,
    this.render,
  });

  final ShareCardData data;

  /// The encounter whose photo is on the card at first; the newest if null.
  final String? initialPhoto;

  /// For tests; defaults to the photo's file.
  final ImageProvider Function(SharePhoto)? image;

  /// For tests; the photo decoded for zooming in. Defaults to the file, or
  /// to [image] where that is given.
  final ImageProvider Function(SharePhoto)? largeImage;

  /// For tests; defaults to [renderCardPng].
  final Future<Uint8List> Function(RenderRepaintBoundary)? render;

  @override
  ConsumerState<ShareCardPage> createState() => _ShareCardPageState();
}

class _ShareCardPageState extends ConsumerState<ShareCardPage> {
  final _boundary = GlobalKey();
  final _chosenThumb = GlobalKey();
  final _message = TextEditingController();
  final _messageFocus = FocusNode();
  final _fieldKey = GlobalKey();
  final _photoKey = GlobalKey();

  late SharePhoto _photo;

  /// The photo the large decode is of.
  SharePhoto? _large;
  late ImageProvider _image;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  /// Done when [_image] is decoded, or has failed to be.
  late Completer<void> _ready;

  /// The size [_image] is decoded at, once known.
  Size? _imageSize;

  /// The larger decode, once wanted, and when it is in [_image] or has failed.
  ImageStream? _largeStream;
  ImageStreamListener? _largeListener;
  Future<void>? _sharpening;

  Alignment _alignment = Alignment.center;
  double _zoom = 1;

  /// The size of the photo's space on the card.
  Size _box = Size.zero;

  /// Two fingers are on the photo, so the page holds still.
  bool _pinching = false;

  final _details = {...defaultShareDetails};

  /// The details changed here, which what was remembered must not undo.
  final _touched = <ShareDetail>{};
  bool _withMessage = false;
  bool _sharing = false;
  bool _wasTyping = false;

  @override
  void initState() {
    super.initState();
    _photo = widget.data.photos.firstWhere(
      (p) => p.id == widget.initialPhoto,
      orElse: () => widget.data.photos.first,
    );
    _messageFocus.addListener(() => setState(() {}));
    unawaited(_loadChoices());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final thumb = _chosenThumb.currentContext;
      if (mounted && thumb != null) {
        // Only the row of thumbnails moves, not the page.
        Scrollable.of(thumb).position
            .ensureVisible(thumb.findRenderObject()!, alignment: 0.5);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream == null) {
      _resolve(_photo);
      precacheImage(
        const AssetImage('assets/icon/icon.png'),
        context,
        onError: (_, _) {},
      );
    }
  }

  /// Starts decoding [photo], the chosen one from now on.
  void _resolve(SharePhoto photo) {
    _release();
    _photo = photo;
    _image = (widget.image ?? _decoded)(_photo);
    final ready = _ready = Completer<void>();
    // Nobody may be waiting when it fails.
    ready.future.ignore();
    _imageSize = null;
    var synchronously = true;
    void set(VoidCallback change) {
      if (synchronously) {
        change();
      } else if (mounted) {
        setState(change);
      }
    }

    _listener = ImageStreamListener(
      (info, _) {
        final size = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
        info.dispose();
        if (!ready.isCompleted) ready.complete();
        set(() => _imageSize = size);
      },
      onError: (error, stack) {
        if (!ready.isCompleted) ready.completeError(error, stack);
      },
    );
    _stream = _image.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener!);
    synchronously = false;
  }

  /// Lets go of the photo's decodes, and of the memory of the large one.
  void _release() {
    if (_listener case final listener?) _stream?.removeListener(listener);
    if (_largeListener case final listener?) {
      _largeStream?.removeListener(listener);
      unawaited(
        (widget.largeImage ?? widget.image ?? _decodedLarge)(_large!).evict(),
      );
    }
    _listener = _largeListener = null;
    _sharpening = null;
  }

  /// Once the card shows the photo bigger than it was decoded, decodes it
  /// larger, keeping what there is until that is done.
  void _sharpen() {
    final size = _imageSize;
    if (!mounted || _sharpening != null || size == null) return;
    if (_box.isEmpty || coverScale(_box, size) * _zoom <= 1) return;
    final photo = _large = _photo;
    final image = (widget.largeImage ?? widget.image ?? _decodedLarge)(photo);
    final done = Completer<void>();
    _sharpening = done.future;
    _largeListener = ImageStreamListener(
      (info, _) {
        final size = Size(
          info.image.width.toDouble(),
          info.image.height.toDouble(),
        );
        info.dispose();
        if (!done.isCompleted) done.complete();
        if (mounted) {
          setState(() {
            _image = image;
            _imageSize = size;
          });
        }
      },
      // The smaller one stays.
      onError: (_, _) {
        if (!done.isCompleted) done.complete();
      },
    );
    _largeStream = image.resolve(createLocalImageConfiguration(context))
      ..addListener(_largeListener!);
  }

  /// Puts what was at [from] on the card at [to], [factor] times as big.
  void _reframe(Offset from, Offset to, double factor) {
    final size = _imageSize;
    if (size == null) return;
    setState(() {
      final (zoom, alignment) = reframe(
        box: _box,
        image: size,
        zoom: _zoom,
        alignment: _alignment,
        from: from,
        to: to,
        factor: factor,
      );
      _zoom = zoom;
      _alignment = alignment;
    });
    _sharpen();
  }

  void _resetFraming() => setState(() {
    _zoom = 1;
    _alignment = Alignment.center;
  });

  @override
  void dispose() {
    _release();
    _message.dispose();
    _messageFocus.dispose();
    super.dispose();
  }

  void _choose(SharePhoto photo) {
    if (photo.id == _photo.id) return;
    setState(() {
      _resolve(photo);
      _zoom = 1;
      _alignment = Alignment.center;
      _pinching = false;
    });
  }

  /// Takes up the ticks of last time. The card works without them.
  Future<void> _loadChoices() async {
    try {
      final saved = await ref.read(shareChoicesRepositoryProvider).load();
      if (!mounted) return;
      setState(() {
        for (final d in ShareDetail.values) {
          if (_touched.contains(d)) continue;
          saved.contains(d) ? _details.add(d) : _details.remove(d);
        }
      });
    } catch (_) {
      // The defaults stand.
    }
  }

  Future<void> _tick(ShareDetail detail, bool on) async {
    setState(() {
      _touched.add(detail);
      on ? _details.add(detail) : _details.remove(detail);
    });
    try {
      await ref.read(shareChoicesRepositoryProvider).save({..._details});
    } catch (_) {
      // Not remembered, then.
    }
  }

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sharer = ref.read(cardSharerProvider);
    final name = widget.data.name.trim();
    FocusScope.of(context).unfocus();
    setState(() => _sharing = true);
    try {
      await _ready.future.timeout(photoPatience);
      // As sharp as it is going to be.
      await _sharpening?.timeout(photoPatience, onTimeout: () {});
      if (!mounted) return;
      // A frame after any change, so the picture shows what the card shows.
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final png = await (widget.render ?? renderCardPng)(boundary);
      await sharer.share(
        png,
        text: name.isEmpty ? l10n.shareMessageNoName : l10n.shareMessage(name),
      );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.shareFailed)));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  /// The photo as it can be framed: dragged, pinched, and put back with a
  /// double tap.
  Widget _framable(AppLocalizations l10n, Size box, Widget photo) {
    _box = box;
    final size = _imageSize;
    if (size == null || box.isEmpty) return photo;
    String percent(double zoom) =>
        '${(zoom.clamp(1.0, maxPhotoZoom) * 100).round()}%';
    void step(double factor) =>
        _reframe(box.center(Offset.zero), box.center(Offset.zero), factor);
    return Semantics(
      container: true,
      image: true,
      label: l10n.shareZoomLabel,
      value: percent(_zoom),
      increasedValue: percent(_zoom * 1.25),
      decreasedValue: percent(_zoom / 1.25),
      onIncrease: () => step(1.25),
      onDecrease: () => step(1 / 1.25),
      child: KeyedSubtree(
        key: const ValueKey('share-photo'),
        child: SizedBox(key: _photoKey, child: photo),
      ),
    );
  }

  Widget _preview(AppLocalizations l10n) => Center(
    child: FittedBox(
      // A visible card surface; the image itself is only the boundary
      // inside it.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CatColors.lightCard,
          borderRadius: BorderRadius.circular(40),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 48,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(40),
          child: RepaintBoundary(
            key: _boundary,
            child: ShareCard(
              data: widget.data,
              photo: _photo,
              image: _image,
              details: _details,
              message: _withMessage ? _message.text : '',
              alignment: _alignment,
              zoom: _zoom,
              frame: (box, photo) => _framable(l10n, box, photo),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _thumbnails(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final photos = widget.data.photos;
    // In the middle while they all fit.
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            for (var i = 0; i < photos.length; i++)
              Semantics(
                key: ValueKey('thumb-${photos[i].id}'),
                container: true,
                button: true,
                image: true,
                selected: photos[i].id == _photo.id,
                label: l10n.catPhotoLabel(
                  DateFormat.yMMMd(locale).format(photos[i].time),
                  i + 1,
                  photos.length,
                ),
                onTap: () => _choose(photos[i]),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _choose(photos[i]),
                  child: Container(
                    key: photos[i].id == _photo.id ? _chosenThumb : null,
                    width: 56,
                    height: 56,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(catRadius),
                      border: Border.all(
                        width: 3,
                        color: photos[i].id == _photo.id
                            ? theme.colorScheme.primary
                            : Colors.transparent,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: CatPhoto(photos[i].file, cacheWidth: 160),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _check(String label, bool value, ValueChanged<bool> onChanged) =>
      CheckboxListTile(
        key: ValueKey(label),
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        value: value,
        onChanged: (on) => onChanged(on ?? false),
      );

  Widget _messageField(AppLocalizations l10n) => Padding(
    key: _fieldKey,
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
    child: TextField(
      controller: _message,
      focusNode: _messageFocus,
      autofocus: true,
      maxLength: maxShareMessageLength,
      minLines: 1,
      maxLines: 3,
      keyboardType: TextInputType.text,
      textInputAction: TextInputAction.done,
      textCapitalization: TextCapitalization.sentences,
      // Room for the counter under the field, above the keyboard.
      scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
      decoration: InputDecoration(labelText: l10n.shareMessageLabel),
      onChanged: (_) => setState(() {}),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    // While the message is typed, only the card and the field, so that both
    // fit above the keyboard.
    final typing = _messageFocus.hasFocus && media.viewInsets.bottom > 0;
    if (typing && !_wasTyping) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final field = _fieldKey.currentContext;
        if (mounted && field != null) {
          Scrollable.ensureVisible(field, alignment: 1);
        }
      });
    }
    _wasTyping = typing;
    final available = widget.data.available(l10n, _photo);
    // From the whole screen, so that it keeps its size under the keyboard,
    // and small enough for everything under it to show as well.
    final previewHeight = math.max(
      220.0,
      math.min(
        (media.size.height - media.padding.vertical) * 0.37,
        (media.size.width - 32) / shareCardSize.aspectRatio,
      ),
    );
    final share = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: FilledButton.icon(
        onPressed: _sharing ? null : _share,
        icon: _sharing
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.ios_share),
        label: Text(l10n.shareButton),
      ),
    );
    final labels = {
      ShareDetail.description: l10n.shareOptionDescription,
      ShareDetail.knownSince: l10n.shareOptionKnownSince,
      ShareDetail.neighbourhood: l10n.shareOptionNeighbourhood,
      ShareDetail.health: l10n.shareOptionHealth,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shareCard)),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: PhotoFraming(
                photo: _photoKey,
                spare: () {
                  final size = _imageSize;
                  if (size == null || _box.isEmpty) return Offset.zero;
                  return spareOf(_box, size, _zoom);
                },
                onMove: _reframe,
                onReset: _resetFraming,
                onFingers: (n) {
                  if ((n > 1) != _pinching) setState(() => _pinching = n > 1);
                },
                child: SingleChildScrollView(
                  key: const ValueKey('share-scroll'),
                  physics: _pinching
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                        child: SizedBox(
                          height: previewHeight,
                          child: _preview(l10n),
                        ),
                      ),
                      if (!typing) ...[
                        Text(
                          l10n.shareDragHint,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (widget.data.photos.length > 1) ...[
                          const SizedBox(height: 8),
                          _thumbnails(l10n),
                        ],
                        const SizedBox(height: 4),
                        for (final d in ShareDetail.values)
                          if (available.contains(d))
                            _check(
                              labels[d]!,
                              _details.contains(d),
                              (on) => _tick(d, on),
                            ),
                        _check(
                          l10n.shareOptionMessage,
                          _withMessage,
                          (on) => setState(() => _withMessage = on),
                        ),
                      ],
                      if (_withMessage) _messageField(l10n),
                      // With the keyboard up there is no room to pin it.
                      if (typing) share,
                    ],
                  ),
                ),
              ),
            ),
            if (!typing) share,
          ],
        ),
      ),
    );
  }
}
