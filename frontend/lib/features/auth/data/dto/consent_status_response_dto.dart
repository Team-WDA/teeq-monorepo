import 'package:json_annotation/json_annotation.dart';
import 'package:teeq/features/auth/data/dto/consent_type_json.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';

part 'consent_status_response_dto.g.dart';

/// 동의 상태 응답(`MemberConsentStatusResponse`).
@JsonSerializable(createToJson: false)
class ConsentStatusResponseDto {
  const ConsentStatusResponseDto({required this.missingConsentTypes});

  factory ConsentStatusResponseDto.fromJson(Map<String, dynamic> json) =>
      _$ConsentStatusResponseDtoFromJson(json);

  final List<String> missingConsentTypes;

  /// 이 앱이 모르는 항목은 화면에서 받을 수 없으므로 뺀다. 넣으면 동의 화면에서 벗어날 수 없다.
  Set<ConsentType> toMissingConsentTypes() => {
    for (final type in ConsentType.values)
      if (missingConsentTypes.contains(consentTypeToJson(type))) type,
  };
}
