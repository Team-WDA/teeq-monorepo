import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';

part 'missing_consent_types_controller.g.dart';

/// 로그인한 회원에게 아직 받지 못한 동의 항목. 비어 있지 않으면 라우터가 동의 화면으로 보낸다.
/// 로그인할 때마다 인증 흐름이 새로 채우며, 동의 상태를 확인하지 못했으면 비워 둔다.
@Riverpod(keepAlive: true)
class MissingConsentTypesController extends _$MissingConsentTypesController {
  @override
  Set<ConsentType> build() => const {};

  void update(Set<ConsentType> types) {
    state = types;
  }
}
