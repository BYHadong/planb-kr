// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/state/trip_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/patch_models.dart';
import '../../domain/models/place_candidate.dart';
import '../../domain/models/timeline_event.dart';
import '../widgets/responsive_center.dart';

/// Screen 3: Patch preview, constraint warnings, and atomic apply view.
class PatchReviewScreen extends ConsumerStatefulWidget {
  const PatchReviewScreen({super.key});

  @override
  ConsumerState<PatchReviewScreen> createState() => _PatchReviewScreenState();
}

class _PatchReviewScreenState extends ConsumerState<PatchReviewScreen> {
  static const String _rollbackMessage =
      '조건에 맞는 후보가 없어 반경을 넓히거나 기존 일정을 유지합니다';

  bool _deadlineExtensionConfirmed = false;
  bool _skipSelected = false;

  void _navigateHome() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(AppRoutes.home);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _expandRadiusAndRetry() async {
    final trip = ref.read(tripControllerProvider).activeTrip;
    final currentRadius = trip?.searchRadiusKm ?? 10.0;
    final controller = ref.read(tripControllerProvider.notifier);
    await controller.updateSearchRadius(currentRadius + 5.0);
    await controller.generatePlanBPatch();
    if (!mounted) return;
    setState(() {
      _deadlineExtensionConfirmed = false;
      _skipSelected = false;
    });
  }

  void _keepOriginalAndExit() {
    ref.read(tripControllerProvider.notifier).clearPendingPatch();
    _navigateHome();
  }

  TimelineEvent? _pickNextNavEvent(PatchValidationResult validation) {
    final preview = validation.previewEvents;
    if (preview.isEmpty) return null;
    for (final diff in validation.diffItems) {
      if (diff.opType == PatchOpType.dropEvent) continue;
      for (final ev in preview) {
        if (ev.id == diff.targetEventId) return ev;
      }
    }
    return preview.first;
  }

  Future<void> _applyAndNavigate() async {
    final state = ref.read(tripControllerProvider);
    final validation = state.pendingValidation;
    if (validation == null || !validation.isValid) {
      _keepOriginalAndExit();
      return;
    }

    if (validation.hasDeadlineOverrun && !_deadlineExtensionConfirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('마감 초과 경고를 확인하거나 "스킵" / "마감 연장 확인"을 먼저 선택해 주세요.'),
        ),
      );
      return;
    }

    final nextNavEvent = _pickNextNavEvent(validation);
    final ok = await ref
        .read(tripControllerProvider.notifier)
        .applyPendingPatch(
          allowDeadlineOverrun: _deadlineExtensionConfirmed,
          nextNavEvent: nextNavEvent,
        );

    if (!mounted) return;
    if (ok) {
      _navigateHome();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(tripControllerProvider);
    final patch = state.pendingPatch;
    final validation = state.pendingValidation;
    final hasValidPatch =
        patch != null && validation != null && validation.isValid;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '패치 미리보기',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: '뒤로',
          onPressed: _keepOriginalAndExit,
        ),
      ),
      body: SafeArea(
        child: hasValidPatch
            ? _buildPatchContent(
                context,
                state: state,
                patch: patch,
                validation: validation,
              )
            : _buildEmptyOrFailedState(context, state: state),
      ),
      bottomNavigationBar: hasValidPatch
          ? _buildBottomActions(context, state: state, validation: validation)
          : null,
    );
  }

  Widget _buildEmptyOrFailedState(
    BuildContext context, {
    required TripState state,
  }) {
    final colors = AppColors.of(context);
    final errors = state.pendingValidation?.errors ?? const <String>[];
    final currentRadius = state.activeTrip?.searchRadiusKm ?? 10.0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTokens.spaceXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.spaceXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: colors.marginTightBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.shield_outlined,
                      color: colors.marginTight,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  Text(
                    _rollbackMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  Text(
                    state.errorMessage ??
                        '현재 탐색 반경(${currentRadius.toStringAsFixed(0)}km) 내 조건을 만족하는 안전한 대안이 없습니다.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: colors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  if (errors.isNotEmpty) ...[
                    const SizedBox(height: AppTokens.spaceMd),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppTokens.spaceMd),
                      decoration: BoxDecoration(
                        color: colors.marginCriticalBg,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                        border: Border.all(
                          color: colors.marginCritical.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: errors
                            .map(
                              (e) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '• $e',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.lockText,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppTokens.spaceXl),
                  SizedBox(
                    width: double.infinity,
                    height: AppTokens.kMinDriverTouchHeight,
                    child: ElevatedButton.icon(
                      onPressed: state.isLoading ? null : _expandRadiusAndRetry,
                      icon: const Icon(Icons.radar),
                      label: const Text(
                        '반경 넓혀 다시 시도 (+5km)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  SizedBox(
                    width: double.infinity,
                    height: AppTokens.kMinDriverTouchHeight,
                    child: OutlinedButton(
                      onPressed: _keepOriginalAndExit,
                      child: const Text(
                        '원래 일정 유지',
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
      ),
    );
  }

  Widget _buildPatchContent(
    BuildContext context, {
    required TripState state,
    required TimelinePatchDocument patch,
    required PatchValidationResult validation,
  }) {
    final colors = AppColors.of(context);
    final showWarningBanner =
        validation.hasDeadlineOverrun || validation.warnings.isNotEmpty;

    return ResponsiveCenter(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.spaceLg,
          AppTokens.spaceLg,
          AppTokens.spaceLg,
          AppTokens.spaceXl,
        ),
        children: [
          if (showWarningBanner) ...[
            _buildWarningBanner(context, validation),
            const SizedBox(height: AppTokens.spaceLg),
          ],
          _buildSummaryCard(context, patch, state.inferencePhase),
          const SizedBox(height: AppTokens.spaceLg),
          Text(
            '변경 내역 (${validation.diffItems.length}건)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          ...List.generate(validation.diffItems.length, (index) {
            final diff = validation.diffItems[index];
            final op = index < patch.operations.length
                ? patch.operations[index]
                : null;
            final candidate = _findCandidate(
              state.filteredCandidates,
              op?.candidateId,
            );
            final targetEvent = _findEvent(state.dayEvents, diff.targetEventId);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTokens.spaceMd),
              child: _PatchDiffCard(
                diff: diff,
                candidate: candidate,
                targetEvent: targetEvent,
                deltaMinutes: op?.deltaMinutes,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWarningBanner(
    BuildContext context,
    PatchValidationResult validation,
  ) {
    final colors = AppColors.of(context);
    final lockTitle = validation.conflictingLockEvent?.title ?? '고정 일정(LOCK)';
    final recommendedDrop = validation.recommendedDropEvent;

    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      decoration: BoxDecoration(
        color: colors.marginCriticalBg,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: colors.lockBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: colors.lockBorder,
                size: 24,
              ),
              const SizedBox(width: AppTokens.spaceSm),
              Expanded(
                child: Text(
                  validation.hasDeadlineOverrun
                      ? 'LOCK 반납 마감 초과 경고 (+${validation.overrunMinutes}분)'
                      : '일정 제약 주의 안내',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: colors.lockText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            validation.hasDeadlineOverrun
                ? '$lockTitle 마감 시각과 충돌합니다. 고정 일정(is_locked)은 자동으로 덮어쓰지 않습니다.'
                : '고정 일정 보호를 위해 아래 안내를 확인해 주세요.',
            style: TextStyle(
              fontSize: 14,
              color: colors.lockText,
              height: 1.4,
            ),
          ),
          for (final warning in validation.warnings) ...[
            const SizedBox(height: 6),
            Text(
              '• $warning',
              style: TextStyle(
                fontSize: 13,
                color: colors.lockText,
                height: 1.35,
              ),
            ),
          ],
          if (recommendedDrop != null) ...[
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              '권장 조치: "${recommendedDrop.title}" 일정을 스킵하여 마감 여유 확보',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.lockText,
              ),
            ),
          ],
          const SizedBox(height: AppTokens.spaceMd),
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final stackVertically =
                  constraints.maxWidth < 340 || textScale > 1.15;

              final skipBtn = SizedBox(
                height: AppTokens.kMinDriverTouchHeight,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.lockBorder,
                    side: BorderSide(
                      color: colors.lockBorder,
                      width: 1.5,
                    ),
                    backgroundColor:
                        _skipSelected ? colors.surface : Colors.transparent,
                  ),
                  onPressed: () {
                    final dropped = ref
                        .read(tripControllerProvider.notifier)
                        .applyRecommendedDropToPendingPatch();
                    setState(() {
                      _skipSelected = true;
                      _deadlineExtensionConfirmed = false;
                    });
                    final updatedValidation =
                        ref.read(tripControllerProvider).pendingValidation;
                    final resolved = updatedValidation != null &&
                        !updatedValidation.hasDeadlineOverrun;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          dropped && recommendedDrop != null
                              ? (resolved
                                  ? '"${recommendedDrop.title}" 스킵이 반영되어 마감 여유가 확보되었습니다.'
                                  : '"${recommendedDrop.title}" 스킵이 반영되었습니다. 기존 LOCK 일정은 유지됩니다.')
                              : '스킵 선택: 기존 LOCK 일정은 변경하지 않습니다.',
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    '스킵',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );

              final extendBtn = SizedBox(
                height: AppTokens.kMinDriverTouchHeight,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _deadlineExtensionConfirmed
                        ? colors.marginSafe
                        : colors.lockBadge,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _deadlineExtensionConfirmed = true;
                      _skipSelected = false;
                    });
                  },
                  child: Text(
                    _deadlineExtensionConfirmed ? '마감 연장 확인됨' : '마감 연장 확인',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              );

              if (stackVertically) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    skipBtn,
                    const SizedBox(height: AppTokens.spaceSm),
                    extendBtn,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: skipBtn),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(child: extendBtn),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    TimelinePatchDocument patch,
    InferencePhase phase,
  ) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (patch.usedFallback ||
                    phase == InferencePhase.usingFallback)
                  _StatusBadge(
                    label: '폴백 사용',
                    bgColor: colors.offlineBg,
                    textColor: colors.offlineAccent,
                  ),
                ...patch.triggerChips.map(
                  (chip) => _StatusBadge(
                    label: chip.label,
                    bgColor: colors.rainBg,
                    textColor: colors.rainAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              patch.summary.isNotEmpty
                  ? patch.summary
                  : '선택한 조건에 맞춘 Plan B 변경안입니다.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions(
    BuildContext context, {
    required TripState state,
    required PatchValidationResult validation,
  }) {
    final colors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppTokens.spaceLg,
        AppTokens.spaceMd,
        AppTokens.spaceLg,
        AppTokens.spaceLg + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: ResponsiveCenter(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackVertically =
                constraints.maxWidth < 390 || textScale > 1.15;

            final editBtn = SizedBox(
              height: AppTokens.kMinDriverTouchHeight,
              child: OutlinedButton(
                onPressed: state.isLoading ? null : _keepOriginalAndExit,
                child: const Text(
                  '수정 요청',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );

            final applyBtn = SizedBox(
              height: AppTokens.kMinDriverTouchHeight,
              child: ElevatedButton.icon(
                onPressed: state.isLoading ? null : _applyAndNavigate,
                icon: const Icon(Icons.navigation_outlined),
                label: const Text(
                  '적용 & 다음 일정 길찾기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            );

            if (stackVertically) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  applyBtn,
                  const SizedBox(height: AppTokens.spaceSm),
                  editBtn,
                ],
              );
            }

            return Row(
              children: [
                editBtn,
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(child: applyBtn),
              ],
            );
          },
        ),
      ),
    );
  }

  PlaceCandidate? _findCandidate(
    List<PlaceCandidate> candidates,
    String? candidateId,
  ) {
    if (candidateId == null) return null;
    for (final c in candidates) {
      if (c.id == candidateId) return c;
    }
    return null;
  }

  TimelineEvent? _findEvent(List<TimelineEvent> events, String eventId) {
    for (final e in events) {
      if (e.id == eventId) return e;
    }
    return null;
  }
}

class _PatchDiffCard extends StatelessWidget {
  const _PatchDiffCard({
    required this.diff,
    this.candidate,
    this.targetEvent,
    this.deltaMinutes,
  });

  final PatchDiffItem diff;
  final PlaceCandidate? candidate;
  final TimelineEvent? targetEvent;
  final int? deltaMinutes;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (badgeText, badgeBg, badgeFg, icon) = switch (diff.opType) {
      PatchOpType.replaceEvent => (
          'REPLACE',
          colors.flexBg,
          colors.flexBadge,
          Icons.swap_horiz,
        ),
      PatchOpType.shiftEvent => (
          'SHIFT',
          colors.marginTightBg,
          colors.marginTight,
          Icons.schedule,
        ),
      PatchOpType.dropEvent => (
          'DROP',
          colors.marginCriticalBg,
          colors.lockBorder,
          Icons.remove_circle_outline,
        ),
      PatchOpType.attachParking => (
          'ATTACH_PARKING',
          colors.marginSafeBg,
          colors.marginSafe,
          Icons.local_parking,
        ),
    };

    String? distanceText;
    if (candidate != null && targetEvent != null) {
      final km = targetEvent!.coord.distanceKmTo(candidate!.coord);
      distanceText = '${km.toStringAsFixed(1)}km';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceXs,
              children: [
                _StatusBadge(
                  label: badgeText,
                  bgColor: badgeBg,
                  textColor: badgeFg,
                  icon: icon,
                ),
                if (diff.opType == PatchOpType.shiftEvent &&
                    deltaMinutes != null)
                  _StatusBadge(
                    label: deltaMinutes! >= 0
                        ? '+$deltaMinutes분'
                        : '$deltaMinutes분',
                    bgColor: colors.marginTightBg,
                    textColor: colors.marginTight,
                  ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              '기존: ${diff.beforeLabel}',
              style: TextStyle(
                fontSize: 14,
                color: colors.textMuted,
                decoration: TextDecoration.lineThrough,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '변경: ${diff.afterLabel}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
            if (diff.opType == PatchOpType.replaceEvent &&
                candidate != null) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                children: [
                  _StatusBadge(
                    label: candidate!.isOpenNow ? '영업 중' : '영업 확인 필요',
                    bgColor: candidate!.isOpenNow
                        ? colors.marginSafeBg
                        : colors.marginTightBg,
                    textColor: candidate!.isOpenNow
                        ? colors.marginSafe
                        : colors.marginTight,
                  ),
                  _StatusBadge(
                    label: candidate!.isIndoor ? '실내' : '야외',
                    bgColor: candidate!.isIndoor
                        ? colors.rainBg
                        : colors.surfaceMuted,
                    textColor: candidate!.isIndoor
                        ? colors.rainAccent
                        : colors.textSecondary,
                  ),
                  if (distanceText != null)
                    _StatusBadge(
                      label: distanceText,
                      bgColor: colors.surfaceMuted,
                      textColor: colors.textSecondary,
                    ),
                ],
              ),
            ],
            if (diff.reason.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                diff.reason,
                style: TextStyle(
                  fontSize: 13,
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.icon,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
