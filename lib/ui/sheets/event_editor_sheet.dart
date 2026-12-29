// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/services/mood_tile_catalog.dart';
import '../widgets/mood_tile_image.dart';

/// Full-featured bottom sheet for creating or editing a [TimelineEvent]
/// including mood-tile gallery selection, `#tag` editor, time pickers,
/// indoor/outdoor toggle, `LOCK` switch, and deletion with confirmation.
class EventEditorSheet extends ConsumerStatefulWidget {
  const EventEditorSheet({
    super.key,
    this.existingEvent,
    this.defaultDayIndex = 0,
  });

  final TimelineEvent? existingEvent;
  final int defaultDayIndex;

  static Future<void> show(
    BuildContext context, {
    TimelineEvent? existingEvent,
    int defaultDayIndex = 0,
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
      builder: (_) => EventEditorSheet(
        existingEvent: existingEvent,
        defaultDayIndex: defaultDayIndex,
      ),
    );
  }

  @override
  ConsumerState<EventEditorSheet> createState() => _EventEditorSheetState();
}

class _EventEditorSheetState extends ConsumerState<EventEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _addressController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagController;

  late int _dayIndex;
  late EventCategory _category;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late bool _isIndoor;
  late bool _isLocked;
  late List<String> _tags;
  String? _selectedMoodTileId;

  bool get _isEditing => widget.existingEvent != null;

  @override
  void initState() {
    super.initState();
    final ev = widget.existingEvent;
    _titleController = TextEditingController(text: ev?.title ?? '');
    _subtitleController = TextEditingController(text: ev?.subtitle ?? '');
    _addressController = TextEditingController(text: ev?.address ?? '');
    _notesController = TextEditingController(text: ev?.notes ?? '');
    _tagController = TextEditingController();

    _dayIndex = ev?.dayIndex ?? widget.defaultDayIndex;
    _category = ev?.category ?? EventCategory.attraction;
    _startTime = ev != null
        ? TimeOfDay(hour: ev.startTime.hour, minute: ev.startTime.minute)
        : const TimeOfDay(hour: 11, minute: 0);
    _endTime = ev != null
        ? TimeOfDay(hour: ev.endTime.hour, minute: ev.endTime.minute)
        : const TimeOfDay(hour: 12, minute: 30);
    _isIndoor = ev?.isIndoor ?? true;
    _isLocked = ev?.isLocked ?? false;
    _tags = List<String>.from(ev?.tags ?? const <String>[]);
    _selectedMoodTileId = ev?.moodTileId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  TimelineEvent _buildDraftPreviewEvent() {
    final trip = ref.read(tripControllerProvider).activeTrip;
    final baseDate = trip?.startDate ?? DateTime.now();
    final dayDate = DateTime(baseDate.year, baseDate.month, baseDate.day)
        .add(Duration(days: _dayIndex));
    final start = DateTime(
      dayDate.year,
      dayDate.month,
      dayDate.day,
      _startTime.hour,
      _startTime.minute,
    );
    var end = DateTime(
      dayDate.year,
      dayDate.month,
      dayDate.day,
      _endTime.hour,
      _endTime.minute,
    );
    if (!end.isAfter(start)) {
      end = start.add(const Duration(minutes: 60));
    }

    final existing = widget.existingEvent;
    final coord = existing?.coord ??
        (trip != null && trip.regionCode.toUpperCase().contains('GANGNEUNG')
            ? const GeoCoord(lat: 37.7519, lng: 128.8761)
            : const GeoCoord(lat: 33.4996, lng: 126.5312));

    return TimelineEvent(
      id: existing?.id ?? 'ev_${DateTime.now().microsecondsSinceEpoch}',
      dayIndex: _dayIndex,
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim(),
      category: _category,
      startTime: start,
      endTime: end,
      coord: coord,
      address: _addressController.text.trim(),
      isLocked: _isLocked,
      isIndoor: _isIndoor,
      source: existing?.source ?? ReservationSource.manual,
      reservationCode: existing?.reservationCode,
      attachedParking: existing?.attachedParking,
      priority: existing?.priority ?? 2,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      tags: MoodTileCatalog.sanitizeTags(_tags),
      moodTileId: _selectedMoodTileId,
    );
  }

  void _addTagFromInput() {
    final raw = _tagController.text.trim();
    if (raw.isEmpty) return;
    final split = raw.split(RegExp(r'[\s,]+'));
    final merged = MoodTileCatalog.sanitizeTags(<String>[..._tags, ...split]);
    setState(() {
      _tags = List<String>.from(merged);
      _tagController.clear();
    });
  }

  void _toggleSuggestedTag(String tag) {
    setState(() {
      final exists = _tags.any((t) => t.toLowerCase() == tag.toLowerCase());
      if (exists) {
        _tags.removeWhere((t) => t.toLowerCase() == tag.toLowerCase());
      } else {
        _tags = List<String>.from(
          MoodTileCatalog.sanitizeTags(<String>[..._tags, tag]),
        );
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('일정 제목을 입력해 주세요.')),
      );
      return;
    }

    final built = _buildDraftPreviewEvent();
    final controller = ref.read(tripControllerProvider.notifier);
    if (_isEditing) {
      await controller.updateTimelineEvent(built);
    } else {
      await controller.addTimelineEvent(built);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _confirmDelete() async {
    final existing = widget.existingEvent;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('일정을 삭제할까요?'),
        content: Text('"${existing.title}" 일정을 타임라인에서 삭제합니다.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.of(dialogCtx).marginCritical,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final controller = ref.read(tripControllerProvider.notifier);
    final deleted = await controller.deleteTimelineEvent(existing.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop();
    if (deleted && messenger != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('"${existing.title}" 일정을 삭제했습니다.'),
          action: SnackBarAction(
            label: '되돌리기',
            onPressed: () => controller.undoLastDeleteEvent(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final trip = state.activeTrip;
    final totalDays = trip?.totalDays ?? 1;
    final isRainy = state.forceRainSimulation || (state.weather?.isRainy ?? false);
    final previewEvent = _buildDraftPreviewEvent();
    final activePreset = MoodTileCatalog.resolveForEvent(
      previewEvent,
      isRainyContext: isRainy,
    );
    final suggestedTags = MoodTileCatalog.suggestedTagsForEvent(
      previewEvent,
      isRainyContext: isRainy,
    );
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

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
                  Expanded(
                    child: Text(
                      _isEditing ? '일정 수정' : '새 일정 추가',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      onPressed: _confirmDelete,
                      tooltip: '일정 삭제',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: colors.marginCritical,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Hero live mood tile preview
                      Row(
                        children: <Widget>[
                          MoodTileImage(
                            preset: activePreset,
                            size: 68,
                            fallbackCategory: _category,
                            isLocked: _isLocked,
                            showLockSeal: _isLocked,
                          ),
                          const SizedBox(width: AppTokens.spaceMd),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  activePreset.labelKo,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _selectedMoodTileId == null
                                      ? '제목·#태그·날씨에 따라 자동 선택됨'
                                      : '직접 선택한 무드 타일 적용 중',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_selectedMoodTileId != null)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _selectedMoodTileId = null),
                              child: const Text('자동'),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      // Scrollable 32-tile gallery selector
                      SizedBox(
                        height: 88,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: MoodTileCatalog.all.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final preset = MoodTileCatalog.all[index];
                            final isSelected =
                                (_selectedMoodTileId ?? activePreset.id) ==
                                    preset.id;
                            return GestureDetector(
                              onTap: () => setState(
                                () => _selectedMoodTileId = preset.id,
                              ),
                              child: SizedBox(
                                width: 60,
                                child: Column(
                                  children: <Widget>[
                                    Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: isSelected
                                              ? colors.primary
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      child: MoodTileImage(
                                        preset: preset,
                                        size: 52,
                                        borderRadius: 11,
                                        fallbackCategory: preset.categoryHint,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      preset.labelKo,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? colors.primary
                                            : colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceLg + 4),

                      // Title & subtitle
                      TextField(
                        controller: _titleController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: '일정 제목',
                          hintText: '예) 애월 해안도로 드립 카페',
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      TextField(
                        controller: _subtitleController,
                        decoration: const InputDecoration(
                          labelText: '부제 / 한 줄 설명',
                          hintText: '예) 창가 자리 추천, 주차 가능',
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // Day pills
                      Text(
                        '일자',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          for (var i = 0; i < totalDays; i++)
                            ChoiceChip(
                              label: Text('${i + 1}일차'),
                              selected: _dayIndex == i,
                              selectedColor: colors.flexBg,
                              labelStyle: TextStyle(
                                color: _dayIndex == i
                                    ? colors.primary
                                    : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) => setState(() => _dayIndex = i),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // Time range pickers
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickTime(isStart: true),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                              icon: const Icon(Icons.schedule_rounded, size: 17),
                              label: Text(
                                '시작 ${_formatTod(_startTime)}',
                                style: const TextStyle(
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickTime(isStart: false),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                              ),
                              icon: const Icon(Icons.schedule_rounded, size: 17),
                              label: Text(
                                '종료 ${_formatTod(_endTime)}',
                                style: const TextStyle(
                                  fontFeatures: AppTokens.tabularFigures,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // Category pills
                      Text(
                        '카테고리',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          for (final cat in EventCategory.values)
                            ChoiceChip(
                              label: Text(cat.label),
                              selected: _category == cat,
                              selectedColor: colors.flexBg,
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                color: _category == cat
                                    ? colors.primary
                                    : colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) =>
                                  setState(() => _category = cat),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // Address & notes
                      TextField(
                        controller: _addressController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: '주소',
                          hintText: '예) 제주시 애월읍 애월로 11',
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceSm + 2),
                      TextField(
                        controller: _notesController,
                        maxLines: 2,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: '여행 메모',
                          hintText: '예약 팁, 동행자 취향, 비 올 때 대안 등',
                        ),
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // Indoor/outdoor & LOCK switches
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: FilterChip(
                              label: Text(_isIndoor ? '실내 일정' : '야외 일정'),
                              selected: _isIndoor,
                              selectedColor: colors.rainBg,
                              onSelected: (v) => setState(() => _isIndoor = v),
                            ),
                          ),
                          const SizedBox(width: AppTokens.spaceSm),
                          Expanded(
                            child: FilterChip(
                              avatar: Icon(
                                _isLocked
                                    ? Icons.lock_rounded
                                    : Icons.lock_open_rounded,
                                size: 16,
                                color: _isLocked
                                    ? colors.lockSealFg
                                    : colors.textMuted,
                              ),
                              label: Text(_isLocked ? 'LOCK 고정' : 'FLEX 유연'),
                              selected: _isLocked,
                              selectedColor: colors.lockSealBg,
                              onSelected: (v) => setState(() => _isLocked = v),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),

                      // #tags editor
                      Text(
                        '#해시태그',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_tags.isNotEmpty) ...<Widget>[
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final tag in _tags)
                              InputChip(
                                label: Text('#$tag'),
                                backgroundColor: colors.flexBg,
                                labelStyle: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: colors.primary,
                                ),
                                onDeleted: () => setState(() => _tags.remove(tag)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _tagController,
                              onSubmitted: (_) => _addTagFromInput(),
                              decoration: const InputDecoration(
                                hintText: '#비오는날, #오션뷰 입력 후 추가',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 46,
                            child: OutlinedButton(
                              onPressed: _addTagFromInput,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                              ),
                              child: const Text('추가'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: <Widget>[
                          for (final tag in suggestedTags)
                            ActionChip(
                              label: Text(
                                '#$tag',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              backgroundColor: _tags.any(
                                (t) => t.toLowerCase() == tag.toLowerCase(),
                              )
                                  ? colors.flexBg
                                  : colors.surfaceMuted,
                              onPressed: () => _toggleSuggestedTag(tag),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                height: AppTokens.kMinDriverTouchHeight,
                child: ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded, size: 20),
                  label: Text(_isEditing ? '수정 저장' : '일정 추가'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatTod(TimeOfDay tod) {
    final hh = tod.hour.toString().padLeft(2, '0');
    final mm = tod.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
