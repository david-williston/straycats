import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/app_theme.dart';
import '../domain/cat.dart';
import 'cat_name_title.dart';
import 'encounter_photo.dart';
import 'photo_slideshow.dart';

const _zoomDuration = Duration(milliseconds: 300);

/// Opens [page] as if zooming in: the dark fades in while the photo grows
/// from its place, and back again on closing. At once with reduced motion.
Route<void> photoFullScreenRoute(
  BuildContext context,
  PhotoFullScreenPage page,
) {
  final duration = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : _zoomDuration;
  return PageRouteBuilder<void>(
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

/// A cat's photos as large as the screen allows, dark around them, with pinch
/// to zoom. It shares [photo] with the cat card, so it opens on the photo
/// shown there and leaves the card on the one it ends on. A tap closes it.
class PhotoFullScreenPage extends ConsumerWidget {
  const PhotoFullScreenPage({
    super.key,
    required this.cat,
    required this.photo,
    required this.standInWidth,
    this.ownerUid,
    this.heroTag,
  });

  final Cat cat;
  final ShownPhoto photo;
  final int standInWidth;
  final String? ownerUid;
  final Object? heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = watchCat(ref, cat, ownerUid);
    return Theme(
      data: darkTheme(),
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          toolbarHeight: catNameBarHeight,
          centerTitle: true,
          leading: const CloseButton(),
          // Balances the close button, so the name is in the middle.
          actions: const [SizedBox(width: kToolbarHeight)],
          title: CatNameTitle(cat: shown, readOnly: ownerUid != null),
        ),
        body: SafeArea(
          top: false,
          child: PhotoSlideshow(
            shown: photo,
            history: shown.history,
            ownerUid: ownerUid,
            heroTag: heroTag,
            standInWidth: standInWidth,
            onClose: () {
              // Once only, however many taps.
              if (ModalRoute.of(context)?.isCurrent ?? false) {
                Navigator.of(context).pop();
              }
            },
          ),
        ),
      ),
    );
  }
}
