import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/modules/settings/reader/reader_groups.dart';
import 'package:mangayomi/modules/settings/reader/reader_switches.dart';
import 'package:mangayomi/modules/manga_reader/reader_labels.dart';
import 'package:mangayomi/modules/manga_reader/widgets/default_reading_mode_rows.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi/modules/reader_common/utils/reader_orientation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/providers/l10n_providers.dart';
import 'package:mangayomi/providers/reader_state_provider.dart';

class MangaDisplaySettings extends ConsumerWidget {
  const MangaDisplaySettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final background = ref.watch(backgroundColorStateProvider);
    return Column(
      children: [
        ShioriSettingsGroup(
          title: l10n.reading_mode,
          children: const [DefaultReadingModeRows()],
        ),
        ShioriSettingsGroup(
          title: l10n.group_screen,
          children: [
            const ReaderSwitchRow(ReaderSwitch.fullScreen),
            const ReaderOrientationRow(),
            const ReaderSwitchRow(ReaderSwitch.keepScreenOn),
            const ReaderScreenBrightnessRow(),
            const ReaderSwitchRow(ReaderSwitch.showPageNumber),
            ShioriValueRow<BackgroundColor>(
              title: l10n.background_color,
              value: background,
              options: [
                for (final color in BackgroundColor.values)
                  ShioriChoice(color, getBackgroundColorName(color, context)),
              ],
              description: background == BackgroundColor.automatic
                  ? l10n.background_from_page_hint
                  : null,
              onChanged: (v) =>
                  ref.read(backgroundColorStateProvider.notifier).set(v),
            ),
          ],
        ),
        const FlashGroup(),
      ],
    );
  }
}

class MangaPagesSettings extends ConsumerWidget {
  const MangaPagesSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pagePreloadAmount = ref.watch(pagePreloadAmountStateProvider);
    return Column(
      children: [
        ShioriSettingsGroup(
          children: [
            ShioriValueRow<ScaleType>(
              title: l10n.scale_type,
              value: ref.watch(scaleTypeStateProvider),
              options: [
                for (final (i, name) in getScaleTypeNames(context).indexed)
                  ShioriChoice(ScaleType.values[i], name),
              ],
              onChanged: (v) =>
                  ref.read(scaleTypeStateProvider.notifier).set(v),
            ),
            const ReaderSwitchRow(ReaderSwitch.cropBorders),
            const SharpenPagesRow(),
            ShioriSliderRow(
              title: l10n.page_preload_amount,
              saveOnEnd: true,
              subtitle: l10n.page_preload_amount_subtitle,
              value: pagePreloadAmount.toDouble(),
              min: 1,
              max: 20,
              divisions: 19,
              defaultValue: 6,
              onReset: () =>
                  ref.read(pagePreloadAmountStateProvider.notifier).set(6),
              resetTooltip: l10n.reset,
              onChanged: (v) => ref
                  .read(pagePreloadAmountStateProvider.notifier)
                  .set(v.round(), end: false),
              onChangeEnd: (v) => ref
                  .read(pagePreloadAmountStateProvider.notifier)
                  .set(v.round()),
            ),
          ],
        ),
        const PageLayoutGroup(),
        const WebtoonGroup(saveOnEnd: true),
      ],
    );
  }
}

class MangaControlsSettings extends ConsumerWidget {
  const MangaControlsSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      children: [
        ShioriSettingsGroup(
          title: l10n.book_taps,
          children: [
            const ReaderSwitchRow(ReaderSwitch.usePageTapZones),
            const TapZoneRows(),
            const DoubleTapRow(),
            ShioriValueRow<int>(
              title: l10n.double_tap_animation_speed,
              value: ref.watch(doubleTapAnimationSpeedStateProvider),
              options: numberedChoices([
                for (var i = 0; i < 3; i++) getAnimationSpeedName(i, context),
              ]),
              onChanged: (v) => ref
                  .read(doubleTapAnimationSpeedStateProvider.notifier)
                  .set(v),
            ),
          ],
        ),
        ShioriSettingsGroup(
          title: l10n.group_turning,
          children: const [
            ReaderSwitchRow(ReaderSwitch.animatePageTransitions),
            ReaderSwitchRow(ReaderSwitch.navigateToPan),
            VolumeKeyRows(),
            HideControlsRow(),
          ],
        ),
      ],
    );
  }
}

class MangaChapterSettings extends StatelessWidget {
  const MangaChapterSettings({super.key});

  @override
  Widget build(BuildContext context) => const ShioriSettingsGroup(
    children: [
      ReaderSwitchRow(ReaderSwitch.skipReadChapters),
      ReaderSwitchRow(ReaderSwitch.skipFilteredChapters),
      ReaderSwitchRow(ReaderSwitch.skipDuplicateChapters),
      ReaderSwitchRow(ReaderSwitch.markDuplicateChaptersRead),
      ReaderSwitchRow(ReaderSwitch.warnMissingChapters),
    ],
  );
}
