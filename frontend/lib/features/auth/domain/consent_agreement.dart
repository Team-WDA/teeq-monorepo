import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';

part 'consent_agreement.freezed.dart';

/// 서버에 기록할 동의 한 건. 동의 시각은 서버가 정한다.
@freezed
abstract class ConsentAgreement with _$ConsentAgreement {
  const factory ConsentAgreement({
    required ConsentType type,

    /// 동의한 문서의 버전. 문서가 없는 항목이면 null이다.
    required String? documentVersion,
  }) = _ConsentAgreement;
}
