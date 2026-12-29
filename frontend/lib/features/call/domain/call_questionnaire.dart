import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/call/domain/call_selection.dart';

/// 통화 전 질문의 현재 단계.
enum CallQuestionStep { reason, mode, continuity, completed }

/// 통화 전 질문의 진행 규칙을 담은 불변 값 객체.
/// 질문 3(이어가기)은 방식이 대화이고 이전 통화가 있을 때만 묻는다.
final class CallQuestionnaire {
  const CallQuestionnaire({
    required this.hasPreviousCall,
    this.step = CallQuestionStep.reason,
    this.reason,
    this.mode,
    this.continuity,
  });

  final bool hasPreviousCall;
  final CallQuestionStep step;
  final CallReason? reason;
  final CallMode? mode;
  final CallContinuity? continuity;

  /// 화면에 보여 줄 질문 번호. 이유 1, 방식 2, 그 외 null.
  int? get progressNumber => switch (step) {
    CallQuestionStep.reason => 1,
    CallQuestionStep.mode => 2,
    _ => null,
  };

  bool get isAtFirstStep => step == CallQuestionStep.reason;

  /// 지금 질문에서 고른 값의 코드. 아직 고르지 않았으면 null.
  String? get currentAnswerWireName => switch (step) {
    CallQuestionStep.reason => reason?.wireName,
    CallQuestionStep.mode => mode?.wireName,
    CallQuestionStep.continuity => continuity?.wireName,
    CallQuestionStep.completed => null,
  };

  /// 지금까지 고른 값. 고르지 않은 값은 키를 넣지 않는다.
  Map<String, String> get answerAttributes =>
      callAnswerAttributes(mode: mode, reason: reason, continuity: continuity);

  /// 현재 단계가 이유이고 아직 고르지 않았을 때만 반영한다(연타 방어).
  /// 고른 값을 화면에 보여 줄 수 있게 단계는 [advance]에서 넘긴다.
  CallQuestionnaire selectReason(CallReason selectedReason) {
    if (!_canAnswer(CallQuestionStep.reason)) {
      return this;
    }
    return CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      reason: selectedReason,
    );
  }

  /// 현재 단계가 방식이고 아직 고르지 않았을 때만 반영한다. 이전에 고른 이어가기 값은 항상 비운다.
  CallQuestionnaire selectMode(CallMode selectedMode) {
    assert(selectedMode != CallMode.none, '질문에서는 NONE을 고를 수 없다.');
    if (!_canAnswer(CallQuestionStep.mode)) {
      return this;
    }
    return CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: step,
      reason: reason,
      mode: selectedMode,
    );
  }

  /// 현재 단계가 이어가기이고 아직 고르지 않았을 때만 반영한다.
  CallQuestionnaire selectContinuity(CallContinuity selectedContinuity) {
    if (!_canAnswer(CallQuestionStep.continuity)) {
      return this;
    }
    return CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: step,
      reason: reason,
      mode: mode,
      continuity: selectedContinuity,
    );
  }

  /// 지금 질문에 답했으면 다음 단계로 넘어간다. 답하지 않았으면 그대로다.
  CallQuestionnaire advance() {
    if (currentAnswerWireName == null) {
      return this;
    }
    final asksContinuity = mode == CallMode.chat && hasPreviousCall;
    return CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: switch (step) {
        CallQuestionStep.reason => CallQuestionStep.mode,
        CallQuestionStep.mode when asksContinuity =>
          CallQuestionStep.continuity,
        _ => CallQuestionStep.completed,
      },
      reason: reason,
      mode: mode,
      continuity: continuity,
    );
  }

  /// 한 단계 물러난다. 첫 질문이면 그대로다. 돌아간 질문은 다시 고르도록 답을 비운다.
  CallQuestionnaire back() => switch (step) {
    CallQuestionStep.continuity => CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: CallQuestionStep.mode,
      reason: reason,
    ),
    CallQuestionStep.mode => CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
    ),
    _ => this,
  };

  /// 모든 질문이 끝난 뒤 AI에 전달할 선택값.
  CallSelection toSelection() {
    assert(step == CallQuestionStep.completed, '질문이 끝난 뒤에만 선택값을 만들 수 있다.');
    return CallSelection(mode: mode!, reason: reason, continuity: continuity);
  }

  bool _canAnswer(CallQuestionStep questionStep) =>
      step == questionStep && currentAnswerWireName == null;
}
