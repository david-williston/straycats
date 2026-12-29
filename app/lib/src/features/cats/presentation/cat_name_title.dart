import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../domain/cat.dart';
import 'cats_controller.dart';

/// The cat as it is now, so edits and deletes show at once. Another person's
/// cat ([ownerUid]) stays as it was given.
Cat watchCat(WidgetRef ref, Cat cat, String? ownerUid) => ownerUid != null
    ? cat
    : ref
              .watch(catsControllerProvider)
              .value
              ?.where((c) => c.id == cat.id)
              .firstOrNull ??
          cat;

/// The height of an app bar with a cat's name in it: room for the script
/// face's tall letters.
const catNameBarHeight = 68.0;

/// The name as an app bar title, on one line: a long one shrinks, then is cut
/// short. A cat with none has a quiet prompt instead. The app bar makes it a
/// header for screen readers.
class CatNameTitle extends StatelessWidget {
  const CatNameTitle({super.key, required this.cat, required this.readOnly});

  final Cat cat;
  final bool readOnly;

  /// The width the text is laid out in before it is shrunk to the bar.
  static const _widest = 360.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final named = cat.name.isNotEmpty;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _widest),
        child: Text(
          named
              ? cat.name
              : readOnly
              ? l10n.shareCardNoName
              : l10n.giveCatAName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: named
              ? catNameStyle(theme.colorScheme)
              : theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
        ),
      ),
    );
  }
}
