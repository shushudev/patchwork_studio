import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/vintage_colors.dart';
import '../../app/theme/vintage_text.dart';
import '../../geometry/edge_finder.dart';
import '../../models/arrangement.dart';
import '../../providers/arrange_provider.dart';
import '../../providers/fabric_provider.dart';
import '../../providers/pieces_provider.dart';
import '../../providers/stitch_provider.dart';
import '../../widgets/felt/fabric_letters.dart';
import '../../widgets/felt/felt_button.dart';
import '../../widgets/felt/felt_dialog.dart';
import 'arrangement_preview.dart';
import 'fit_fabric_dialog.dart';

/// 섞어 보기, 배치안 A/B 담기·불러오기·비교.
class PlanBar extends ConsumerWidget {
  const PlanBar({super.key, this.random});

  /// 테스트에서 섞는 순서를 고정할 때만 준다.
  final Random? random;

  /// 서랍의 천을 조각마다 섞어 놓는다. 맞닿은 조각에는 될 수 있으면 다른 천.
  void _shuffle(WidgetRef ref) {
    final pieces = ref.read(piecesProvider).pieces;
    final picks = shuffleFabrics(
      pieceKeys: [for (final piece in pieces) piece.key],
      fabricIds: [for (final f in ref.read(fabricDrawerProvider).all) f.id],
      neighbors: neighborsFrom([
        for (final edge in ref.read(edgesProvider))
          if (edge.kind == EdgeKind.seam) edge.pieceKeys,
      ]),
      random: random ?? Random(),
    );
    ref.read(arrangeProvider.notifier).replaceAll({
      for (final piece in pieces)
        if (picks[piece.key] case final id?)
          piece.key: FitFabricDialog.startFor(piece, id),
    });
  }

  Future<void> _slotMenu(BuildContext context, WidgetRef ref, String slot) {
    final notifier = ref.read(arrangeProvider.notifier);
    final has = ref.read(arrangeProvider).saved.containsKey(slot);
    return showDialog<void>(
      context: context,
      builder: (context) => FeltDialog(
        title: '배치안 $slot',
        seed: 50 + slot.codeUnitAt(0),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('닫기'),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (has) ...[
              SizedBox(
                height: 220,
                child: ArrangementPreview(
                  fills: ref.read(arrangeProvider).saved[slot]!,
                ),
              ),
              const SizedBox(height: 12),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '아직 담아 둔 배치가 없어요. 마음에 드는 배치를 담아 두고 나중에 비교해 보세요.',
                  style: VintageText.handNote.copyWith(fontSize: 18),
                ),
              ),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.end,
              children: [
                if (has)
                  OutlinedButton.icon(
                    key: Key('plan-load-$slot'),
                    onPressed: () {
                      notifier.loadSlot(slot);
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.download_rounded),
                    label: Text('$slot 불러오기'),
                  ),
                FeltButton(
                  key: Key('plan-save-$slot'),
                  label: has ? '지금 배치로 바꾸기' : '지금 배치 담기',
                  color: VintageColors.sage,
                  onPressed: () {
                    notifier.saveSlot(slot);
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(arrangeProvider.select((s) => s.saved));
    final canCompare = arrangementSlots.every(saved.containsKey);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FeltButton(
          key: const Key('plan-shuffle'),
          label: '섞어 보기',
          icon: Icons.shuffle_rounded,
          color: VintageColors.mustard,
          onPressed: () => _shuffle(ref),
        ),
        const SizedBox(width: 10),
        for (final slot in arrangementSlots) ...[
          _SlotChip(
            slot: slot,
            filled: saved.containsKey(slot),
            onTap: () => _slotMenu(context, ref, slot),
          ),
          const SizedBox(width: 6),
        ],
        IconButton(
          key: const Key('plan-compare'),
          tooltip: 'A와 B 비교하기',
          onPressed: canCompare ? () => showCompareDialog(context) : null,
          icon: const Icon(Icons.compare_rounded),
        ),
      ],
    );
  }
}

/// 배치안 칸. 담아 두었으면 천 조각처럼 채워져 보인다.
class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.slot,
    required this.filled,
    required this.onTap,
  });

  final String slot;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '배치안 $slot',
      child: GestureDetector(
        key: Key('plan-slot-$slot'),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: filled
                ? Color.lerp(
                    VintageColors.dustyRose,
                    VintageColors.linenLight,
                    0.35,
                  )
                : VintageColors.linenLight,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: filled ? VintageColors.ink : VintageColors.kraftDeep,
              width: 1.5,
            ),
          ),
          child: Text(slot, style: VintageText.heading.copyWith(fontSize: 20)),
        ),
      ),
    );
  }
}

/// 배치안 A와 B를 나란히 놓고 하나를 고른다.
Future<void> showCompareDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final saved = ref.read(arrangeProvider).saved;
      return FeltDialog(
        title: 'A와 B, 어느 쪽이 좋아요?',
        seed: 63,
        maxWidth: 960,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('더 고민할래요'),
          ),
        ],
        child: Row(
          children: [
            for (final slot in arrangementSlots)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      FabricLetters(slot, fontSize: 30, seed: slot.hashCode),
                      SizedBox(
                        height: 340,
                        child: ArrangementPreview(fills: saved[slot]!),
                      ),
                      const SizedBox(height: 8),
                      FeltButton(
                        key: Key('plan-pick-$slot'),
                        label: '$slot로 할래요',
                        color: VintageColors.sage,
                        onPressed: () {
                          ref.read(arrangeProvider.notifier).loadSlot(slot);
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    },
  ),
);
