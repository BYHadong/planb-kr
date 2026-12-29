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
import '../widgets/planb_icons.dart';

/// Modal bottom sheet for natural-language & trigger-chip Plan B rescheduling.
class PlanBTriggerSheet extends ConsumerStatefulWidget {
  const PlanBTriggerSheet({
    super.key,
    this.focusEvent,
    this.initialPrompt,
  });

  final TimelineEvent? focusEvent;
  final String? initialPrompt;

  static const String defaultExamplePrompt =
      '비 오는데 반납 전까지 실내 밥집으로 바꿔줘';

  static const List<String> quickExamplePrompts = <String>[
    defaultExamplePrompt,
    '대기가 너무 길어서 15분 이내 카페로 바꿔줘',
    '체력이 방전돼서 이동 짧은 실내 휴식으로 조정해줘',
  ];

  static Future<void> show(
    BuildContext context, {
    TimelineEvent? focusEvent,
    String? initialPrompt,
  }) {
    final colors = AppColors.of(context);
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      builder: (_) => PlanBTriggerSheet(
        focusEvent: focusEvent,
        initialPrompt: initialPrompt,
      ),
    );
  }

  @override
  ConsumerState<PlanBTriggerSheet> createState() => _PlanBTriggerSheetState();
}

class _PlanBTriggerSheetState extends ConsumerState<PlanBTriggerSheet> {
  late final TextEditingController _promptController;
  bool _isVoiceActive = false;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(
      text: widget.initialPrompt ?? '',
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _toggleVoiceSimulation() {
    setState(() {
      _isVoiceActive = !_isVoiceActive;
      if (_isVoiceActive && _promptController.text.trim().isEmpty) {
        _promptController.text = PlanBTriggerSheet.defaultExamplePrompt;
        ref
            .read(tripControllerProvider.notifier)
            .toggleTrigger(TriggerVariableChip.rain);
      }
    });
  }

  void _applyExamplePrompt(String prompt) {
    _promptController.text = prompt;
    final notifier = ref.read(tripControllerProvider.notifier);
    if (prompt.contains('비 오')) {
      notifier.setTriggers(<TriggerVariableChip>{
        TriggerVariableChip.rain,
        ...ref.read(tripControllerProvider).selectedTriggers,
      });
    } else if (prompt.contains('대기')) {
      notifier.setTriggers(<TriggerVariableChip>{
        TriggerVariableChip.closedOrWait,
        ...ref.read(tripControllerProvider).selectedTriggers,
      });
    } else if (prompt.contains('체력')) {
      notifier.setTriggers(<TriggerVariableChip>{
        TriggerVariableChip.lowEnergy,
        ...ref.read(tripControllerProvider).selectedTriggers,
      });
    }
    setState(() {});
  }

  Future<void> _submitDraft() async {
    final notifier = ref.read(tripControllerProvider.notifier);
    final rawPrompt = _promptController.text.trim();
    await notifier.generatePlanBPatch(
      focusEvent: widget.focusEvent,
      userPrompt: rawPrompt.isEmpty ? null : rawPrompt,
    );
    if (!mounted) return;

    final router = GoRouter.maybeOf(context);
    final updatedState = ref.read(tripControllerProvider);
    Navigator.of(context).pop();
    if (updatedState.hasPendingPatch && router != null) {
      router.push(AppRoutes.patchReview);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final trip = state.activeTrip;
    final nextLock = _findNextLock(state.dayEvents);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            AppTokens.spaceMd,
            AppTokens.spaceLg,
            AppTokens.spaceLg + viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Row(
                  children: <Widget>[
                    const PlanBBrandMark(size: 34),
                    const SizedBox(width: AppTokens.spaceSm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            widget.focusEvent != null
                                ? 'Plan B 수정'
                                : '자연어 & 변수 리스케줄',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: colors.textPrimary,
                            ),
                          ),
                          if (widget.focusEvent != null)
                            Text(
                              widget.focusEvent!.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (trip != null) ...<Widget>[
                  const SizedBox(height: AppTokens.spaceMd),
                  _ConstraintSpecStrip(
                    vehicleLabel: trip.vehicleClass.label,
                    radiusLabel: '${trip.searchRadiusKm.toStringAsFixed(0)}km',
                    nextLockLabel: nextLock != null
                        ? _formatTime(nextLock.startTime)
                        : '없음',
                    hasNextLock: nextLock != null,
                  ),
                ],
                const SizedBox(height: AppTokens.spaceMd),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: <Widget>[
                    for (final chip in TriggerVariableChip.values)
                      if (chip != TriggerVariableChip.parkingAlternative)
                        _TriggerToggleButton(
                          chip: chip,
                          selected: state.selectedTriggers.contains(chip),
                          onTap: () => ref
                              .read(tripControllerProvider.notifier)
                              .toggleTrigger(chip),
                        ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                // Elevated command input dock
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colors.background,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: _isVoiceActive ? colors.primary : colors.border,
                      width: _isVoiceActive ? 1.6 : 1.0,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: TextField(
                          controller: _promptController,
                          maxLines: 3,
                          minLines: 1,
                          maxLength: 300,
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: PlanBTriggerSheet.defaultExamplePrompt,
                            hintStyle: TextStyle(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                            filled: false,
                            counterText: '',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.spaceSm + 2,
                              vertical: AppTokens.spaceMd - 2,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: AppTokens.kMinDriverTouchHeight - 4,
                        height: AppTokens.kMinDriverTouchHeight - 4,
                        child: IconButton.filled(
                          onPressed: _toggleVoiceSimulation,
                          tooltip: _isVoiceActive ? '음성 입력 중지' : '음성 입력 시작',
                          style: IconButton.styleFrom(
                            backgroundColor: _isVoiceActive
                                ? colors.marginCritical
                                : colors.commandMicBg,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusSm + 2),
                            ),
                          ),
                          icon: Icon(
                            _isVoiceActive
                                ? Icons.stop_rounded
                                : Icons.mic_rounded,
                            color: _isVoiceActive
                                ? Colors.white
                                : colors.commandMicFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm + 2),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final prompt in PlanBTriggerSheet.quickExamplePrompts)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: colors.surfaceMuted,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusSm),
                          child: InkWell(
                            onTap: () => _applyExamplePrompt(prompt),
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppTokens.spaceMd,
                                vertical: 9,
                              ),
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.north_west_rounded,
                                    size: 15,
                                    color: colors.textMuted,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      prompt,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (state.inferencePhase != InferencePhase.idle) ...<Widget>[
                  const SizedBox(height: AppTokens.spaceSm),
                  _InferenceStatusBadge(phase: state.inferencePhase),
                ],
                const SizedBox(height: AppTokens.spaceMd),
                SizedBox(
                  height: AppTokens.kMinDriverTouchHeight,
                  child: ElevatedButton.icon(
                    onPressed: state.isLoading ? null : _submitDraft,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(
                        double.infinity,
                        AppTokens.kMinDriverTouchHeight,
                      ),
                    ),
                    icon: state.isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: colors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.alt_route_rounded, size: 20),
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

class _ConstraintSpecStrip extends StatelessWidget {
  const _ConstraintSpecStrip({
    required this.vehicleLabel,
    required this.radiusLabel,
    required this.nextLockLabel,
    required this.hasNextLock,
  });

  final String vehicleLabel;
  final String radiusLabel;
  final String nextLockLabel;
  final bool hasNextLock;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SpecCell(
              caption: '차종',
              value: vehicleLabel,
              valueColor: colors.textPrimary,
            ),
          ),
          Container(width: 1, height: 28, color: colors.border),
          Expanded(
            child: _SpecCell(
              caption: '탐색 반경',
              value: radiusLabel,
              valueColor: colors.primary,
            ),
          ),
          Container(width: 1, height: 28, color: colors.border),
          Expanded(
            child: _SpecCell(
              caption: '다음 LOCK',
              value: nextLockLabel,
              valueColor: hasNextLock ? colors.lockSealFg : colors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpecCell extends StatelessWidget {
  const _SpecCell({
    required this.caption,
    required this.value,
    required this.valueColor,
  });

  final String caption;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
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

class _TriggerToggleButton extends StatelessWidget {
  const _TriggerToggleButton({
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
    final bgColor = selected ? colors.flexBg : colors.surface;
    final fgColor = selected ? colors.primary : colors.textPrimary;
    final borderColor = selected ? colors.primary : colors.border;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm + 2),
        side: BorderSide(color: borderColor, width: selected ? 1.6 : 1.0),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm + 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PlanBTriggerGlyph(chip: chip, size: 17, color: fgColor),
              const SizedBox(width: 6),
              Text(
                chip.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: 5),
                Icon(Icons.check_rounded, size: 15, color: colors.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InferenceStatusBadge extends StatelessWidget {
  const _InferenceStatusBadge({required this.phase});

  final InferencePhase phase;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (label, bgColor, fgColor, icon) = switch (phase) {
      InferencePhase.inferringOnDevice => (
          '온디바이스 모델 추론 중',
          colors.rainBg,
          colors.rainAccent,
          Icons.memory_rounded,
        ),
      InferencePhase.validatingConstraints => (
          '제약 조건 검증 중',
          colors.flexBg,
          colors.flexBadge,
          Icons.verified_user_outlined,
        ),
      InferencePhase.usingFallback => (
          '폴백 사용',
          colors.marginTightBg,
          colors.marginTight,
          Icons.shield_outlined,
        ),
      InferencePhase.completed => (
          '대안 생성 완료',
          colors.marginSafeBg,
          colors.marginSafe,
          Icons.check_circle_outline_rounded,
        ),
      InferencePhase.failedSafeKeep => (
          '폴백 사용',
          colors.lockSealBg,
          colors.lockSealFg,
          Icons.warning_amber_rounded,
        ),
      InferencePhase.idle => (
          '',
          colors.surfaceMuted,
          colors.textMuted,
          Icons.hourglass_empty_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 17, color: fgColor),
          const SizedBox(width: AppTokens.spaceSm),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
