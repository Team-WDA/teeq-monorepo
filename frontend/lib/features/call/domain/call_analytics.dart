import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';

/// 통화가 끝난 단계. [wireName]은 분석 이벤트 값이다.
enum CallEndPhase {
  intro('intro'),
  questionOne('question_1'),
  questionTwo('question_2'),
  questionThree('question_3'),
  ringing('ringing'),
  permission('permission'),
  starting('starting'),
  connecting('connecting'),
  inProgress('in_progress');

  const CallEndPhase(this.wireName);

  final String wireName;
}

/// 통화가 끝난 원인. [wireName]은 분석 이벤트 값이다.
enum CallEndCause {
  userLeftIntro('user_left_intro'),
  userLeftQuestion('user_left_question'),
  userLeftRinging('user_left_ringing'),
  permissionDenied('permission_denied'),
  startFailed('start_failed'),
  roomConnectFailed('room_connect_failed'),
  agentTimeout('agent_timeout'),
  userLeftWaiting('user_left_waiting'),
  connectionLost('connection_lost'),
  agentError('agent_error'),
  limitReached('limit_reached'),
  userHangup('user_hangup'),
  roomClosed('room_closed');

  const CallEndCause(this.wireName);

  final String wireName;
}

/// 연결 안내 카드에서 사용자가 누른 동작. [wireName]은 분석 이벤트 값이다.
enum CallNoticeAction {
  retry('retry'),
  close('close');

  const CallNoticeAction(this.wireName);

  final String wireName;
}

/// 연결 안내 종류의 분석 이벤트 값.
extension CallConnectionNoticeKindAnalytics on CallConnectionNoticeKind {
  String get wireName => switch (this) {
    CallConnectionNoticeKind.connectionFailed => 'connection_failed',
    CallConnectionNoticeKind.connectionTimeout => 'connection_timeout',
    CallConnectionNoticeKind.connectionLost => 'connection_lost',
  };
}

/// 질문 단계의 분석 이벤트 값.
extension CallQuestionStepAnalytics on CallQuestionStep {
  /// 질문 번호. GA4에서 질문별로 나눠 보도록 문자열로 보낸다.
  String get analyticsStepValue => switch (this) {
    CallQuestionStep.reason => '1',
    CallQuestionStep.mode => '2',
    CallQuestionStep.continuity => '3',
    CallQuestionStep.completed => throw StateError('끝난 질문에는 번호가 없다.'),
  };

  CallEndPhase get endPhase => switch (this) {
    CallQuestionStep.reason => CallEndPhase.questionOne,
    CallQuestionStep.mode => CallEndPhase.questionTwo,
    CallQuestionStep.continuity => CallEndPhase.questionThree,
    CallQuestionStep.completed => throw StateError('끝난 질문에는 종료 단계가 없다.'),
  };
}

/// 통화 화면 단계를 종료 단계로 바꾼다. 통화 시작 이후 단계가 아니면 null.
CallEndPhase? callEndPhaseOf(CallPhase phase) => switch (phase) {
  CallStarting() => CallEndPhase.starting,
  CallConnecting() => CallEndPhase.connecting,
  CallInProgress() => CallEndPhase.inProgress,
  _ => null,
};
