// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';
import '../sheets/parking_alternatives_sheet.dart';
import '../sheets/plan_b_trigger_sheet.dart';
import '../widgets/planb_icons.dart';
import '../widgets/responsive_center.dart';

/// Tab 1: Dedicated consumer Plan B assistant screen (**일정 플랜B 도우미**).
///
/// Preserves the user's draft prompt cleanly across tab switches inside
/// `StatefulShellRoute.indexedStack`.
class PlanBStudioScreen extends ConsumerStatefulWidget {
  const PlanBStudioScreen({super.key});

  @override
  ConsumerState<PlanBStudioScreen> createState() => _PlanBStudioScreenState();
}

class _PlanBStudioScreenState extends ConsumerState<PlanBStudioScreen> {
  final TextEditingController _promptController = TextEditingController();

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _applyExamplePrompt(String prompt) {
    _promptController.text = prompt;
    final notifier = ref.read(tripControllerProvider.notifier);
    final current = ref.read(tripControllerProvider).selectedTriggers;
    if (prompt.contains('비 오')) {
      notifier.setTriggers(<TriggerVariableChip>{
        ...current,
        TriggerVariableChip.rain,
      });
    } else if (prompt.contains('대기')) {
      notifier.setTriggers(<TriggerVariableChip>{
        ...current,
        TriggerVariableChip.closedOrWait,
      });
    } else if (prompt.contains('체력')) {
      notifier.setTriggers(<TriggerVariableChip>{
        ...current,
        TriggerVariableChip.lowEnergy,
      });
    }
    setState(() {});
  }

  Future<void> _submitDraft() async {
    final notifier = ref.read(tripControllerProvider.notifier);
    final raw = _promptController.text.trim();
    await notifier.generatePlanBPatch(userPrompt: raw.isEmpty ? null : raw);
    if (!mounted) return;
    final updated = ref.read(tripControllerProvider);
    if (updated.hasPendingPatch) {
      context.push(AppRoutes.patchReview);
    } else if (updated.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(updated.errorMessage!)),
      );
    }
  }

  void _handleSituationTap(
    TriggerVariableChip chip,
    List<TimelineEvent> dayEvents,
  ) {
    if (chip == TriggerVariableChip.parkingAlternative) {
      final target = dayEvents.cast<TimelineEvent?>().firstWhere(
            (e) => e != null && !e.isLocked,
            orElse: () => dayEvents.isNotEmpty ? dayEvents.first : null,
          );
      if (target != null) {
        ParkingAlternativesSheet.show(context, targetEvent: target);
      }
      return;
    }
    ref.read(tripControllerProvider.notifier).toggleTrigger(chip);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final trip = state.activeTrip;
    final dayEvents = state.dayEvents;
    final nextLock = _findNextLock(dayEvents);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppTokens.spaceLg,
        title: Row(
          children: <Widget>[
            const PlanBBrandMark(size: 30),
            const SizedBox(width: AppTokens.spaceSm + 2),
            const Expanded(
              child: Text(
                '일정 플랜B 도우미',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.spaceLg,
              AppTokens.spaceMd,
              AppTokens.spaceLg,
              AppTokens.spaceXl,
            ),
            children: <Widget>[
              if (state.hasPendingPatch) ...<Widget>[
                _PendingPatchResumeBanner(
                  onTap: () => context.push(AppRoutes.patchReview),
                ),
                const SizedBox(height: AppTokens.spaceLg),
              ],
              // Natural-language input card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTokens.spaceLg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '어떤 변수로 일정을 바꿀까요?',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.35,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '고정 예약(LOCK)은 안전하게 보호하고 이동 가능한 일정만 조정합니다.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      TextField(
                        controller: _promptController,
                        minLines: 2,
                        maxLines: 4,
                        maxLength: 300,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: PlanBTriggerSheet.defaultExamplePrompt,
                          counterText: '',
                          contentPadding: const EdgeInsets.all(AppTokens.spaceMd),
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceXs + 2,
                        children: <Widget>[
                          for (final prompt
                              in PlanBTriggerSheet.quickExamplePrompts)
                            ActionChip(
                              label: Text(
                                prompt,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: colors.textPrimary,
                                ),
                              ),
                              backgroundColor: colors.surfaceMuted,
                              side: BorderSide(color: colors.border),
                              onPressed: () => _applyExamplePrompt(prompt),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                '상황 바로 선택',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm + 2),
              LayoutBuilder(
                builder: (context, constraints) {
                  final chips = TriggerVariableChip.values;
                  final singleColumn =
                      constraints.maxWidth < 290 || textScale > 1.35;
                  if (singleColumn) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (final chip in chips) ...<Widget>[
                          _SituationTile(
                            chip: chip,
                            selected: state.selectedTriggers.contains(chip),
                            onTap: () => _handleSituationTap(chip, dayEvents),
                          ),
                          if (chip != chips.last)
                            const SizedBox(height: AppTokens.spaceSm),
                        ],
                      ],
                    );
                  }
                  return Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _SituationTile(
                              chip: chips[0],
                              selected:
                                  state.selectedTriggers.contains(chips[0]),
                              onTap: () =>
                                  _handleSituationTap(chips[0], dayEvents),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm + 2),
                          Expanded(
                            child: _SituationTile(
                              chip: chips[1],
                              selected:
                                  state.selectedTriggers.contains(chips[1]),
                              onTap: () =>
                                  _handleSituationTap(chips[1], dayEvents),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _SituationTile(
                              chip: chips[2],
                              selected:
                                  state.selectedTriggers.contains(chips[2]),
                              onTap: () =>
                                  _handleSituationTap(chips[2], dayEvents),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm + 2),
                          Expanded(
                            child: _SituationTile(
                              chip: chips[3],
                              selected:
                                  state.selectedTriggers.contains(chips[3]),
                              onTap: () =>
                                  _handleSituationTap(chips[3], dayEvents),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              if (trip != null) ...<Widget>[
                const SizedBox(height: AppTokens.spaceLg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceMd,
                      vertical: AppTokens.spaceMd + 2,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: _ConstraintStat(
                            label: '차종',
                            value: trip.vehicleClass.label,
                            valueColor: colors.textPrimary,
                          ),
                        ),
                        Container(width: 1, height: 28, color: colors.border),
                        Expanded(
                          child: _ConstraintStat(
                            label: '탐색 반경',
                            value: '${trip.searchRadiusKm.toStringAsFixed(0)}km',
                            valueColor: colors.primary,
                          ),
                        ),
                        Container(width: 1, height: 28, color: colors.border),
                        Expanded(
                          child: _ConstraintStat(
                            label: '다음 LOCK',
                            value: nextLock != null
                                ? _formatTime(nextLock.startTime)
                                : '없음',
                            valueColor: nextLock != null
                                ? colors.lockSealFg
                                : colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceLg),
              SizedBox(
                height: AppTokens.kMinDriverTouchHeight,
                child: ElevatedButton.icon(
                  onPressed: state.isLoading ? null : _submitDraft,
                  icon: state.isLoading
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 20),
                  label: const Text(
                    '패치 초안 만들기',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static TimelineEvent? _findNextLock(List<TimelineEvent> events) {
    for (final event in events) {
      if (event.isLocked) return event;
    }
    return null;
  }

  static String _formatTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _PendingPatchResumeBanner extends StatelessWidget {
  const _PendingPatchResumeBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: colors.flexBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd + 2),
          child: Row(
            children: <Widget>[
              Icon(Icons.fact_check_rounded, color: colors.primary, size: 22),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: Text(
                  '검토 중인 패치 초안이 있습니다',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: colors.flexText,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _SituationTile extends StatelessWidget {
  const _SituationTile({
    required this.chip,
    required this.selected,
    required this.onTap,
  });

  final TriggerVariableChip chip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isParking = chip == TriggerVariableChip.parkingAlternative;
    final caption = switch (chip) {
      TriggerVariableChip.rain => '실내 위주 대체',
      TriggerVariableChip.closedOrWait => '가까운 대안 찾기',
      TriggerVariableChip.parkingAlternative => '인근 공영/유료',
      TriggerVariableChip.lowEnergy => '이동 최소화 휴식',
    };

    return Material(
      color: selected && !isParking ? colors.flexBg : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(
          color: selected && !isParking ? colors.primary : colors.border,
          width: selected && !isParking ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd + 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  PlanBTriggerGlyph(
                    chip: chip,
                    size: 22,
                    color: selected && !isParking
                        ? colors.primary
                        : colors.textSecondary,
                  ),
                  if (selected && !isParking)
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.primary,
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm + 2),
              Text(
                chip.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: selected && !isParking
                      ? colors.flexText
                      : colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConstraintStat extends StatelessWidget {
  const _ConstraintStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: AppTokens.tabularFigures,
            ),
          ),
        ],
      ),
    );
  }
}
