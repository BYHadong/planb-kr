// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/parking_candidate.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/services/region_catalog.dart';
import '../widgets/nav_app_picker_sheet.dart';
import '../widgets/planb_icons.dart';

/// Modal bottom sheet showing nearby parking alternatives with the authentic
/// Korean `[P]` road-sign emblem and mandatory occupancy disclaimer.
class ParkingAlternativesSheet extends ConsumerStatefulWidget {
  const ParkingAlternativesSheet({
    super.key,
    required this.targetEvent,
    this.initialCandidates,
  });

  final TimelineEvent targetEvent;
  final List<ParkingCandidate>? initialCandidates;

  static Future<void> show(
    BuildContext context, {
    required TimelineEvent targetEvent,
    List<ParkingCandidate>? initialCandidates,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
        ),
      ),
      builder: (_) => ParkingAlternativesSheet(
        targetEvent: targetEvent,
        initialCandidates: initialCandidates,
      ),
    );
  }

  @override
  ConsumerState<ParkingAlternativesSheet> createState() =>
      _ParkingAlternativesSheetState();
}

class _ParkingAlternativesSheetState
    extends ConsumerState<ParkingAlternativesSheet> {
  List<ParkingCandidate> _candidates = const <ParkingCandidate>[];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialCandidates;
    if (initial != null && initial.isNotEmpty) {
      _candidates = initial;
    } else {
      _loadCandidates();
    }
  }

  Future<void> _loadCandidates() async {
    setState(() => _isLoading = true);
    final results = await ref
        .read(tripControllerProvider.notifier)
        .fetchParkingsForEvent(widget.targetEvent);
    if (!mounted) return;
    setState(() {
      _candidates = results;
      _isLoading = false;
    });
  }

  Future<void> _attachParking(ParkingCandidate parking) async {
    await ref.read(tripControllerProvider.notifier).attachParkingToEvent(
          eventId: widget.targetEvent.id,
          parking: parking,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _navigateToParking(ParkingCandidate parking) async {
    final trip = ref.read(tripControllerProvider).activeTrip;
    final isJapan = RegionCatalog.isJapanCoord(parking.coord) ||
        RegionCatalog.isJapanRegionCode(trip?.regionCode);
    final navApp = await NavAppPickerSheet.show(
      context,
      destinationName: parking.name,
      isJapanDestination: isJapan,
    );
    if (navApp == null || !mounted) return;

    await ref.read(tripControllerProvider.notifier).launchNavigation(
          appType: navApp,
          event: widget.targetEvent.copyWith(attachedParking: parking),
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final effectiveList =
        _candidates.isNotEmpty ? _candidates : state.nearbyParkings;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTokens.spaceLg,
            AppTokens.spaceMd,
            AppTokens.spaceLg,
            AppTokens.spaceLg,
          ),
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
                  const PlanBTriggerGlyph(
                    chip: TriggerVariableChip.parkingAlternative,
                    size: 32,
                  ),
                  const SizedBox(width: AppTokens.spaceSm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '근처 주차장 후보',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          widget.targetEvent.title,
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
              const SizedBox(height: AppTokens.spaceMd),
              // Clean amber disclaimer banner (verbatim copy)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceMd,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.marginTightBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(
                    color: colors.marginTight.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: colors.marginTight,
                    ),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(
                      child: Text(
                        ParkingCandidate.occupancyDisclaimer,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: colors.marginTight,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppTokens.spaceXl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (effectiveList.isEmpty)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: AppTokens.spaceXl),
                  child: Center(
                    child: Text(
                      '조건에 맞는 인근 주차장 후보가 없습니다.',
                      style: TextStyle(
                        fontSize: 15,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: effectiveList.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppTokens.spaceMd),
                    itemBuilder: (context, index) {
                      final parking = effectiveList[index];
                      return _ParkingCandidateCard(
                        parking: parking,
                        isAttached:
                            widget.targetEvent.attachedParking?.id == parking.id,
                        onAttach: () => _attachParking(parking),
                        onNavigate: () => _navigateToParking(parking),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParkingCandidateCard extends StatelessWidget {
  const _ParkingCandidateCard({
    required this.parking,
    required this.isAttached,
    required this.onAttach,
    required this.onNavigate,
  });

  final ParkingCandidate parking;
  final bool isAttached;
  final VoidCallback onAttach;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final badgeBg = parking.isPublic ? colors.marginSafeBg : colors.surfaceMuted;
    final badgeFg =
        parking.isPublic ? colors.marginSafe : colors.textSecondary;

    return Container(
      decoration: BoxDecoration(
        color: isAttached ? colors.flexBg : colors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: isAttached ? colors.flexBorder : colors.border,
          width: isAttached ? 1.5 : 1.0,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd + 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusXs),
                  ),
                  child: Text(
                    parking.isPublic ? '공영' : '유료',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    parking.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceSm),
            // Crisp fee + walk metric strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: isAttached
                    ? colors.surface.withValues(alpha: 0.72)
                    : colors.background,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    parking.feeSummary,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: colors.textSecondary,
                      fontFeatures: AppTokens.tabularFigures,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.directions_walk_rounded,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '도보 ${parking.walkingMetersToTarget}m · '
                          '약 ${parking.walkingMinutesToTarget}분',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                            fontFeatures: AppTokens.tabularFigures,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final stackVertically =
                    constraints.maxWidth < 430 || textScale > 1.15;

                final attachButton = SizedBox(
                  height: AppTokens.kMinDriverTouchHeight,
                  child: OutlinedButton(
                    onPressed: onAttach,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(
                        0,
                        AppTokens.kMinDriverTouchHeight,
                      ),
                    ),
                    child: Text(
                      isAttached ? '연결됨' : '이 주차장 연결',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );

                final navigateButton = SizedBox(
                  height: AppTokens.kMinDriverTouchHeight,
                  child: ElevatedButton.icon(
                    onPressed: onNavigate,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(
                        0,
                        AppTokens.kMinDriverTouchHeight,
                      ),
                    ),
                    icon: const Icon(Icons.navigation_rounded, size: 18),
                    label: const Text(
                      '이 주차장으로 길찾기',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );

                if (stackVertically) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      navigateButton,
                      const SizedBox(height: AppTokens.spaceSm),
                      attachButton,
                    ],
                  );
                }

                return Row(
                  children: <Widget>[
                    Expanded(child: attachButton),
                    const SizedBox(width: AppTokens.spaceSm),
                    Expanded(flex: 2, child: navigateButton),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
