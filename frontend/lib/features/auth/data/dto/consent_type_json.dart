import 'package:teeq/features/auth/domain/consent_type.dart';

/// 서버의 동의 항목 문자열.
String consentTypeToJson(ConsentType type) => switch (type) {
  ConsentType.ageOverFourteen => 'AGE_OVER_FOURTEEN',
  ConsentType.serviceTerms => 'SERVICE_TERMS',
  ConsentType.privacyPolicy => 'PRIVACY_POLICY',
  ConsentType.externalAiTransfer => 'EXTERNAL_AI_TRANSFER',
};
