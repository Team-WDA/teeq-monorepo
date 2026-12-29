import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/core/design/app_animation_durations.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/home/presentation/home_summary_provider.dart';

part 'call_questionnaire_controller.g.dart';

/// 통화 전 질문의 진행 상태. 규칙은 모두 [CallQuestionnaire]에 위임한다.
@riverpod
class CallQuestionnaireController extends _$CallQuestionnaireController {
  /// 고른 선택지를 잠깐 보여 준 뒤 다음 질문으로 넘기는 타이머.
  Timer? _advanceTimer;

  @override
  CallQuestionnaire build() {
    ref.onDispose(_cancelAdvance);
    return CallQuestionnaire(hasPreviousCall: _readHasPreviousCall());
  }

  void selectReason(CallReason reason) => _select(state.selectReason(reason));

  void selectMode(CallMode mode) => _select(state.selectMode(mode));

  void selectContinuity(CallContinuity continuity) =>
      _select(state.selectContinuity(continuity));

  /// 질문 안에서 한 단계 물러났으면 true, 첫 질문이라 물러날 곳이 없으면 false.
  bool goBack() {
    _cancelAdvance();
    if (state.isAtFirstStep) {
      return false;
    }
    state = state.back();
    return true;
  }

  /// 처음 질문으로 되돌리고 이전 통화 여부를 다시 읽는다.
  void reset() {
    _cancelAdvance();
    state = CallQuestionnaire(hasPreviousCall: _readHasPreviousCall());
  }

  /// 고른 표시를 보여 주는 동안의 연타는 규칙이 그대로 돌려주므로 무시된다.
  void _select(CallQuestionnaire selected) {
    if (identical(selected, state)) {
      return;
    }
    state = selected;
    _advanceTimer = Timer(AppAnimationDurations.selectionFeedback, () {
      state = state.advance();
    });
  }

  void _cancelAdvance() {
    _advanceTimer?.cancel();
    _advanceTimer = null;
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
