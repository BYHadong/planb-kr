import '../models/patch_models.dart';
import '../models/timeline_event.dart';
import '../models/trip_plan.dart';

/// Applies a validated patch to a [TripPlan] and returns an immutable undo snapshot.
class PatchApplier {
  const PatchApplier._();

  static ({TripPlan updatedPlan, TripPlan undoSnapshot}) applyValidatedPatch({
    required TripPlan currentPlan,
    required int dayIndex,
    required PatchValidationResult validation,
    bool allowDeadlineOverrun = false,
  }) {
    if (!validation.isValid) {
      throw StateError(
        '검증을 통과하지 못한 패치는 적용할 수 없습니다: ${validation.errors.join(', ')}',
      );
    }

    if (validation.hasDeadlineOverrun && !allowDeadlineOverrun) {
      final lockTitle = validation.conflictingLockEvent?.title ?? '고정 일정';
      throw StateError(
        '고정 일정 "$lockTitle" 지연 경고가 승인되지 않아 패치를 적용할 수 없습니다.',
      );
    }

    final undoSnapshot = currentPlan;
    final otherDayEvents =
        currentPlan.events.where((e) => e.dayIndex != dayIndex).toList();
    final updatedEvents = <TimelineEvent>[
      ...otherDayEvents,
      ...validation.previewEvents,
    ]..sort((a, b) {
        final dayCmp = a.dayIndex.compareTo(b.dayIndex);
        if (dayCmp != 0) return dayCmp;
        return a.startTime.compareTo(b.startTime);
      });

    final updatedPlan = currentPlan.copyWith(
      events: updatedEvents,
      updatedAt: DateTime.now(),
    );

    return (
      updatedPlan: updatedPlan,
      undoSnapshot: undoSnapshot,
    );
  }
}
