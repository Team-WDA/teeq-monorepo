import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/app.dart';
import 'package:teeq/core/auth/auth_status.dart';
import 'package:teeq/core/auth/auth_status_controller.dart';
import 'package:teeq/core/router/splash_minimum_display_controller.dart';
import 'package:teeq/core/auth/token_storage.dart';
import 'package:teeq/core/error/app_exception.dart';
import 'package:teeq/core/error/error_code.dart';
import 'package:teeq/core/error/error_handler.dart';
import 'package:teeq/core/error/error_messages.dart';
import 'package:teeq/core/logging/app_log_entry.dart';
import 'package:teeq/core/logging/app_log_level.dart';
import 'package:teeq/core/logging/app_logger.dart';
import 'package:teeq/core/permission/microphone_permission_prompt.dart';
import 'package:teeq/core/router/app_router.dart';
import 'package:teeq/core/router/error_page_arguments.dart';
import 'package:teeq/core/ui/toast/toast_controller.dart';
import 'package:teeq/features/error/presentation/error_screen.dart';
import 'package:teeq/features/home/data/home_repository_impl.dart';
import 'package:teeq/features/home/domain/character_mood.dart';
import 'package:teeq/features/home/domain/home_summary.dart';
import 'package:teeq/features/home/presentation/home_screen.dart';
import 'package:teeq/features/onboarding/domain/character_type.dart';

import '../../../support/fake_analytics_gateway.dart';
import '../../../support/fake_app_permission_gateway.dart';
import '../../../support/fake_auth_status_controller.dart';
import '../../../support/fake_splash_minimum_display_controller.dart';
import '../../../support/fake_home_repository.dart';
import '../../../support/fake_token_storage.dart';

const _developerMessage = 'SQL: select * from member -- 내부 정보';

ApiException _api(ErrorCode code, {int status = 400}) => ApiException(
  errorCode: code,
  httpStatus: status,
  developerMessage: _developerMessage,
);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  AuthStatus status = AuthStatus.signedIn,
  FakeTokenStorage? tokenStorage,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...analyticsTestOverrides(),
        microphonePermissionPromptProvider.overrideWithValue(
          FakeMicrophonePermissionPrompt(),
        ),
        splashMinimumDisplayControllerProvider.overrideWith(
          () => FakeSplashMinimumDisplayController(true),
        ),
        tokenStorageProvider.overrideWithValue(
          tokenStorage ?? FakeTokenStorage(),
        ),
        authStatusControllerProvider.overrideWith(
          () => FakeAuthStatusController(status),
        ),
        homeRepositoryProvider.overrideWithValue(
          FakeHomeRepository(
            summary: const HomeSummary(
              characterName: '티티',
              characterType: CharacterType.character1,
              characterMood: CharacterMood.welcome,
              personalityTags: ['다정함', '차분함', '유쾌함'],
              greeting: '안녕',
            ),
          ),
        ),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(App)));
}

void main() {
  testWidgets('toast 경로는 사용자 문구만 보여 주고 developerMessage는 노출하지 않는다', (
    tester,
  ) async {
    final container = await _pumpApp(tester);

    container
        .read(errorHandlerProvider)
        .handle(_api(ErrorCode.duplicateNickname, status: 409));
    await tester.pump();

    expect(container.read(toastControllerProvider), '이미 사용 중인 닉네임이에요.');
    expect(find.text('이미 사용 중인 닉네임이에요.'), findsOneWidget);
    expect(find.textContaining('SQL'), findsNothing);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('errorPage 경로는 extra와 함께 /error로 이동한다', (tester) async {
    final container = await _pumpApp(tester);

    container
        .read(errorHandlerProvider)
        .handle(_api(ErrorCode.internalServerError, status: 500));
    await tester.pumpAndSettle();

    final configuration = container
        .read(appRouterProvider)
        .routerDelegate
        .currentConfiguration;
    expect(configuration.uri.path, '/error');
    final extra = configuration.extra as ErrorPageArguments;
    expect(extra.message, ErrorCode.internalServerError.userMessage);
    expect(extra.retryLocation, '/');
    expect(find.byType(ErrorScreen), findsOneWidget);
    expect(find.textContaining('SQL'), findsNothing);
  });

  testWidgets('handleOnCurrentScreen은 네트워크·서버 오류도 화면을 유지한 채 토스트로 알린다', (
    tester,
  ) async {
    final container = await _pumpApp(tester);

    for (final error in [
      const NetworkException(NetworkFailureKind.timeout),
      _api(ErrorCode.internalServerError, status: 500),
    ]) {
      container.read(errorHandlerProvider).handleOnCurrentScreen(error);
      await tester.pump();

      expect(container.read(toastControllerProvider), error.userMessage);
      expect(find.byType(ErrorScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    }

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('이미 /error면 기존 retryLocation을 유지한다', (tester) async {
    // 홈(/)이 아닌 위치에서 시작해야 기본값(/)으로 되돌아가는 버그를 잡아낼 수 있다.
    final container = await _pumpApp(tester, status: AuthStatus.signedOut);
    final handler = container.read(errorHandlerProvider);

    handler.handle(const NetworkException(NetworkFailureKind.timeout));
    await tester.pumpAndSettle();
    handler.handle(const NetworkException(NetworkFailureKind.connection));
    await tester.pumpAndSettle();

    final extra =
        container
                .read(appRouterProvider)
                .routerDelegate
                .currentConfiguration
                .extra
            as ErrorPageArguments;
    expect(extra.retryLocation, '/welcome');
    expect(extra.message, networkErrorMessage);
  });

  testWidgets('다시 시도를 누르면 retryLocation으로 돌아간다', (tester) async {
    final container = await _pumpApp(tester);
    container
        .read(errorHandlerProvider)
        .handle(const NetworkException(NetworkFailureKind.timeout));
    await tester.pumpAndSettle();

    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('authentication 경로는 저장소를 비우고 signedOut으로 만든다', (tester) async {
    final storage = FakeTokenStorage();
    final container = await _pumpApp(tester, tokenStorage: storage);

    container
        .read(errorHandlerProvider)
        .handle(_api(ErrorCode.expiredToken, status: 401));
    await tester.pumpAndSettle();

    expect(container.read(authStatusControllerProvider), AuthStatus.signedOut);
    expect(storage.clearCount, 1);
  });

  testWidgets('cancel DioException은 무시한다', (tester) async {
    final container = await _pumpApp(tester);

    container
        .read(errorHandlerProvider)
        .handle(
          DioException(
            requestOptions: RequestOptions(path: '/x'),
            type: DioExceptionType.cancel,
          ),
        );
    await tester.pump();

    expect(container.read(toastControllerProvider), isNull);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('진입점 입력: DioException이 감싼 AppException과 임의 Object', (
    tester,
  ) async {
    final container = await _pumpApp(tester);
    final handler = container.read(errorHandlerProvider);

    handler.handle(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        error: _api(ErrorCode.accessDenied, status: 403),
        type: DioExceptionType.badResponse,
      ),
    );
    expect(container.read(toastControllerProvider), '접근 권한이 없어요.');

    handler.handle(StateError('boom'));
    expect(container.read(toastControllerProvider), unknownErrorMessage);

    await tester.pump(const Duration(seconds: 4));
  });

  group('로그 레벨', () {
    ProviderContainer containerLoggingTo(List<AppLogEntry> entries) {
      final container = ProviderContainer(
        overrides: [
          microphonePermissionPromptProvider.overrideWithValue(
            FakeMicrophonePermissionPrompt(),
          ),
          appLoggerProvider.overrideWithValue(AppLogger(onEntry: entries.add)),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('4xx API 오류는 warning으로 남는다', () {
      final entries = <AppLogEntry>[];
      final container = containerLoggingTo(entries);

      container
          .read(errorHandlerProvider)
          .handle(_api(ErrorCode.duplicateNickname, status: 409));

      expect(entries.single.level, AppLogLevel.warning);
      expect(entries.single.name, 'ErrorHandler');
      expect(entries.single.message, contains(_developerMessage));
    });

    test('5xx API 오류는 error로 남는다', () {
      final entries = <AppLogEntry>[];
      final container = containerLoggingTo(entries);

      container
          .read(errorHandlerProvider)
          .handle(_api(ErrorCode.duplicateNickname, status: 503));

      expect(entries.single.level, AppLogLevel.error);
    });

    test('API 오류가 아닌 예외는 error로 남고 원인을 담는다', () {
      final entries = <AppLogEntry>[];
      final container = containerLoggingTo(entries);

      container.read(errorHandlerProvider).handle(StateError('boom'));

      expect(entries.single.level, AppLogLevel.error);
      expect(entries.single.errorDescription, contains('boom'));
    });
  });
}
