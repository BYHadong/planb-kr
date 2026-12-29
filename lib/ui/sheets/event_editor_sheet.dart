// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/geo_coord.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/models/trip_plan.dart';
import '../../domain/repositories/service_contracts.dart';
import '../../domain/services/address_smart_parser.dart';
import '../../domain/services/korea_poi_directory.dart';
import '../../domain/services/mood_tile_catalog.dart';
import '../widgets/mood_tile_image.dart';

/// Full-featured bottom sheet for creating or editing a [TimelineEvent]
/// with bundled mood-tile gallery, `#tag` editor, time pickers, `LOCK` switch,
/// deletion confirmation, and offline-first Smart Address Assistant.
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
  late final TextEditingController _placeSearchController;

  late int _dayIndex;
  late EventCategory _category;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late bool _isIndoor;
  late bool _isLocked;
  late List<String> _tags;
  String? _selectedMoodTileId;

  // Smart Address Assistant state
  GeoCoord? _resolvedCoord;
  late bool _isApproximateLocation;
  bool _isLocatingGps = false;
  bool _isSearchingPlaces = false;
  bool _showPlaceSearchPanel = false;
  List<ResolvedPlaceSuggestion> _placeSearchResults =
      const <ResolvedPlaceSuggestion>[];
  List<ResolvedPlaceSuggestion> _nearbyQuickPicks =
      const <ResolvedPlaceSuggestion>[];
  String? _locationBannerMessage;
  bool _locationBannerIsSuccess = false;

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
    _placeSearchController = TextEditingController();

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

    _resolvedCoord = (ev != null && !ev.isApproximateLocation) ? ev.coord : null;
    _isApproximateLocation = ev?.isApproximateLocation ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _tagController.dispose();
    _placeSearchController.dispose();
    super.dispose();
  }

  GeoCoord _anchorCoordForDay(TripPlan? trip) {
    final existing = widget.existingEvent;
    if (existing != null) return existing.coord;
    if (trip != null) {
      final dayEvents = trip.eventsForDay(_dayIndex);
      if (dayEvents.isNotEmpty) return dayEvents.last.coord;
      if (trip.regionCode.toUpperCase().contains('GANGNEUNG')) {
        return const GeoCoord(lat: 37.7519, lng: 128.8761);
      }
    }
    return const GeoCoord(lat: 33.4996, lng: 126.5312);
  }

  TimelineEvent _buildDraftPreviewEvent({
    GeoCoord? overrideCoord,
    String? overrideAddress,
    bool? overrideIsApproximate,
  }) {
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
    final coord =
        overrideCoord ?? _resolvedCoord ?? _anchorCoordForDay(trip);

    return TimelineEvent(
      id: existing?.id ?? 'ev_${DateTime.now().microsecondsSinceEpoch}',
      dayIndex: _dayIndex,
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim(),
      category: _category,
      startTime: start,
      endTime: end,
      coord: coord,
      address: overrideAddress ?? _addressController.text.trim(),
      isLocked: _isLocked,
      isIndoor: _isIndoor,
      isApproximateLocation: overrideIsApproximate ?? _isApproximateLocation,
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

  void _applyPoiMatch(KoreaPoiEntry poi) {
    setState(() {
      _addressController.text = poi.roadAddress;
      _resolvedCoord = poi.coord;
      _isApproximateLocation = false;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = poi.name;
      }
      if (_tags.isEmpty && poi.defaultTags.isNotEmpty) {
        _tags = List<String>.from(MoodTileCatalog.sanitizeTags(poi.defaultTags));
      }
      _locationBannerMessage = '"${poi.name}" 도로명 주소와 좌표를 반영했습니다.';
      _locationBannerIsSuccess = true;
    });
  }

  void _applySuggestion(
    ResolvedPlaceSuggestion suggestion, {
    bool closeSearchPanel = true,
  }) {
    setState(() {
      _addressController.text = suggestion.roadAddress;
      _resolvedCoord = suggestion.coord;
      _isApproximateLocation = false;
      if (_titleController.text.trim().isEmpty) {
        _titleController.text = suggestion.title;
        if (suggestion.category != null) {
          _category = suggestion.category!;
        }
        if (suggestion.isIndoor != null) {
          _isIndoor = suggestion.isIndoor!;
        }
      }
      if (_tags.isEmpty && suggestion.defaultTags.isNotEmpty) {
        _tags = List<String>.from(
          MoodTileCatalog.sanitizeTags(suggestion.defaultTags),
        );
      }
      if (closeSearchPanel) {
        _showPlaceSearchPanel = false;
      }
      _locationBannerMessage = '"${suggestion.title}" 주소와 좌표를 반영했습니다.';
      _locationBannerIsSuccess = true;
    });
  }

  void _updateSyncSearchResults(String query) {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      setState(() => _placeSearchResults = const <ResolvedPlaceSuggestion>[]);
      return;
    }
    final trip = ref.read(tripControllerProvider).activeTrip;
    final matches = KoreaPoiDirectory.search(
      trimmed,
      regionCode: trip?.regionCode,
      near: _anchorCoordForDay(trip),
      limit: 5,
    );
    setState(() {
      _placeSearchResults = matches
          .map(
            (e) => ResolvedPlaceSuggestion(
              title: e.name,
              roadAddress: e.roadAddress,
              coord: e.coord,
              sourceLabel: '내장 POI',
              category: e.category,
              isIndoor: e.isIndoor,
              defaultTags: e.defaultTags,
              detectedVehicleHint: e.detectedVehicleHint,
            ),
          )
          .toList();
    });
  }

  Future<void> _runAsyncPlaceSearch() async {
    final query = _placeSearchController.text.trim();
    if (query.isEmpty) return;
    setState(() => _isSearchingPlaces = true);
    final state = ref.read(tripControllerProvider);
    final resolver = ref.read(addressResolverServiceProvider);
    final results = await resolver.searchSuggestions(
      query: query,
      regionCode: state.activeTrip?.regionCode,
      near: _anchorCoordForDay(state.activeTrip),
      isOnline: state.isOnline,
      limit: 5,
    );
    if (!mounted) return;
    setState(() {
      _placeSearchResults = results;
      _isSearchingPlaces = false;
    });
  }

  Future<void> _handleCurrentLocation() async {
    if (_isLocatingGps) return;
    setState(() {
      _isLocatingGps = true;
      _locationBannerMessage = null;
    });
    final state = ref.read(tripControllerProvider);
    final resolver = ref.read(addressResolverServiceProvider);
    final res = await resolver.resolveCurrentLocation(
      regionCode: state.activeTrip?.regionCode ?? 'JEJU',
      fallbackAnchor: _anchorCoordForDay(state.activeTrip),
      isOnline: state.isOnline,
    );
    if (!mounted) return;
    setState(() {
      _isLocatingGps = false;
      _nearbyQuickPicks = res.suggestions.take(5).toList();
      if (res.resolved != null && !res.usedFallbackAnchor) {
        _addressController.text = res.resolved!.roadAddress;
        _resolvedCoord = res.resolved!.coord;
        _isApproximateLocation = false;
        _locationBannerMessage =
            '현위치 주소를 반영했습니다. 아래 주변 장소를 바로 선택할 수도 있어요.';
        _locationBannerIsSuccess = true;
      } else {
        _locationBannerMessage =
            res.noticeMessageKo ?? '현재 위치를 확인하지 못했습니다. 주변 장소를 선택해 주세요.';
        _locationBannerIsSuccess = false;
      }
    });
  }

  void _handleExtractFromText() {
    final trip = ref.read(tripControllerProvider).activeTrip;
    final parsed = AddressSmartParser.parse(
      '${_addressController.text} ${_notesController.text}',
      titleHint: _titleController.text,
      regionCode: trip?.regionCode,
      fallbackAnchor: _anchorCoordForDay(trip),
    );
    setState(() {
      if (parsed.matchedPoi != null) {
        _addressController.text = parsed.matchedPoi!.roadAddress;
        _resolvedCoord = parsed.matchedPoi!.coord;
        _isApproximateLocation = false;
        _locationBannerMessage =
            '"${parsed.matchedPoi!.name}" 도로명 주소와 좌표를 추출했습니다.';
        _locationBannerIsSuccess = true;
      } else if (parsed.cleanAddress != null &&
          parsed.cleanAddress!.isNotEmpty) {
        _addressController.text = parsed.cleanAddress!;
        _resolvedCoord = parsed.isVerifiedCoord ? parsed.coord : _resolvedCoord;
        _isApproximateLocation = !parsed.isVerifiedCoord;
        _locationBannerMessage = parsed.isVerifiedCoord
            ? '텍스트에서 주소와 좌표를 추출했습니다.'
            : '텍스트에서 주소 문구를 정리했습니다. 필요 시 장소 검색으로 확정해 주세요.';
        _locationBannerIsSuccess = true;
      } else {
        _locationBannerMessage = '추출할 주소나 업체명을 찾지 못했습니다.';
        _locationBannerIsSuccess = false;
      }
    });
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

    final trip = ref.read(tripControllerProvider).activeTrip;
    final anchor = _anchorCoordForDay(trip);
    final rawAddress = _addressController.text.trim();

    String finalAddress;
    GeoCoord finalCoord;
    bool finalIsApproximate;

    if (_resolvedCoord != null && rawAddress.isNotEmpty) {
      finalAddress = rawAddress;
      finalCoord = _resolvedCoord!;
      finalIsApproximate = false;
    } else if (rawAddress.isEmpty) {
      final parsed = AddressSmartParser.parse(
        '$title ${_notesController.text}',
        titleHint: title,
        regionCode: trip?.regionCode,
        fallbackAnchor: anchor,
      );
      if (parsed.matchedPoi != null) {
        finalAddress = parsed.matchedPoi!.roadAddress;
        finalCoord = parsed.matchedPoi!.coord;
        finalIsApproximate = false;
      } else {
        finalAddress = '';
        finalCoord = parsed.coord ?? anchor;
        finalIsApproximate = true;
      }
    } else {
      final parsed = AddressSmartParser.parse(
        rawAddress,
        titleHint: title,
        regionCode: trip?.regionCode,
        fallbackAnchor: anchor,
      );
      if (parsed.matchedPoi != null && parsed.isVerifiedCoord) {
        finalAddress = parsed.matchedPoi!.roadAddress;
        finalCoord = parsed.matchedPoi!.coord;
        finalIsApproximate = false;
      } else if (parsed.cleanAddress != null &&
          parsed.cleanAddress!.isNotEmpty) {
        finalAddress = parsed.cleanAddress!;
        finalCoord = parsed.coord ?? anchor;
        finalIsApproximate = !parsed.isVerifiedCoord;
      } else {
        finalAddress = rawAddress;
        finalCoord = parsed.coord ?? anchor;
        finalIsApproximate = true;
      }
    }

    final built = _buildDraftPreviewEvent(
      overrideAddress: finalAddress,
      overrideCoord: finalCoord,
      overrideIsApproximate: finalIsApproximate,
    );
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

    // Synchronous 0ms title -> POI auto-detection (no pending timers!).
    final titleText = _titleController.text.trim();
    final matchedPoi = titleText.length >= 2
        ? KoreaPoiDirectory.matchBestFromText(
            titleText,
            regionCode: trip?.regionCode,
          )
        : null;
    final showTitleAutoBanner = matchedPoi != null &&
        _addressController.text.trim() != matchedPoi.roadAddress;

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

                      // MUST remain find.byType(TextField).first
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

                      // Live Title -> POI Auto-Detection Banner (0ms sync)
                      if (showTitleAutoBanner) ...<Widget>[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.flexBg,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            border: Border.all(
                              color: colors.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 20,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '자동 인식: ${matchedPoi.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: colors.flexText,
                                      ),
                                    ),
                                    Text(
                                      matchedPoi.roadAddress,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 44,
                                child: ElevatedButton(
                                  onPressed: () => _applyPoiMatch(matchedPoi),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  child: const Text(
                                    '주소 채우기',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm + 2),
                      ],

                      // Address input field
                      TextField(
                        controller: _addressController,
                        onChanged: (_) => setState(() {
                          _resolvedCoord = null;
                          _isApproximateLocation = false;
                        }),
                        decoration: InputDecoration(
                          labelText: '주소',
                          hintText: '예) 제주시 애월읍 애월로 11',
                          suffixIcon: _resolvedCoord != null
                              ? Icon(
                                  Icons.verified_rounded,
                                  size: 18,
                                  color: colors.marginSafe,
                                )
                              : null,
                        ),
                      ),
                      if (_addressController.text.trim().isEmpty) ...<Widget>[
                        const SizedBox(height: 5),
                        Text(
                          '주소를 비워두면 업체·장소명으로 자동 보완하거나 상호명 검색 길찾기로 연결됩니다.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: colors.textMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),

                      // 3 One-Tap Smart Address Helper Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          ActionChip(
                            avatar: _isLocatingGps
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    Icons.my_location_rounded,
                                    size: 16,
                                    color: colors.primary,
                                  ),
                            label: const Text('현위치로 입력'),
                            backgroundColor: colors.flexBg,
                            side: BorderSide(
                              color: colors.primary.withValues(alpha: 0.25),
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                            ),
                            onPressed:
                                _isLocatingGps ? null : _handleCurrentLocation,
                          ),
                          ActionChip(
                            avatar: Icon(
                              Icons.search_rounded,
                              size: 16,
                              color: _showPlaceSearchPanel
                                  ? colors.primary
                                  : colors.textSecondary,
                            ),
                            label: const Text('장소·업체 검색'),
                            backgroundColor: _showPlaceSearchPanel
                                ? colors.flexBg
                                : colors.surfaceMuted,
                            side: BorderSide(
                              color: _showPlaceSearchPanel
                                  ? colors.primary
                                  : colors.border,
                            ),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _showPlaceSearchPanel
                                  ? colors.primary
                                  : colors.textPrimary,
                            ),
                            onPressed: () {
                              setState(() {
                                _showPlaceSearchPanel = !_showPlaceSearchPanel;
                                if (_showPlaceSearchPanel &&
                                    _placeSearchController.text.isEmpty &&
                                    _titleController.text.trim().length >= 2) {
                                  _placeSearchController.text =
                                      _titleController.text.trim();
                                  _updateSyncSearchResults(
                                    _placeSearchController.text,
                                  );
                                }
                              });
                            },
                          ),
                          ActionChip(
                            avatar: Icon(
                              Icons.auto_fix_high_rounded,
                              size: 16,
                              color: colors.textSecondary,
                            ),
                            label: const Text('텍스트 주소 추출'),
                            backgroundColor: colors.surfaceMuted,
                            side: BorderSide(color: colors.border),
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: colors.textPrimary,
                            ),
                            onPressed: _handleExtractFromText,
                          ),
                        ],
                      ),

                      // Collapsible Place Search Panel BELOW Address Field
                      if (_showPlaceSearchPanel) ...<Widget>[
                        const SizedBox(height: 8),
                        Material(
                          color: colors.background,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusMd),
                            side: BorderSide(color: colors.border),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: TextField(
                                      controller: _placeSearchController,
                                      onChanged: _updateSyncSearchResults,
                                      onSubmitted: (_) =>
                                          _runAsyncPlaceSearch(),
                                      decoration: const InputDecoration(
                                        hintText:
                                            '쏘카, 롯데렌터카, 성산일출봉, 카페명 검색',
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 44,
                                    child: ElevatedButton(
                                      onPressed: _isSearchingPlaces
                                          ? null
                                          : _runAsyncPlaceSearch,
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                      child: _isSearchingPlaces
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text('검색'),
                                    ),
                                  ),
                                ],
                              ),
                              if (_placeSearchResults.isNotEmpty) ...<Widget>[
                                const SizedBox(height: 8),
                                for (final item
                                    in _placeSearchResults.take(5))
                                  ListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                    leading: Icon(
                                      Icons.place_rounded,
                                      size: 18,
                                      color: colors.primary,
                                    ),
                                    title: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      item.roadAddress,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                    trailing: Text(
                                      item.sourceLabel,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                    onTap: () => _applySuggestion(item),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],

                      // GPS / Parse feedback banner & nearby quick-picks
                      if (_locationBannerMessage != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _locationBannerIsSuccess
                                ? colors.marginSafeBg
                                : colors.marginTightBg,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            border: Border.all(
                              color: (_locationBannerIsSuccess
                                      ? colors.marginSafe
                                      : colors.marginTight)
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                _locationBannerIsSuccess
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.info_outline_rounded,
                                size: 16,
                                color: _locationBannerIsSuccess
                                    ? colors.marginSafe
                                    : colors.marginTight,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _locationBannerMessage!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _locationBannerIsSuccess
                                        ? colors.marginSafe
                                        : colors.marginTight,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_nearbyQuickPicks.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: <Widget>[
                            for (final pick in _nearbyQuickPicks)
                              ActionChip(
                                label: Text(
                                  pick.title,
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                                backgroundColor: colors.surfaceMuted,
                                onPressed: () => _applySuggestion(
                                  pick,
                                  closeSearchPanel: false,
                                ),
                              ),
                          ],
                        ),
                      ],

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

                      // #tags editor (button text '추가' MUST stay find.text('추가').last)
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
                                onDeleted: () =>
                                    setState(() => _tags.remove(tag)),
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
