import 'package:teeq/features/my_page/domain/legal_document.dart';

/// 서비스를 쓰려면 받아야 하는 필수 동의 항목. 선언 순서가 화면에 보여 주는 순서다.
enum ConsentType {
  ageOverFourteen(label: '[필수] 만 14세 이상입니다', document: null),
  serviceTerms(
    label: '[필수] 서비스 이용약관 동의',
    document: LegalDocumentType.serviceTerms,
  ),
  privacyPolicy(
    label: '[필수] 개인정보 수집·이용 동의',
    document: LegalDocumentType.privacyPolicy,
  ),
  externalAiTransfer(
    label: '[필수] 외부 AI 전송 동의',
    document: LegalDocumentType.externalAiTransfer,
  );

  const ConsentType({required this.label, required this.document});

  /// 동의 목록에 보여 주는 문구.
  final String label;

  /// 상세 내용으로 보여 주고 동의 기록에 버전을 남기는 문서. 문서가 없는 항목이면 null이다.
  final LegalDocumentType? document;
}
