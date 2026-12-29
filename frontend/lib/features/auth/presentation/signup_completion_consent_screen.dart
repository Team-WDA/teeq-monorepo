import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:teeq/core/design/app_spacing.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/ui/button/primary_filled_button.dart';
import 'package:teeq/core/ui/heading/screen_title_with_description_heading.dart';
import 'package:teeq/core/ui/layout/bottom_action_screen_layout.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';
import 'package:teeq/features/auth/domain/signup_draft.dart';
import 'package:teeq/features/auth/presentation/signup_draft_controller.dart';
import 'package:teeq/features/auth/presentation/widgets/required_consent_checklist.dart';

/// 로그인 후 가입이 필요한 계정(Apple, Google, 이메일)의 약관 동의 화면. 동의를 받아 닉네임 단계로 넘긴다.
/// 뒤로 가면 시작 화면으로 돌아가며, Firebase 로그아웃은 하지 않는다.
class SignupCompletionConsentScreen extends ConsumerStatefulWidget {
  const SignupCompletionConsentScreen({super.key});

  @override
  ConsumerState<SignupCompletionConsentScreen> createState() =>
      _SignupCompletionConsentScreenState();
}

class _SignupCompletionConsentScreenState
    extends ConsumerState<SignupCompletionConsentScreen> {
  bool _isNicknameStepOpen = false;
  Set<ConsentType> _agreedConsentTypes = const {};

  bool get _canProceed => _agreedConsentTypes.containsAll(ConsentType.values);

  Future<void> _proceed() async {
    // 닉네임 화면이 열려 있는 동안 연속 탭으로 중복 이동하지 않는다.
    if (_isNicknameStepOpen) {
      return;
    }
    _isNicknameStepOpen = true;
    ref
        .read(signupDraftControllerProvider.notifier)
        .save(
          SignupDraft.empty.copyWith(agreedConsentTypes: _agreedConsentTypes),
        );
    await context.push(AppRoutes.signupNickname);
    _isNicknameStepOpen = false;
  }

  // 닉네임 화면 가드가 go로 들어온 경우처럼 되돌아갈 화면이 없으면 시작 화면으로 보낸다.
  void _goBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    // 이 화면이 스택에 있는 동안 가입 입력값 provider를 유지한다.
    ref.watch(signupDraftControllerProvider);
    return BottomActionScreenLayout(
      onBackPressed: _goBack,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenTitleWithDescriptionHeading(
            title: 'TeeQ를\n시작하기 전에',
            description: '서비스 이용을 위해\n약관 동의가 필요해.',
          ),
          const SizedBox(height: AppSpacing.space40),
          RequiredConsentChecklist(
            requiredConsentTypes: ConsentType.values.toSet(),
            agreedConsentTypes: _agreedConsentTypes,
            onChanged: (types) => setState(() => _agreedConsentTypes = types),
          ),
        ],
      ),
      bottomAction: PrimaryFilledButton(
        label: '다음',
        onPressed: _canProceed ? _proceed : null,
      ),
    );
  }
}
