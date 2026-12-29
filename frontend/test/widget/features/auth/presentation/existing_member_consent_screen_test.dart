import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:teeq/app.dart';
import 'package:teeq/core/auth/auth_tokens.dart';
import 'package:teeq/core/auth/login_type.dart';
import 'package:teeq/core/auth/member.dart';
import 'package:teeq/core/auth/sign_in_result.dart';
import 'package:teeq/core/auth/token_storage.dart';
import 'package:teeq/core/error/app_exception.dart';
import 'package:teeq/core/error/error_code.dart';
import 'package:teeq/core/permission/microphone_permission_prompt.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/router/splash_minimum_display_controller.dart';
import 'package:teeq/core/ui/button/app_back_button.dart';
import 'package:teeq/core/ui/button/destructive_tonal_button.dart';
import 'package:teeq/core/ui/button/primary_filled_button.dart';
import 'package:teeq/core/ui/checkbox/rounded_square_checkbox.dart';
import 'package:teeq/features/app_update/domain/app_update_requirement.dart';
import 'package:teeq/features/app_update/presentation/app_update_controller.dart';
import 'package:teeq/features/app_update/presentation/update_required_screen.dart';
import 'package:teeq/features/auth/data/auth_repository_impl.dart';
import 'package:teeq/features/auth/data/firebase_auth_credential_provider.dart';
import 'package:teeq/features/auth/domain/consent_agreement.dart';
import 'package:teeq/features/auth/domain/consent_type.dart';
import 'package:teeq/features/auth/presentation/existing_member_consent_screen.dart';
import 'package:teeq/features/auth/presentation/welcome_screen.dart';
import 'package:teeq/features/error/presentation/error_screen.dart';
import 'package:teeq/features/feedback/data/feedback_repository_impl.dart';
import 'package:teeq/features/feedback/domain/feedback_status.dart';
import 'package:teeq/features/feedback/domain/pending_feedback.dart';
import 'package:teeq/features/feedback/presentation/screens/call_closing_screen.dart';
import 'package:teeq/features/home/data/home_repository_impl.dart';
import 'package:teeq/features/home/domain/character_mood.dart';
import 'package:teeq/features/home/domain/home_summary.dart';
import 'package:teeq/features/home/presentation/home_screen.dart';
import 'package:teeq/features/my_page/presentation/legal_document_screen.dart';
import 'package:teeq/features/onboarding/domain/character_type.dart';
import 'package:teeq/features/onboarding/presentation/onboarding_introduction_screen.dart';

import '../../../../support/fake_analytics_gateway.dart';
import '../../../../support/fake_app_permission_gateway.dart';
import '../../../../support/fake_app_update_controller.dart';
import '../../../../support/fake_auth_credential_provider.dart';
import '../../../../support/fake_auth_repository.dart';
import '../../../../support/fake_feedback_repository.dart';
import '../../../../support/fake_home_repository.dart';
import '../../../../support/fake_splash_minimum_display_controller.dart';
import '../../../../support/fake_token_storage.dart';

const _member = Member(
  memberId: 'member-1',
  nickname: '소연',
  hasAiCharacter: true,
  loginType: LoginType.google,
);

const _tokens = AuthTokens(accessToken: 'access', refreshToken: 'refresh');

const _homeSummary = HomeSummary(
  characterName: '티티',
  characterType: CharacterType.character1,
  characterMood: CharacterMood.welcome,
  personalityTags: ['다정함', '차분함', '유쾌함'],
  greeting: '안녕',
);

const _newConsentTypes = {
  ConsentType.ageOverFourteen,
  ConsentType.externalAiTransfer,
};

final _networkError = DioException(
  requestOptions: RequestOptions(path: '/api/members/me/consents'),
  type: DioExceptionType.connectionError,
);

FakeAuthRepository _repository({
  Set<ConsentType> missingConsentTypes = _newConsentTypes,
  Object? fetchError,
  Object? agreeError,
  Member member = _member,
}) => FakeAuthRepository(
  member: member,
  signInResult: SignInResult(tokens: _tokens, member: member),
  missingConsentTypes: missingConsentTypes,
  fetchMissingConsentTypesError: fetchError,
  agreeToConsentsError: agreeError,
);

/// 실제 라우터로 앱을 시작한다. [isTokenStored]이면 저장된 세션으로, 아니면 로그아웃 상태로 켠다.
Future<FakeTokenStorage> _launchApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  bool isTokenStored = true,
  HomeSummary homeSummary = _homeSummary,
  AppUpdateRequirement? updateRequirement,
}) async {
  // 앞 테스트의 가짜 시간 안에서 끝난 문서 읽기를 재사용하면 완료되지 않으므로 비운다.
  rootBundle.clear();
  final tokenStorage = FakeTokenStorage(
    storedTokens: isTokenStored ? _tokens : null,
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        ...analyticsTestOverrides(),
        microphonePermissionPromptProvider.overrideWithValue(
          FakeMicrophonePermissionPrompt(),
        ),
        splashMinimumDisplayControllerProvider.overrideWith(
          () => FakeSplashMinimumDisplayController(true),
        ),
        appUpdateControllerProvider.overrideWith(
          () => FakeAppUpdateController(requirement: updateRequirement),
        ),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(repository),
        authCredentialProviderProvider.overrideWithValue(
          FakeAuthCredentialProvider(),
        ),
        homeRepositoryProvider.overrideWithValue(
          FakeHomeRepository(summary: homeSummary),
        ),
        feedbackRepositoryProvider.overrideWithValue(
          FakeFeedbackRepository(
            status: const FeedbackStatus(
              callIndex: 1,
              previousCallRecallRequired: false,
              requiredFeedbackSubmitted: false,
            ),
          ),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
  return tokenStorage;
}

Future<void> _agreeAll(WidgetTester tester) async {
  await tester.tap(find.text('전체 동의'));
  await tester.pump();
}

Future<void> _submit(WidgetTester tester) async {
  await tester.tap(find.text('동의하고 계속하기'));
  await tester.pumpAndSettle();
}

VoidCallback? _agreeButtonOnPressed(WidgetTester tester) => tester
    .widget<PrimaryFilledButton>(find.byType(PrimaryFilledButton))
    .onPressed;

void main() {
  testWidgets('기록이 없는 회원은 홈보다 먼저 빠진 항목만 묻고, 동의하면 홈으로 간다', (tester) async {
    final repository = _repository();
    await _launchApp(tester, repository);

    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.text('계속하려면 동의가 필요해'), findsOneWidget);
    expect(find.text('[필수] 만 14세 이상입니다'), findsOneWidget);
    expect(find.text('[필수] 외부 AI 전송 동의'), findsOneWidget);
    expect(find.text('[필수] 서비스 이용약관 동의'), findsNothing);
    expect(find.text('[필수] 개인정보 수집·이용 동의'), findsNothing);
    expect(find.byType(AppBackButton), findsNothing);
    expect(_agreeButtonOnPressed(tester), isNull);

    await _agreeAll(tester);
    await _submit(tester);

    // 버전은 앱에 들어 있는 문서의 값 그대로다.
    expect(repository.agreedConsents, const [
      ConsentAgreement(
        type: ConsentType.ageOverFourteen,
        documentVersion: null,
      ),
      ConsentAgreement(
        type: ConsentType.externalAiTransfer,
        documentVersion: 'v2.0',
      ),
    ]);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ExistingMemberConsentScreen), findsNothing);
  });

  testWidgets('하나만 체크하면 계속할 수 없다', (tester) async {
    await _launchApp(tester, _repository());

    await tester.tap(find.text('[필수] 만 14세 이상입니다'));
    await tester.pump();

    expect(_agreeButtonOnPressed(tester), isNull);
  });

  testWidgets('모두 동의한 회원은 바로 홈으로 간다', (tester) async {
    await _launchApp(tester, _repository(missingConsentTypes: const {}));

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('로그인한 직후에도 홈보다 먼저 묻는다', (tester) async {
    await _launchApp(tester, _repository(), isTokenStored: false);
    expect(find.byType(WelcomeScreen), findsOneWidget);

    await tester.tap(find.text('Google로 시작하기'));
    await tester.pumpAndSettle();

    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('상태 조회가 실패하면 홈으로 보낸다', (tester) async {
    await _launchApp(tester, _repository(fetchError: _networkError));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ErrorScreen), findsNothing);
  });

  testWidgets('하드웨어 뒤로 가기와 다른 경로 이동으로 건너뛸 수 없다', (tester) async {
    await _launchApp(tester, _repository());
    final platformCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // 되돌아갈 화면이 없으므로 운영체제가 앱을 닫는다. 홈은 열리지 않는다.
    expect(platformCalls, contains('SystemNavigator.pop'));
    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);

    for (final location in [AppRoutes.home, AppRoutes.myPage, AppRoutes.call]) {
      GoRouter.of(tester.element(find.byType(ExistingMemberConsentScreen)))
          .go(location);
      await tester.pumpAndSettle();
      expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    }
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets('상세를 보고 돌아와도 체크가 유지된다', (tester) async {
    await _launchApp(tester, _repository());
    await tester.tap(find.text('[필수] 만 14세 이상입니다'));
    await tester.pump();

    await tester.tap(find.text('[필수] 외부 AI 전송 동의'));
    await tester.pumpAndSettle();
    expect(find.byType(LegalDocumentScreen), findsOneWidget);
    expect(find.text('외부 AI 데이터 전송 안내'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    expect(
      tester
          .widgetList<RoundedSquareCheckbox>(find.byType(RoundedSquareCheckbox))
          .map((checkbox) => checkbox.isChecked),
      [false, true, false],
    );
  });

  testWidgets('로그아웃하면 시작 화면으로 나간다', (tester) async {
    final repository = _repository();
    final tokenStorage = await _launchApp(tester, repository);

    await tester.tap(find.text('로그아웃'));
    await tester.pumpAndSettle();

    expect(repository.logoutCount, 1);
    expect(repository.agreeToConsentsCount, 0);
    expect(tokenStorage.storedTokens, isNull);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  for (final (name, error) in [
    ('네트워크', _networkError as Object),
    (
      '서버',
      const ApiException(
        errorCode: ErrorCode.internalServerError,
        httpStatus: 500,
      ),
    ),
  ]) {
    testWidgets('저장이 $name 오류로 실패하면 체크를 유지한 채 머물고 다시 시도할 수 있다', (tester) async {
      final repository = _repository(agreeError: error);
      await _launchApp(tester, repository);
      await _agreeAll(tester);

      await tester.tap(find.text('동의하고 계속하기'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
      expect(find.byType(ErrorScreen), findsNothing);
      expect(find.text(AppException.from(error).userMessage), findsOneWidget);
      expect(_agreeButtonOnPressed(tester), isNotNull);

      repository.agreeToConsentsError = null;
      await _submit(tester);
      expect(repository.agreeToConsentsCount, 2);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }

  testWidgets('저장 중에는 다시 누르거나 로그아웃할 수 없다', (tester) async {
    final gate = Completer<void>();
    final repository = _repository()..agreeToConsentsGate = gate;
    await _launchApp(tester, repository);
    await _agreeAll(tester);

    await tester.tap(find.text('동의하고 계속하기'));
    await tester.tap(find.text('동의하고 계속하기'));
    await tester.pump();
    await tester.tap(find.byType(PrimaryFilledButton));
    await tester.tap(find.byType(DestructiveTonalButton));
    await tester.pump();

    expect(repository.agreeToConsentsCount, 1);
    expect(repository.logoutCount, 0);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('저장 중 세션이 만료되면 시작 화면으로 간다', (tester) async {
    await _launchApp(
      tester,
      _repository(
        agreeError: const ApiException(
          errorCode: ErrorCode.expiredToken,
          httpStatus: 401,
        ),
      ),
    );
    await _agreeAll(tester);
    await _submit(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(ExistingMemberConsentScreen), findsNothing);
  });

  testWidgets('강제 업데이트가 필요하면 동의를 묻지 않는다', (tester) async {
    final repository = _repository();
    await _launchApp(
      tester,
      repository,
      updateRequirement: const AppUpdateRequirement(
        minimumVersion: '9.9.9',
        storeUrl: 'https://store.example.test/teeq',
      ),
    );

    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    expect(repository.fetchMissingConsentTypesCount, 0);
  });

  testWidgets('캐릭터가 없는 회원은 동의한 뒤 온보딩으로 간다', (tester) async {
    await _launchApp(
      tester,
      _repository(member: _member.copyWith(hasAiCharacter: false)),
    );
    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    expect(find.byType(OnboardingIntroductionScreen), findsNothing);

    await _agreeAll(tester);
    await _submit(tester);

    expect(find.byType(OnboardingIntroductionScreen), findsOneWidget);
  });

  testWidgets('대기 피드백은 동의를 마치고 홈에 도착한 뒤에 열린다', (tester) async {
    await _launchApp(
      tester,
      _repository(),
      homeSummary: _homeSummary.copyWith(
        pendingFeedback: const PendingFeedback(
          callSessionId: 'call-1',
          callIndex: 1,
        ),
      ),
    );
    expect(find.byType(ExistingMemberConsentScreen), findsOneWidget);
    expect(find.byType(CallClosingScreen), findsNothing);

    await _agreeAll(tester);
    await _submit(tester);

    expect(find.byType(CallClosingScreen), findsOneWidget);
  });
}
