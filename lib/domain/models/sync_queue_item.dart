import 'enums.dart';

/// Persisted outbound sync item for offline-first calendar/share updates.
class SyncQueueItem {
  SyncQueueItem({
    required this.id,
    required this.type,
    required Map<String, dynamic> payload,
    this.attemptCount = 0,
    required this.nextRetryAt,
    required this.createdAt,
    this.lastError,
  }) : payload = Map<String, dynamic>.unmodifiable(<String, dynamic>{
          ...payload,
          loopPreventionKey: loopPreventionValue,
        });

  static const String loopPreventionKey = 'x_planb_source';
  static const String loopPreventionValue = 'planb_kr';

  final String id;
  final SyncTaskType type;
  final Map<String, dynamic> payload;
  final int attemptCount;
  final DateTime nextRetryAt;
  final DateTime createdAt;
  final String? lastError;

  SyncQueueItem copyWith({
    String? id,
    SyncTaskType? type,
    Map<String, dynamic>? payload,
    int? attemptCount,
    DateTime? nextRetryAt,
    DateTime? createdAt,
    Object? lastError = _unset,
  }) {
    return SyncQueueItem(
      id: id ?? this.id,
      type: type ?? this.type,
      payload: payload ?? this.payload,
      attemptCount: attemptCount ?? this.attemptCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      createdAt: createdAt ?? this.createdAt,
      lastError: identical(lastError, _unset)
          ? this.lastError
          : lastError as String?,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'type': type.toJson(),
        'payload': payload,
        'attemptCount': attemptCount,
        'nextRetryAt': nextRetryAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        if (lastError != null) 'lastError': lastError,
      };

  factory SyncQueueItem.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'] as Map<String, dynamic>? ?? const {};
    return SyncQueueItem(
      id: json['id'] as String,
      type: SyncTaskType.fromJson(json['type'] as String),
      payload: rawPayload,
      attemptCount: (json['attemptCount'] as num?)?.toInt() ?? 0,
      nextRetryAt: DateTime.parse(json['nextRetryAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastError: json['lastError'] as String?,
    );
  }

  static const Object _unset = Object();
}
