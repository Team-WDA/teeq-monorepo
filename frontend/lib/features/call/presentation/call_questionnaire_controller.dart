import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/home/presentation/home_summary_provider.dart';

part 'call_questionnaire_controller.g.dart';

/// 통화 전 질문의 진행 상태. 규칙은 모두 [CallQuestionnaire]에 위임한다.
@riverpod
class CallQuestionnaireController extends _$CallQuestionnaireController {
  @override
  CallQuestionnaire build() =>
      CallQuestionnaire(hasPreviousCall: _readHasPreviousCall());

  void selectReason(CallReason reason) {
    state = state.selectReason(reason);
  }

  void selectMode(CallMode mode) {
    state = state.selectMode(mode);
  }

  void selectContinuity(CallContinuity continuity) {
    state = state.selectContinuity(continuity);
  }

  /// 질문 안에서 한 단계 물러났으면 true, 첫 질문이라 물러날 곳이 없으면 false.
  bool goBack() {
    if (state.isAtFirstStep) {
      return false;
    }
    state = state.back();
    return true;
  }

  /// 처음 질문으로 되돌리고 이전 통화 여부를 다시 읽는다.
  void reset() {
    state = CallQuestionnaire(hasPreviousCall: _readHasPreviousCall());
  }

  /// 홈 요약은 `watch`하지 않고 `read`한다. `watch`하면 홈 요약이 다시 조회될 때 질문 진행이 초기화된다.
  bool _readHasPreviousCall() {
    final member = ref.read(currentMemberControllerProvider);
    if (member == null) {
      return false;
    }
    return ref
            .read(homeSummaryProvider(member.memberId))
            .value
            ?.hasPreviousCall ??
        false;
  }
}
