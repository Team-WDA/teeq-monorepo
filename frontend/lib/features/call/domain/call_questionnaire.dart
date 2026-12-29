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

  /// 현재 단계가 이유일 때만 반영한다(연타 방어).
  CallQuestionnaire selectReason(CallReason selectedReason) {
    if (step != CallQuestionStep.reason) {
      return this;
    }
    return _next(step: CallQuestionStep.mode, reason: selectedReason);
  }

  /// 현재 단계가 방식일 때만 반영한다. 이전에 고른 이어가기 값은 항상 비운다.
  CallQuestionnaire selectMode(CallMode selectedMode) {
    assert(selectedMode != CallMode.none, '질문에서는 NONE을 고를 수 없다.');
    if (step != CallQuestionStep.mode) {
      return this;
    }
    final asksContinuity = selectedMode == CallMode.chat && hasPreviousCall;
    return CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: asksContinuity
          ? CallQuestionStep.continuity
          : CallQuestionStep.completed,
      reason: reason,
      mode: selectedMode,
    );
  }

  /// 현재 단계가 이어가기일 때만 반영한다.
  CallQuestionnaire selectContinuity(CallContinuity selectedContinuity) {
    if (step != CallQuestionStep.continuity) {
      return this;
    }
    return _next(
      step: CallQuestionStep.completed,
      continuity: selectedContinuity,
    );
  }

  /// 한 단계 물러난다. 첫 질문이면 그대로다. 물러난 단계의 답은 비운다.
  CallQuestionnaire back() => switch (step) {
    CallQuestionStep.continuity => CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      step: CallQuestionStep.mode,
      reason: reason,
    ),
    CallQuestionStep.mode => CallQuestionnaire(
      hasPreviousCall: hasPreviousCall,
      reason: reason,
    ),
    _ => this,
  };

  /// 모든 질문이 끝난 뒤 AI에 전달할 선택값.
  CallSelection toSelection() {
    assert(step == CallQuestionStep.completed, '질문이 끝난 뒤에만 선택값을 만들 수 있다.');
    return CallSelection(mode: mode!, reason: reason, continuity: continuity);
  }

  CallQuestionnaire _next({
    required CallQuestionStep step,
    CallReason? reason,
    CallContinuity? continuity,
  }) => CallQuestionnaire(
    hasPreviousCall: hasPreviousCall,
    step: step,
    reason: reason ?? this.reason,
    mode: mode,
    continuity: continuity ?? this.continuity,
  );
}
