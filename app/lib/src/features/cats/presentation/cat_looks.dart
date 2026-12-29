import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../localization/app_localizations.dart';
import '../../../localization/life_labels.dart';
import '../domain/cat.dart';
import '../domain/cat_traits.dart';
import 'cats_controller.dart';

/// On the cat card: a quiet line with what is known of the cat ("Female ·
/// short hair · tabby"), and nothing when nothing is. It is edited with
/// [editCat].
class CatLooksLine extends StatelessWidget {
  const CatLooksLine({super.key, required this.cat});

  final Cat cat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final line = catLooksSummary(l10n, cat.sex, cat.hair, cat.colour);
    if (line == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Text(
        line,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A sheet with the name, then Sex, Hair and Colour as choice chips, each
/// with "Not sure" selected until something is chosen. A choice is saved at
/// once; the trimmed name is saved when the sheet closes, however it closes,
/// if it was changed. Nothing is ever required.
Future<void> editCat(BuildContext context, Cat cat) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => _EditCatSheet(catId: cat.id, name: cat.name),
    );

class _EditCatSheet extends ConsumerStatefulWidget {
  const _EditCatSheet({required this.catId, required this.name});

  final String catId;

  /// The name when the sheet opened.
  final String name;

  @override
  ConsumerState<_EditCatSheet> createState() => _EditCatSheetState();
}

class _EditCatSheetState extends ConsumerState<_EditCatSheet> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _saveName() {
    final name = _name.text.trim();
    if (name == widget.name) return;
    ref.read(catsControllerProvider.notifier).rename(widget.catId, name);
  }

  Widget _row<T>(
    BuildContext context,
    String label,
    List<T> values,
    T? current,
    String Function(T) name,
    ValueChanged<T?> onChanged,
  ) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text(l10n.catNotSure),
              selected: current == null,
              onSelected: (_) => onChanged(null),
            ),
            for (final v in values)
              ChoiceChip(
                label: Text(name(v)),
                selected: current == v,
                onSelected: (_) => onChanged(v),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catId = widget.catId;
    final cat = ref
        .watch(catsControllerProvider)
        .value
        ?.where((c) => c.id == catId)
        .firstOrNull;
    if (cat == null) return const SizedBox.shrink();
    final controller = ref.read(catsControllerProvider.notifier);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _saveName();
      },
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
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
                        // Room for the floating label, which the scroll view
                        // would otherwise clip.
                        const SizedBox(height: 8),
                        TextField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: InputDecoration(
                            labelText: l10n.name,
                            hintText: l10n.giveCatAName,
                          ),
                          onSubmitted: (_) => Navigator.of(context).pop(),
                        ),
                        _row<CatSex>(
                          context,
                          l10n.catSexLabel,
                          CatSex.values,
                          cat.sex,
                          (s) => catSexName(l10n, s),
                          (v) =>
                              controller.setLooks(catId, setSex: true, sex: v),
                        ),
                        _row<CatHair>(
                          context,
                          l10n.catHairLabel,
                          CatHair.values,
                          cat.hair,
                          (h) => catHairName(l10n, h),
                          (v) => controller.setLooks(
                            catId,
                            setHair: true,
                            hair: v,
                          ),
                        ),
                        _row<CatColour>(
                          context,
                          l10n.catColourLabel,
                          CatColour.values,
                          cat.colour,
                          (c) => catColourName(l10n, c),
                          (v) => controller.setLooks(
                            catId,
                            setColour: true,
                            colour: v,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.done),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
