import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/core/auth/login_type.dart';
import 'package:teeq/core/auth/member.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/call/presentation/call_questionnaire_controller.dart';
import 'package:teeq/features/home/data/home_repository_impl.dart';
import 'package:teeq/features/home/domain/character_mood.dart';
import 'package:teeq/features/home/domain/home_summary.dart';
import 'package:teeq/features/home/presentation/home_summary_provider.dart';
import 'package:teeq/features/onboarding/domain/character_type.dart';

import '../../../../support/fake_current_member_controller.dart';
import '../../../../support/fake_home_repository.dart';

const _member = Member(
  memberId: 'member-1',
  nickname: '닉네임',
  hasAiCharacter: true,
  loginType: LoginType.google,
);

const _summary = HomeSummary(
  characterName: '티큐',
  characterType: CharacterType.character1,
  characterMood: CharacterMood.welcome,
  personalityTags: ['다정한'],
  greeting: '안녕',
  hasPreviousCall: true,
);

/// 홈 요약을 미리 불러 둔 컨테이너. 질문 상태와 홈 요약이 자동 해제되지 않게 구독한다.
Future<ProviderContainer> _newContainer(FakeHomeRepository repository) async {
  final container = ProviderContainer(
    overrides: [
      currentMemberControllerProvider.overrideWith(
        () => FakeCurrentMemberController(_member),
      ),
      homeRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  container.listen(homeSummaryProvider(_member.memberId), (_, _) {});
  await container.read(homeSummaryProvider(_member.memberId).future);
  container.listen(callQuestionnaireControllerProvider, (_, _) {});
  return container;
}

void main() {
  test(
    'starts at the reason question with hasPreviousCall from the home summary',
    () async {
      final container = await _newContainer(
        FakeHomeRepository(summary: _summary),
      );

      final state = container.read(callQuestionnaireControllerProvider);

      expect(state.step, CallQuestionStep.reason);
      expect(state.hasPreviousCall, isTrue);
    },
  );

  test('a home summary refresh does not reset question progress', () async {
    final repository = FakeHomeRepository(summary: _summary);
    final container = await _newContainer(repository);
    container
        .read(callQuestionnaireControllerProvider.notifier)
        .selectReason(CallReason.lonely);

    container.invalidate(homeSummaryProvider(_member.memberId));
    await container.read(homeSummaryProvider(_member.memberId).future);

    final state = container.read(callQuestionnaireControllerProvider);
    expect(repository.fetchCount, 2);
    expect(state.step, CallQuestionStep.mode);
    expect(state.reason, CallReason.lonely);
  });

  test(
    'goBack returns false on the first question and true after a selection',
    () async {
      final container = await _newContainer(
        FakeHomeRepository(summary: _summary),
      );
      final controller = container.read(
        callQuestionnaireControllerProvider.notifier,
      );

      expect(controller.goBack(), isFalse);

      controller.selectReason(CallReason.bored);

      expect(controller.goBack(), isTrue);
      expect(
        container.read(callQuestionnaireControllerProvider).step,
        CallQuestionStep.reason,
      );
    },
  );

  test('reset returns to the first question and clears answers', () async {
    final container = await _newContainer(
      FakeHomeRepository(summary: _summary),
    );
    final controller = container.read(
      callQuestionnaireControllerProvider.notifier,
    );
    controller
      ..selectReason(CallReason.worry)
      ..selectMode(CallMode.game);

    controller.reset();

    final state = container.read(callQuestionnaireControllerProvider);
    expect(state.step, CallQuestionStep.reason);
    expect(state.reason, isNull);
    expect(state.mode, isNull);
  });
}
