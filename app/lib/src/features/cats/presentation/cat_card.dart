import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show mergeSort;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../common_widgets/cat_photo.dart';
import '../../../localization/app_localizations.dart';
import '../../../localization/encounter_labels.dart';
import '../../../theme/app_theme.dart';
import '../../places/domain/place.dart';
import '../../places/presentation/place_map.dart';
import '../../share/domain/announcement.dart';
import '../../share/presentation/share_card.dart';
import '../../share/presentation/share_card_page.dart';
import '../domain/cat.dart';
import '../domain/encounter.dart';
import '../domain/life.dart';
import 'cat_info_cards.dart';
import 'cat_name_title.dart';
import 'cat_tile.dart';
import 'cats_controller.dart';
import 'encounter_details_form.dart';
import 'encounter_photo.dart';
import 'film_strip.dart';
import 'life_badge.dart';
import 'photo_full_screen.dart';
import 'story_widgets.dart';
import '../domain/life_event.dart';
import 'story_actions.dart';
import 'cat_head_button.dart';

/// The cat card: the name in the app bar, the photos as a strip of film (tap
/// the middle one for full screen), two cards, the looks with an Edit button
/// (name and looks, in a sheet) and where the cat was last seen, and its
/// story: every encounter and life entry newest first. The encounter whose
/// photo is in the middle of the strip is marked and has its own Edit button;
/// tapping another shows its photo. A cat-head button floats over the bottom
/// of the page and adds to the story.
///
/// With [ownerUid] it is another person's cat, shown to an admin: read only
/// (no editing, adding, deleting or sharing) and with the owner's photos.
class CatCard extends ConsumerStatefulWidget {
  const CatCard({super.key, required this.cat, this.ownerUid});

  final Cat cat;
  final String? ownerUid;

  bool get readOnly => ownerUid != null;

  @override
  ConsumerState<CatCard> createState() => _CatCardState();
}

class _CatCardState extends ConsumerState<CatCard> {
  final _shown = ShownPhoto();

  ScrollController? _stories;

  /// The empty space before the first story card and after the last one.
  double _room = _margin;
  final _cardKeys = <String, GlobalKey>{};

  /// The encounter marked in the story, if any.
  String? _marked;

  /// What the share card could say as of the last build; null when there is
  /// no photo here.
  ShareCardData? _shareable;

  static const _margin = 16.0;
  static const _storyCardWidth = 176.0;

  @override
  void initState() {
    super.initState();
    _shown.addListener(() => setState(() {}));
  }

  Future<void> _edit(Cat cat, Encounter e) async {
    final l10n = AppLocalizations.of(context);
    var details = e.details;
    final action = await showModalBottomSheet<_EditAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.editEncounter,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (e.place != null)
                        _PlaceSection(
                          place: e.place!,
                          onRemove: () =>
                              Navigator.of(context)
                                  .pop(_EditAction.removePlace),
                        ),
                      EncounterDetailsForm(
                        initial: e.details,
                        onChanged: (d) => details = d,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(_EditAction.delete),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(l10n.delete),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(_EditAction.save),
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    final controller = ref.read(catsControllerProvider.notifier);
    switch (action) {
      case _EditAction.save:
        if (details != e.details) {
          controller.updateEncounter(cat.id, e.withDetails(details));
        }
      case _EditAction.removePlace:
        // Keeps any other edits made in the sheet.
        controller.removePlace(cat.id, e.withDetails(details));
      case _EditAction.delete:
        final sure = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.deleteEncounterTitle),
            content: Text(l10n.deleteEncounterBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        );
        if (sure == true) {
          controller.deleteEncounter(e.id);
        }
    }
  }

  /// The photo of [e], from this person's store or the owner's cache.
  File? _photo(Encounter e) => watchPhoto(ref, e, widget.ownerUid).value;

  Object get _heroTag => CatTile.heroTag(widget.cat, widget.ownerUid);

  void _openFullScreen(int standInWidth) {
    Navigator.of(context).push(
      photoFullScreenRoute(
        context,
        PhotoFullScreenPage(
          cat: widget.cat,
          photo: _shown,
          standInWidth: standInWidth,
          ownerUid: widget.ownerUid,
          heroTag: _heroTag,
        ),
      ),
    );
  }

  /// Scrolls the story sideways, if it has to, until the card of the
  /// encounter [id] is in view. The page itself does not move.
  /// Under another page it is there at once.
  void _reveal(String id) {
    final card = _cardKeys[id]?.currentContext?.findRenderObject();
    final stories = _stories;
    if (card == null || stories == null || !stories.hasClients) return;
    final viewport = RenderAbstractViewport.of(card);
    final position = stories.position;
    // The offsets with the card at the left edge and at the right one.
    final left = viewport.getOffsetToReveal(card, 0, axis: Axis.horizontal);
    final right = viewport.getOffsetToReveal(card, 1, axis: Axis.horizontal);
    var to = position.pixels;
    if (to > left.offset) to = left.offset - _margin;
    if (to < right.offset) to = right.offset + _margin;
    to = to.clamp(position.minScrollExtent, position.maxScrollExtent);
    if (to == position.pixels) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true) ||
        MediaQuery.disableAnimationsOf(context)) {
      stories.jumpTo(to);
    } else {
      stories.animateTo(
        to,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// What may go on the share card: the photos that are here to put on it,
  /// newest first, the looks, when the cat was first met, the latest
  /// neighbourhood by name only, whether the story says it was sterilised,
  /// vaccinated or checked over, and what it has to announce. No notes and no
  /// places beyond that name. Null when there is no photo here.
  ShareCardData? _shareData(Cat cat) {
    final history = cat.history;
    final photos = [
      for (final e in history)
        if (_photo(e) case final file?)
          SharePhoto(
            id: e.id,
            file: file,
            time: e.time,
            conditions: e.details.conditions,
            care: e.details.care,
          ),
    ];
    if (photos.isEmpty) return null;
    final now = DateTime.now();
    final past = cat.life.events.where((e) => !e.on.isInFuture(now)).toList();
    bool had(HealthKind kind) =>
        past.any((e) => e.type == LifeEventType.health && e.kind == kind);
    return ShareCardData(
      name: cat.name,
      photos: photos,
      sex: cat.sex,
      hair: cat.hair,
      colour: cat.colour,
      knownSince: cat.firstMet,
      neighbourhood: history
          .map((e) => e.place?.neighbourhood)
          .nonNulls
          .firstOrNull,
      sterilised: past.any((e) => e.type == LifeEventType.sterilised),
      vaccinated: had(HealthKind.vaccination),
      checkedUp: had(HealthKind.checkup),
      announcements: announcementsFor(cat, now: now),
    );
  }

  /// Opens the share screen on the photo in the middle of the strip, on the
  /// announcement [occasion] if it is asked for.
  void _share(ShareCardData data, {AnnouncementKind? occasion}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShareCardPage(
          data: data,
          initialPhoto: _shown.id,
          occasion: occasion,
        ),
      ),
    );
  }

  /// After [event] was added to the story of [cat]: if it is news that can go
  /// on a card, offers to share it. It never shares by itself.
  void _offerToShare(Cat cat, LifeEvent event) {
    if (!mounted || _shareable == null) return;
    final kind = switch (event.type) {
      LifeEventType.missing => AnnouncementKind.missing,
      LifeEventType.found => AnnouncementKind.found,
      LifeEventType.sterilised => AnnouncementKind.sterilised,
      LifeEventType.health when event.kind == HealthKind.vaccination =>
        AnnouncementKind.vaccinated,
      _ => null,
    };
    if (kind == null) return;
    final after = cat.copyWith(
      events: [...cat.events.where((e) => e.id != event.id), event],
    );
    // Not when the card would announce some other entry, or none.
    final offered = announcementsFor(after)
        .any((a) => a.kind == kind && a.event.id == event.id);
    if (!offered) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.storyAdded),
          // Goes by itself, so it does not stay over the page.
          persist: false,
          duration: const Duration(seconds: 8),
          action: SnackBarAction(
            label: l10n.storyShareNews,
            onPressed: () {
              final data = _shareable;
              if (mounted && data != null) _share(data, occasion: kind);
            },
          ),
        ),
      );
  }

  Future<void> _addToStory(Cat cat) async {
    final event = await addToStory(context, ref, cat);
    if (event != null) _offerToShare(cat, event);
  }

  /// The entries of the story, newest first: encounters (by [index] into
  /// the cat's history) and the entries of its life, on one timeline.
  List<_StoryItem> _story(Cat cat, List<Encounter> history) {
    final items = [
      for (var i = 0; i < history.length; i++)
        _StoryItem(history[i].time, index: i),
      // Newest first, also among those of one day.
      for (final e in cat.life.events.reversed)
        _StoryItem(e.on.start, event: e),
    ];
    // Keeps the order of those at the same time, which a plain sort may not.
    mergeSort(items, compare: (a, b) => b.when.compareTo(a.when));
    return items;
  }

  Widget _storyCard(
    Cat cat,
    _StoryItem item,
    ThemeData theme,
    AppLocalizations l10n,
    String locale,
  ) {
    final ev = item.event;
    if (ev == null) {
      return _encounterCard(cat, item.index!, theme, l10n, locale);
    }
    return StoryEventCard(
      event: ev,
      conflicted: cat.life.inConflict(ev),
      sex: cat.sex,
      onTap: widget.readOnly
          ? null
          : () => editStoryEntry(context, ref, cat, ev),
    );
  }

  /// One encounter of the timeline: its photo, date, place and details. A tap
  /// shows its photo in the strip; the marked one has an Edit button in the
  /// corner, whose room beside the date every card keeps, so that the story's
  /// height does not change.
  Widget _encounterCard(
    Cat cat,
    int i,
    ThemeData theme,
    AppLocalizations l10n,
    String locale,
  ) {
    final e = cat.history[i];
    final selected = e.id == _marked;
    return SizedBox(
      key: _cardKeys.putIfAbsent(e.id, GlobalKey.new),
      width: _storyCardWidth,
      child: Card(
        semanticContainer: false,
        color: selected ? theme.colorScheme.surfaceContainerHighest : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(catRadius),
          side: BorderSide(
            width: selected ? 2 : 1,
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
          ),
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Semantics(
              container: true,
              button: true,
              selected: selected,
              child: InkWell(
                onTap: () => _shown.show(e.id),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Small: it only says there is a photo, which the strip
                      // shows.
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox.square(
                              dimension: 32,
                              child: CatPhoto(_photo(e), cacheWidth: 160),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: widget.readOnly ? 0 : 24,
                              ),
                              child: Text(
                                DateFormat.yMMMd(locale).format(e.time),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (e.place != null)
                        _PlaceLine(
                          e.place!.neighbourhood ?? l10n.placeAroundUnnamed,
                        ),
                      if (e.details.summary(l10n).isNotEmpty)
                        Text(
                          e.details.summary(l10n),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      if (e.details.note.isNotEmpty)
                        Text(
                          e.details.note,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (selected && !widget.readOnly)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  iconSize: 18,
                  color: theme.colorScheme.primary,
                  tooltip: l10n.editEncounter,
                  onPressed: () => _edit(cat, e),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// The story, sideways. With the cat head over the page there is room
  /// before the first card and after the last, so that any card can be slid
  /// out from under it; it starts with the first at the edge.
  Widget _storyRow(List<Widget> cards, double width) {
    final room = widget.readOnly
        ? _margin
        : (width + catHeadSize.width) / 2 + 8;
    final stories = _stories ??= ScrollController(
      initialScrollOffset: room - _margin,
    );
    final grown = room - _room;
    _room = room;
    // The screen turned: the same cards stay in view.
    if (grown != 0 && stories.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && stories.hasClients) {
          stories.jumpTo(math.max(0, stories.offset + grown));
        }
      });
    }
    return SingleChildScrollView(
      controller: stories,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.fromLTRB(room, 0, room, 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var n = 0; n < cards.length; n++)
              Padding(
                padding: EdgeInsets.only(left: n == 0 ? 0 : 8),
                child: cards[n],
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _shown.dispose();
    _stories?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final cat = watchCat(ref, widget.cat, widget.ownerUid);
    final history = cat.history;
    _shown.sync(history);
    final marked = _shown.id;
    if (marked != _marked) {
      _marked = marked;
      if (marked != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _reveal(marked);
        });
      }
    }
    final story = _story(cat, history);
    // Only your own cats: an admin's read-only view never shares.
    _shareable = widget.readOnly ? null : _shareData(cat);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: catNameBarHeight,
        centerTitle: true,
        title: CatNameTitle(cat: cat, readOnly: widget.readOnly),
        actions: [
          if (_shareable case final data?)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: l10n.shareCard,
              onPressed: () => _share(data),
            ),
        ],
      ),
      // The page has no text fields: a keyboard over a sheet leaves it be.
      resizeToAvoidBottomInset: false,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: widget.readOnly
          ? null
          : CatHeadButton(
              label: l10n.storyAdd,
              onPressed: () => _addToStory(cat),
            ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilmStrip(
                  shown: _shown,
                  history: history,
                  ownerUid: widget.ownerUid,
                  height: (constraints.maxHeight * 0.49).clamp(200.0, 480.0),
                  heroTag: _heroTag,
                  onOpen: history.isEmpty ? null : _openFullScreen,
                ),
                if (cat.life.state != LifeState.known)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: LifeBadge(cat: cat),
                    ),
                  ),
                CatInfoCards(cat: cat, readOnly: widget.readOnly),
                StorySection(
                  cat: cat,
                  readOnly: widget.readOnly,
                  onAdded: (event) => _offerToShare(cat, event),
                ),
                _storyRow([
                  for (final item in story)
                    _storyCard(cat, item, theme, l10n, locale),
                ], constraints.maxWidth),
                // So that the page can scroll clear of the cat head.
                if (!widget.readOnly) SizedBox(height: catHeadSize.height + 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _EditAction { save, removePlace, delete }

/// An entry of the card's timeline: an encounter ([index] into the cat's
/// history) or a [event] of its story, at [when].
class _StoryItem {
  const _StoryItem(this.when, {this.index, this.event});

  final DateTime when;
  final int? index;
  final LifeEvent? event;
}

/// A small place icon and a neighbourhood name, on an encounter's tile.
class _PlaceLine extends StatelessWidget {
  const _PlaceLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.place_outlined,
          size: 14,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 2),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// In the edit sheet: where the encounter was, read only, as text and an
/// approximate-area map.
class _PlaceSection extends StatelessWidget {
  const _PlaceSection({required this.place, required this.onRemove});

  final Place place;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final name = place.neighbourhood;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.place_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name == null
                      ? l10n.placeAroundUnnamed
                      : l10n.placeAround(name),
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PlaceMap(areas: [place.area], height: 160),
          const SizedBox(height: 4),
          Text(
            l10n.placePrivacyNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onRemove,
              icon: const Icon(Icons.location_off_outlined),
              label: Text(l10n.removePlace),
            ),
          ),
        ],
      ),
    );
  }
}
