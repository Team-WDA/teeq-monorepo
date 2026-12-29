import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/error/error_handler.dart';
import 'package:teeq/core/ui/button/destructive_tonal_button.dart';
import 'package:teeq/core/ui/button/primary_filled_button.dart';
import 'package:teeq/core/ui/heading/screen_title_with_description_heading.dart';
import 'package:teeq/core/ui/layout/bottom_action_screen_layout.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';
import 'package:teeq/features/auth/presentation/auth_flow_provider.dart';
import 'package:teeq/features/auth/presentation/missing_consent_types_controller.dart';
import 'package:teeq/features/auth/presentation/widgets/required_consent_checklist.dart';

/// 동의 기록이 없는 기존 회원에게 홈보다 먼저 보여 주는 동의 화면. 빠진 항목만 받는다.
/// 동의하거나 로그아웃해야 벗어날 수 있고, 두 경우 모두 라우터가 다음 화면을 정한다.
class ExistingMemberConsentScreen extends ConsumerStatefulWidget {
  const ExistingMemberConsentScreen({super.key});

  @override
  ConsumerState<ExistingMemberConsentScreen> createState() =>
      _ExistingMemberConsentScreenState();
}

class _ExistingMemberConsentScreenState
    extends ConsumerState<ExistingMemberConsentScreen> {
  /// 저장 직후 화면이 전환되는 동안 목록이 비어 보이지 않도록 들어올 때의 항목을 유지한다.
  late final Set<ConsentType> _requestedConsentTypes = ref.read(
    missingConsentTypesControllerProvider,
  );
  Set<ConsentType> _agreedConsentTypes = const {};
  bool _isAgreeInProgress = false;
  bool _isLogoutInProgress = false;

  bool get _isRequestInProgress => _isAgreeInProgress || _isLogoutInProgress;

  bool get _canAgree =>
      !_isLogoutInProgress &&
      _agreedConsentTypes.containsAll(_requestedConsentTypes);

  Future<void> _agree() async {
    // 리빌드 전에 들어오는 연속 탭도 막는다.
    if (_isRequestInProgress) {
      return;
    }
    setState(() => _isAgreeInProgress = true);
    // 화면이 먼저 사라져도 오류를 전달할 수 있게 await 전에 가져온다.
    final authFlow = ref.read(authFlowProvider);
    final errorHandler = ref.read(errorHandlerProvider);
    try {
      await authFlow.agreeToConsents(_requestedConsentTypes);
    } on Object catch (error) {
      // 체크한 내용을 그대로 두고 다시 시도할 수 있게 이 화면에 머문다.
      errorHandler.handleOnCurrentScreen(error);
    } finally {
      if (mounted) {
        setState(() => _isAgreeInProgress = false);
      }
    }
  }

  /// 로그아웃은 서버 실패와 무관하게 항상 로그아웃 상태로 끝나므로 재진입만 막는다.
  void _logout() {
    if (_isRequestInProgress) {
      return;
    }
    setState(() => _isLogoutInProgress = true);
    ref.read(authFlowProvider).logout();
  }

  @override
  Widget build(BuildContext context) {
    return BottomActionScreenLayout(
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.space40),
          const ScreenTitleWithDescriptionHeading(
            title: '계속하려면 동의가 필요해',
            description: '더 안전하게 이야기할 수 있도록 약관과 안내가 바뀌었어. 아래 내용을 확인하고 동의해줘.',
          ),
          const SizedBox(height: AppSpacing.space40),
          RequiredConsentChecklist(
            requiredConsentTypes: _requestedConsentTypes,
            agreedConsentTypes: _agreedConsentTypes,
            onChanged: (types) => setState(() => _agreedConsentTypes = types),
          ),
        ],
      ),
      bottomAction: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PrimaryFilledButton(
            label: '동의하고 계속하기',
            isLoading: _isAgreeInProgress,
            onPressed: _canAgree ? _agree : null,
          ),
          const SizedBox(height: AppSpacing.space8),
          DestructiveTonalButton(
            label: '로그아웃',
            isLoading: _isLogoutInProgress,
            onPressed: _logout,
          ),
        ],
      ),
    );
  }
}
