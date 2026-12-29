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
      isScrollControlled: true,
      backgroundColor: colors.surface,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusLg),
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
                    width: 40,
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
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.primary,
                      size: 24,
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: Text(
                        widget.focusEvent != null
                            ? 'Plan B 수정 · ${widget.focusEvent!.title}'
                            : '자연어 & 변수 리스케줄',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (trip != null) ...<Widget>[
                  Wrap(
                    spacing: AppTokens.spaceSm,
                    runSpacing: AppTokens.spaceXs,
                    children: <Widget>[
                      _ConstraintPill(
                        icon: Icons.directions_car_rounded,
                        label: '차종: ${trip.vehicleClass.label}',
                      ),
                      _ConstraintPill(
                        icon: Icons.radar_rounded,
                        label: '반경 ${trip.searchRadiusKm.toStringAsFixed(0)}km',
                      ),
                      if (nextLock != null)
                        _ConstraintPill(
                          icon: Icons.lock_rounded,
                          label:
                              '다음 LOCK ${_formatTime(nextLock.startTime)} (${nextLock.title})',
                          isHighlight: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: <Widget>[
                    for (final chip in TriggerVariableChip.values)
                      if (chip != TriggerVariableChip.parkingAlternative)
                        FilterChip(
                          label: Text(chip.label),
                          selected: state.selectedTriggers.contains(chip),
                          selectedColor: colors.rainBg,
                          checkmarkColor: colors.primary,
                          onSelected: (_) => ref
                              .read(tripControllerProvider.notifier)
                              .toggleTrigger(chip),
                        ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _promptController,
                        maxLines: 3,
                        minLines: 1,
                        maxLength: 300,
                        style: TextStyle(color: colors.textPrimary),
                        decoration: InputDecoration(
                          hintText: PlanBTriggerSheet.defaultExamplePrompt,
                          hintStyle: TextStyle(color: colors.textMuted),
                          filled: true,
                          fillColor: colors.background,
                          counterStyle: TextStyle(color: colors.textMuted),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppTokens.spaceMd,
                            vertical: AppTokens.spaceMd,
                          ),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            borderSide: BorderSide(color: colors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            borderSide: BorderSide(color: colors.border),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    SizedBox(
                      width: AppTokens.kMinDriverTouchHeight,
                      height: AppTokens.kMinDriverTouchHeight,
                      child: IconButton.filled(
                        onPressed: _toggleVoiceSimulation,
                        tooltip: _isVoiceActive ? '음성 입력 중지' : '음성 입력 시작',
                        style: IconButton.styleFrom(
                          backgroundColor: _isVoiceActive
                              ? colors.marginCritical
                              : colors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                          ),
                        ),
                        icon: Icon(
                          _isVoiceActive
                              ? Icons.mic_rounded
                              : Icons.mic_none_rounded,
                          color: colors.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceSm),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceXs,
                  children: <Widget>[
                    for (final prompt in PlanBTriggerSheet.quickExamplePrompts)
                      ActionChip(
                        label: Text(
                          prompt,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors.textPrimary),
                        ),
                        onPressed: () => _applyExamplePrompt(prompt),
                      ),
                  ],
                ),
                if (state.inferencePhase != InferencePhase.idle) ...<Widget>[
                  const SizedBox(height: AppTokens.spaceMd),
                  _InferenceStatusBadge(phase: state.inferencePhase),
                ],
                const SizedBox(height: AppTokens.spaceLg),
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
                        : const Icon(Icons.auto_fix_high_rounded),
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

class _ConstraintPill extends StatelessWidget {
  const _ConstraintPill({
    required this.icon,
    required this.label,
    this.isHighlight = false,
  });

  final IconData icon;
  final String label;
  final bool isHighlight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final bgColor = isHighlight ? colors.lockBg : colors.surfaceMuted;
    final fgColor = isHighlight ? colors.lockText : colors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(
          color: isHighlight
              ? colors.lockBorder.withValues(alpha: 0.4)
              : colors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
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
          colors.lockBg,
          colors.lockText,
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
        border: Border.all(color: fgColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 18, color: fgColor),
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
