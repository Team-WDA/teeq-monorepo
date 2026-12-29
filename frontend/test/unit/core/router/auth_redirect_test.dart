import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/core/auth/auth_status.dart';
import 'package:teeq/core/auth/login_type.dart';
import 'package:teeq/core/auth/member.dart';
import 'package:teeq/core/router/app_routes.dart';
import 'package:teeq/core/router/auth_redirect.dart';

const _memberWithoutCharacter = Member(
  memberId: 'member-1',
  nickname: '티큐',
  hasAiCharacter: false,
  loginType: LoginType.apple,
);

const _memberWithCharacter = Member(
  memberId: 'member-3',
  nickname: '티큐',
  hasAiCharacter: true,
  loginType: LoginType.apple,
);

void main() {
  group('authRedirect', () {
    test('error 위치는 어떤 상태에서도 null', () {
      for (final status in AuthStatus.values) {
        for (final member in [
          null,
          _memberWithoutCharacter,
          _memberWithCharacter,
        ]) {
          expect(
            authRedirect(
              status,
              member,
              AppRoutes.error,
              isSplashMinimumDisplayElapsed: true,
              isUpdateRequired: false,
              isConsentRequired: false,
            ),
            isNull,
          );
        }
      }
    });

    test('unknown은 splash로, 이미 splash면 null', () {
      expect(
        authRedirect(
          AuthStatus.unknown,
          null,
          AppRoutes.home,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        AppRoutes.splash,
      );
      expect(
        authRedirect(
          AuthStatus.unknown,
          null,
          AppRoutes.welcome,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        AppRoutes.splash,
      );
      expect(
        authRedirect(
          AuthStatus.unknown,
          null,
          AppRoutes.splash,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        isNull,
      );
    });

    test('signedOut은 welcome으로 보내고 허용 위치에서는 null', () {
      for (final location in [
        AppRoutes.home,
        AppRoutes.splash,
        AppRoutes.onboarding,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedOut,
            null,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.welcome,
        );
      }
      for (final location in [
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.signupCompletion,
        AppRoutes.signupNickname,
        AppRoutes.serviceTerms,
        AppRoutes.privacyPolicy,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedOut,
            null,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          isNull,
        );
      }
    });

    test('member without character is sent to onboarding from every non-onboarding location', () {
      for (final location in [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.signupNickname,
        AppRoutes.signupCompletion,
        AppRoutes.home,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithoutCharacter,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.onboarding,
        );
      }
    });

    test('without character stays on onboarding and its subroutes', () {
      for (final location in [
        AppRoutes.onboarding,
        AppRoutes.onboardingQuestions,
        AppRoutes.onboardingGenerating,
        AppRoutes.characterName,
        AppRoutes.characterResult,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithoutCharacter,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          isNull,
        );
      }
    });

    test('with character on onboarding intro goes home', () {
      expect(
        authRedirect(
          AuthStatus.signedIn,
          _memberWithCharacter,
          AppRoutes.onboarding,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        AppRoutes.home,
      );
    });

    test('with character allows onboarding subroutes', () {
      for (final location in [
        AppRoutes.onboardingQuestions,
        AppRoutes.onboardingGenerating,
        AppRoutes.characterName,
        AppRoutes.characterResult,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithCharacter,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          isNull,
        );
      }
    });

    test('with character on entry locations goes home', () {
      for (final location in [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.signup,
        AppRoutes.signupCompletion,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithCharacter,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.home,
        );
      }
      for (final location in [AppRoutes.signupNickname, AppRoutes.home]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithCharacter,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          isNull,
        );
      }
    });

    test('null member behaves like member with character', () {
      expect(
        authRedirect(
          AuthStatus.signedIn,
          null,
          AppRoutes.onboarding,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        AppRoutes.home,
      );
      expect(
        authRedirect(
          AuthStatus.signedIn,
          null,
          AppRoutes.characterResult,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        isNull,
      );
    });

    group('최소 노출 시간 전', () {
      const members = [null, _memberWithoutCharacter, _memberWithCharacter];

      test('splash는 모든 상태에서 null', () {
        for (final status in AuthStatus.values) {
          for (final member in members) {
            expect(
              authRedirect(
                status,
                member,
                AppRoutes.splash,
                isSplashMinimumDisplayElapsed: false,
                isUpdateRequired: false,
                isConsentRequired: false,
              ),
              isNull,
            );
          }
        }
      });

      test('error 위치는 붙잡지 않고 null', () {
        for (final status in AuthStatus.values) {
          for (final member in members) {
            expect(
              authRedirect(
                status,
                member,
                AppRoutes.error,
                isSplashMinimumDisplayElapsed: false,
                isUpdateRequired: false,
                isConsentRequired: false,
              ),
              isNull,
            );
          }
        }
      });

      test('unknown이 splash가 아닌 위치에 있으면 splash로 보낸다', () {
        for (final location in [AppRoutes.home, AppRoutes.welcome]) {
          expect(
            authRedirect(
              AuthStatus.unknown,
              null,
              location,
              isSplashMinimumDisplayElapsed: false,
              isUpdateRequired: false,
              isConsentRequired: false,
            ),
            AppRoutes.splash,
          );
        }
      });

      test('splash가 아닌 위치에서는 기존 분기를 따른다', () {
        expect(
          authRedirect(
            AuthStatus.signedOut,
            null,
            AppRoutes.home,
            isSplashMinimumDisplayElapsed: false,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.welcome,
        );
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithCharacter,
            AppRoutes.onboarding,
            isSplashMinimumDisplayElapsed: false,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.home,
        );
      });
    });

    test('signedIn + 회원 null은 완료와 같게 다룬다', () {
      for (final location in [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.signupCompletion,
      ]) {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            null,
            location,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: false,
            isConsentRequired: false,
          ),
          AppRoutes.home,
        );
      }
      expect(
        authRedirect(
          AuthStatus.signedIn,
          null,
          AppRoutes.home,
          isSplashMinimumDisplayElapsed: true,
          isUpdateRequired: false,
          isConsentRequired: false,
        ),
        isNull,
      );
    });

    group('업데이트 필요 게이트', () {
      const members = <Member?>[
        null,
        _memberWithoutCharacter,
        _memberWithCharacter,
      ];
      const locations = [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.home,
        AppRoutes.myPage,
      ];

      test('어떤 상태와 위치에서도 update-required로 보낸다', () {
        for (final status in AuthStatus.values) {
          for (final member in members) {
            for (final location in locations) {
              expect(
                authRedirect(
                  status,
                  member,
                  location,
                  isSplashMinimumDisplayElapsed: true,
                  isUpdateRequired: true,
                  isConsentRequired: false,
                ),
                AppRoutes.updateRequired,
                reason: '$status $member $location',
              );
            }
          }
        }
      });

      test('이미 update-required에 있으면 null', () {
        for (final status in AuthStatus.values) {
          for (final member in members) {
            expect(
              authRedirect(
                status,
                member,
                AppRoutes.updateRequired,
                isSplashMinimumDisplayElapsed: true,
                isUpdateRequired: true,
                isConsentRequired: false,
              ),
              isNull,
            );
          }
        }
      });

      test('error 위치는 게이트보다 먼저 null', () {
        expect(
          authRedirect(
            AuthStatus.signedIn,
            _memberWithCharacter,
            AppRoutes.error,
            isSplashMinimumDisplayElapsed: true,
            isUpdateRequired: true,
            isConsentRequired: false,
          ),
          isNull,
        );
      });

      test('스플래시 최소 노출 시간 전에도 splash에서 update-required로 간다', () {
        expect(
          authRedirect(
            AuthStatus.unknown,
            null,
            AppRoutes.splash,
            isSplashMinimumDisplayElapsed: false,
            isUpdateRequired: true,
            isConsentRequired: false,
          ),
          AppRoutes.updateRequired,
        );
      });
    });
  });

  group('기존 회원 동의', () {
    String? redirect(
      String location, {
      AuthStatus status = AuthStatus.signedIn,
      Member? member = _memberWithCharacter,
      bool isSplashMinimumDisplayElapsed = true,
      bool isUpdateRequired = false,
      bool isConsentRequired = true,
    }) => authRedirect(
      status,
      member,
      location,
      isSplashMinimumDisplayElapsed: isSplashMinimumDisplayElapsed,
      isUpdateRequired: isUpdateRequired,
      isConsentRequired: isConsentRequired,
    );

    test('동의가 필요하면 어느 위치에서든 동의 화면으로 보낸다', () {
      for (final location in [
        AppRoutes.splash,
        AppRoutes.welcome,
        AppRoutes.login,
        AppRoutes.home,
        AppRoutes.myPage,
        AppRoutes.call,
        AppRoutes.feedbackClosingLocation('call-1'),
        AppRoutes.onboarding,
      ]) {
        expect(redirect(location), AppRoutes.existingMemberConsent);
      }
    });

    test('동의 화면과 상세 문서에는 머문다', () {
      for (final location in [
        AppRoutes.existingMemberConsent,
        AppRoutes.serviceTerms,
        AppRoutes.privacyPolicy,
        AppRoutes.externalAiTransfer,
      ]) {
        expect(redirect(location), isNull);
      }
    });

    test('캐릭터가 없는 회원도 온보딩보다 동의가 먼저다', () {
      expect(
        redirect(AppRoutes.onboarding, member: _memberWithoutCharacter),
        AppRoutes.existingMemberConsent,
      );
      expect(
        redirect(
          AppRoutes.existingMemberConsent,
          member: _memberWithoutCharacter,
          isConsentRequired: false,
        ),
        AppRoutes.onboarding,
      );
    });

    test('동의를 마치면 홈으로 보낸다', () {
      expect(
        redirect(AppRoutes.existingMemberConsent, isConsentRequired: false),
        AppRoutes.home,
      );
    });

    test('강제 업데이트가 동의보다 먼저다', () {
      expect(
        redirect(AppRoutes.existingMemberConsent, isUpdateRequired: true),
        AppRoutes.updateRequired,
      );
    });

    test('스플래시 최소 노출 시간은 그대로 지킨다', () {
      expect(
        redirect(AppRoutes.splash, isSplashMinimumDisplayElapsed: false),
        isNull,
      );
    });

    test('로그아웃되면 동의 화면에서 시작 화면으로 보낸다', () {
      expect(
        redirect(AppRoutes.existingMemberConsent, status: AuthStatus.signedOut),
        AppRoutes.welcome,
      );
    });

    test('로그아웃 상태의 가입 화면에서 외부 AI 전송 안내를 볼 수 있다', () {
      expect(
        redirect(AppRoutes.externalAiTransfer, status: AuthStatus.signedOut),
        isNull,
      );
    });
  });
}
