import 'package:teeq/features/call/domain/call_phase.dart';

/// 통화가 끝난 단계. [wireName]은 분석 이벤트 값이다.
enum CallEndPhase {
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

/// 통화 화면 단계를 종료 단계로 바꾼다. 통화 시작 이후 단계가 아니면 null.
CallEndPhase? callEndPhaseOf(CallPhase phase) => switch (phase) {
  CallStarting() => CallEndPhase.starting,
  CallConnecting() => CallEndPhase.connecting,
  CallInProgress() => CallEndPhase.inProgress,
  _ => null,
};
