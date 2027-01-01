/// Optional on-device public API credentials for enhanced live Korean data.
///
/// Pure Dart (zero Flutter imports, zero `dart:io`). Never serialized into
/// read-only share snapshot tokens.
class PublicApiConfig {
  const PublicApiConfig({
    this.dataGoKrServiceKey = '',
    this.kakaoRestApiKey = '',
  });

  final String dataGoKrServiceKey;
  final String kakaoRestApiKey;

  bool get hasDataGoKrKey => dataGoKrServiceKey.trim().isNotEmpty;
  bool get hasKakaoKey => kakaoRestApiKey.trim().isNotEmpty;

  /// Reads optional `--dart-define` build-time keys when available.
  factory PublicApiConfig.fromEnvironment() {
    return const PublicApiConfig(
      dataGoKrServiceKey: String.fromEnvironment('DATA_GO_KR_API_KEY'),
      kakaoRestApiKey: String.fromEnvironment('KAKAO_REST_API_KEY'),
    );
  }

  PublicApiConfig copyWith({
    String? dataGoKrServiceKey,
    String? kakaoRestApiKey,
  }) {
    return PublicApiConfig(
      dataGoKrServiceKey: dataGoKrServiceKey ?? this.dataGoKrServiceKey,
      kakaoRestApiKey: kakaoRestApiKey ?? this.kakaoRestApiKey,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'dataGoKrServiceKey': dataGoKrServiceKey,
        'kakaoRestApiKey': kakaoRestApiKey,
      };

  factory PublicApiConfig.fromJson(Map<String, dynamic> json) {
    return PublicApiConfig(
      dataGoKrServiceKey: json['dataGoKrServiceKey']?.toString() ?? '',
      kakaoRestApiKey: json['kakaoRestApiKey']?.toString() ?? '',
    );
  }
}
