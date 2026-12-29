// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes/app_routes.dart';
import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/reservation_draft.dart';
import '../widgets/responsive_center.dart';

/// Screen 5: Reservation import, Gmail scan, manual parsing, and Plan A profile setup.
class ImportLockScreen extends ConsumerStatefulWidget {
  const ImportLockScreen({super.key});

  @override
  ConsumerState<ImportLockScreen> createState() => _ImportLockScreenState();
}

class _ImportLockScreenState extends ConsumerState<ImportLockScreen> {
  final TextEditingController _pasteController = TextEditingController();

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  String _formatDateTime(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$month/$day $hour:$min';
  }

  Future<void> _handleConfirmLocks() async {
    final count = await ref
        .read(tripControllerProvider.notifier)
        .confirmSelectedDraftsAsLocks();
    if (!mounted) return;
    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('선택한 예약 $count건을 LOCK 일정으로 반영했습니다.')),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop();
        } else {
          router.go(AppRoutes.home);
        }
      }
    }
  }

  Future<void> _handleParseText() async {
    final raw = _pasteController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('붙여넣은 예약 텍스트가 없습니다.')),
      );
      return;
    }
    final draft = await ref
        .read(tripControllerProvider.notifier)
        .parseFreeformReservation(raw);
    if (!mounted) return;
    if (draft != null) {
      _pasteController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final controller = ref.read(tripControllerProvider.notifier);
    final trip = state.activeTrip;
    final vehicleClass = trip?.vehicleClass ?? VehicleSizeClass.sedan;
    final searchRadiusKm = trip?.searchRadiusKm ?? 10.0;
    final drafts = state.reservationDrafts;
    final selectableCount =
        drafts.where((d) => d.selectedForLock && !d.isDuplicate).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '예약 가져오기 & 플랜 A 설정',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: ResponsiveCenter(
          child: ListView(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            children: [
              _buildVehicleAndRadiusCard(
                context,
                vehicleClass: vehicleClass,
                searchRadiusKm: searchRadiusKm,
                onVehicleChanged: (v) => controller.updateVehicleClass(v),
                onRadiusChanged: (r) => controller.updateSearchRadius(r),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _buildGmailCard(
                context,
                isLoading: state.isLoading,
                drafts: drafts,
                selectableCount: selectableCount,
                onScan: () => controller.scanGmailSamples(),
                onToggleDraft: (id) => controller.toggleDraftSelection(id),
                onConfirm: _handleConfirmLocks,
              ),
              const SizedBox(height: AppTokens.spaceLg),
              _buildManualPasteCard(context, isLoading: state.isLoading),
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppTokens.spaceMd),
                Container(
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  decoration: BoxDecoration(
                    color: colors.marginCriticalBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: colors.lockBorder.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.lockText,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceXl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleAndRadiusCard(
    BuildContext context, {
    required VehicleSizeClass vehicleClass,
    required double searchRadiusKm,
    required ValueChanged<VehicleSizeClass> onVehicleChanged,
    required ValueChanged<double> onRadiusChanged,
  }) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.directions_car, color: colors.primary),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    '차량 크기 프로필',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: VehicleSizeClass.values.map((size) {
                final selected = size == vehicleClass;
                return ChoiceChip(
                  label: Text(size.label),
                  selected: selected,
                  onSelected: (_) => onVehicleChanged(size),
                  selectedColor: colors.flexBg,
                  side: BorderSide(
                    color: selected ? colors.primary : colors.border,
                    width: selected ? 1.5 : 1,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '대안 탐색 반경',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '${searchRadiusKm.round()}km',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: searchRadiusKm.clamp(1.0, 50.0),
              min: 1.0,
              max: 50.0,
              divisions: 49,
              label: '${searchRadiusKm.round()}km',
              onChanged: onRadiusChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGmailCard(
    BuildContext context, {
    required bool isLoading,
    required List<ReservationDraft> drafts,
    required int selectableCount,
    required VoidCallback onScan,
    required ValueChanged<String> onToggleDraft,
    required VoidCallback onConfirm,
  }) {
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mail_outline, color: colors.primary),
                    const SizedBox(width: AppTokens.spaceSm),
                    Flexible(
                      child: Text(
                        'Gmail 예약 메일 연동',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.marginSafeBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Text(
                    '읽기 전용 OAuth',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colors.marginSafe,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              '원문 메일 본문은 서버로 전송되지 않으며, 기기 내에서 숙소·렌터카 예약만 파싱합니다.',
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : onScan,
                icon: const Icon(Icons.mark_email_read_outlined),
                label: const Text(
                  '샘플 예약 메일 스캔하기',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            if (drafts.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                '파싱된 예약 초안 (${drafts.length}건)',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              ...drafts.map(
                (draft) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
                  child: _DraftTile(
                    draft: draft,
                    timeLabel:
                        '${_formatDateTime(draft.startTime)} ~ ${_formatDateTime(draft.endTime)}',
                    onToggle: () => onToggleDraft(draft.id),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                width: double.infinity,
                height: AppTokens.kMinDriverTouchHeight,
                child: ElevatedButton.icon(
                  onPressed:
                      (!isLoading && selectableCount > 0) ? onConfirm : null,
                  icon: const Icon(Icons.lock_outline),
                  label: const Text(
                    '선택 항목 LOCK 확정 반영',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildManualPasteCard(
    BuildContext context, {
    required bool isLoading,
  }) {
    final colors = AppColors.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.edit_note, color: colors.primary),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    '수동 / 캘린더 텍스트 가져오기',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            TextField(
              controller: _pasteController,
              maxLines: 4,
              style: TextStyle(color: colors.textPrimary),
              decoration: InputDecoration(
                hintText: '예약 확인 문자나 캘린더 일정 텍스트를 붙여넣어 주세요.\n예) 렌터카 반납 10/18 17:00 제주공항',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                contentPadding: const EdgeInsets.all(AppTokens.spaceMd),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            SizedBox(
              width: double.infinity,
              height: AppTokens.kMinDriverTouchHeight,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : _handleParseText,
                icon: const Icon(Icons.auto_fix_high),
                label: const Text(
                  '텍스트 파싱',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftTile extends StatelessWidget {
  const _DraftTile({
    required this.draft,
    required this.timeLabel,
    required this.onToggle,
  });

  final ReservationDraft draft;
  final String timeLabel;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isLocked = draft.selectedForLock && !draft.isDuplicate;

    return Material(
      color: isLocked ? colors.lockBg : colors.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        side: BorderSide(
          color: isLocked ? colors.lockBorder : colors.border,
          width: isLocked ? 1.2 : 1.0,
        ),
      ),
      child: CheckboxListTile(
        value: draft.selectedForLock && !draft.isDuplicate,
        onChanged: draft.isDuplicate ? null : (_) => onToggle(),
        controlAffinity: ListTileControlAffinity.trailing,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.spaceMd,
          vertical: AppTokens.spaceXs,
        ),
        title: Row(
          children: [
            Icon(Icons.lock, size: 16, color: colors.lockBadge),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                draft.title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              '$timeLabel · ${draft.source.label}',
              style: TextStyle(
                fontSize: 13,
                color: colors.textSecondary,
              ),
            ),
            if (draft.address.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                draft.address,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textMuted,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (draft.isDuplicate)
                  _DraftBadge(
                    label: '중복 감지됨',
                    bgColor: colors.marginTightBg,
                    fgColor: colors.marginTight,
                  ),
                if (draft.usedLlmFallbackParser)
                  _DraftBadge(
                    label: '폴백 사용',
                    bgColor: colors.offlineBg,
                    fgColor: colors.offlineAccent,
                  ),
                if (!draft.isDuplicate)
                  _DraftBadge(
                    label: 'LOCK',
                    bgColor: colors.lockBadge,
                    fgColor: Colors.white,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftBadge extends StatelessWidget {
  const _DraftBadge({
    required this.label,
    required this.bgColor,
    required this.fgColor,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );
  }
}
