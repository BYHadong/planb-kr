import '../models/enums.dart';

/// Parsed, sanitized user intent extracted from a Korean natural-language prompt.
///
/// Pure Dart and web-compatible (no Flutter imports, no `dart:io`).
class KoreanPromptIntent {
  const KoreanPromptIntent({
    required this.sanitizedPrompt,
    this.triggers = const <TriggerVariableChip>{},
    this.preferredCategory,
    this.shiftMinutes,
    this.requestsDrop = false,
  });

  static const int maxPromptLength = 300;

  final String sanitizedPrompt;
  final Set<TriggerVariableChip> triggers;
  final EventCategory? preferredCategory;
  final int? shiftMinutes;
  final bool requestsDrop;

  bool get isEmpty => sanitizedPrompt.isEmpty;

  /// Strips ASCII control characters, normalizes whitespace, and caps length.
  static String sanitize(String? raw) {
    if (raw == null) return '';
    final stripped = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    final collapsed = stripped.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (collapsed.length <= maxPromptLength) return collapsed;
    return collapsed.substring(0, maxPromptLength);
  }

  /// Extracts trigger chips, preferred place category, shift minutes, and drop intent.
  factory KoreanPromptIntent.parse(String? raw) {
    final text = sanitize(raw);
    if (text.isEmpty) {
      return const KoreanPromptIntent(sanitizedPrompt: '');
    }

    final triggers = <TriggerVariableChip>{};
    if (RegExp(r'비\s*오|비\s*내|비\s*예보|우천|소나기|장마|실내').hasMatch(text) ||
        text.contains('비오는')) {
      triggers.add(TriggerVariableChip.rain);
    }
    if (RegExp(r'대기|웨이팅|휴무|문\s*닫|브레이크').hasMatch(text)) {
      triggers.add(TriggerVariableChip.closedOrWait);
    }
    if (RegExp(r'체력|방전|피곤|힘들|휴식').hasMatch(text)) {
      triggers.add(TriggerVariableChip.lowEnergy);
    }
    if (RegExp(r'주차|만차').hasMatch(text)) {
      triggers.add(TriggerVariableChip.parkingAlternative);
    }

    EventCategory? preferredCategory;
    if (RegExp(r'밥집|식당|맛집|점심|저녁|식사').hasMatch(text)) {
      preferredCategory = EventCategory.restaurant;
    } else if (RegExp(r'카페|커피|디저트|베이커리').hasMatch(text)) {
      preferredCategory = EventCategory.cafe;
    } else if (RegExp(r'미술관|박물관|전시|체험').hasMatch(text)) {
      preferredCategory = EventCategory.attraction;
    } else if (RegExp(r'시장|쇼핑').hasMatch(text)) {
      preferredCategory = EventCategory.shopping;
    } else if (RegExp(r'스파|휴식').hasMatch(text)) {
      preferredCategory = EventCategory.rest;
    }

    int? shiftMinutes;
    final shiftMatch = RegExp(r'(\d+)\s*분\s*(?:미뤄|늦춰|연기|뒤로)').firstMatch(text);
    if (shiftMatch != null) {
      final parsed = int.tryParse(shiftMatch.group(1)!);
      if (parsed != null) {
        shiftMinutes = parsed.clamp(5, 180);
      }
    }

    final requestsDrop =
        RegExp(r'빼\s*줘|스킵|제외|건너뛰').hasMatch(text);

    return KoreanPromptIntent(
      sanitizedPrompt: text,
      triggers: triggers,
      preferredCategory: preferredCategory,
      shiftMinutes: shiftMinutes,
      requestsDrop: requestsDrop,
    );
  }
}
