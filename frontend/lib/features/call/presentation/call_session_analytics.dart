import 'dart:async';

import 'package:teeq/core/analytics/analytics_gateway.dart';
import 'package:teeq/features/call/domain/call_analytics.dart';
import 'package:teeq/features/call/domain/call_audio_environment.dart';
import 'package:teeq/features/call/domain/call_audio_route.dart';
import 'package:teeq/features/call/domain/call_phase.dart';

/// 통화 한 번(시도)의 분석 이벤트를 모아 보낸다.
///
/// 컨트롤러는 시점만 알리고, 파라미터 조립과 시도당 1회 전송은 여기서 한다.
/// 전송 실패는 통화 흐름을 막지 않도록 기다리지 않는다.
final class CallSessionAnalytics {
  CallSessionAnalytics({
    required this.gateway,
    required this.audioEnvironment,
    required this.clock,
  });

  final AnalyticsGateway gateway;
  final CallAudioEnvironment audioEnvironment;
  final DateTime Function() clock;

  String _callSessionId = '';
  ({CallEndPhase phase, Map<String, Object> parameters})? _startFailure;
  bool _hasReportedEnd = false;
  bool _hasAgentJoined = false;

  /// 지금 접속한 방에서 워커를 감지했는지 여부. 재접속하면 다시 기다린다.
  bool _isAgentInRoom = false;
  int _agentWaitMilliseconds = 0;
  DateTime? _waitStartedAt;
  CallAudioRoute? _audioRoute;

  /// 안내 카드 없이 시작에 실패했는지 여부.
  bool get hasStartFailed => _startFailure != null;

  /// 새 통화 시도를 시작하며 모든 값을 초기화한다.
  /// 안내 카드 없이 실패한 시작을 아직 보내지 않았으면 먼저 보낸다.
  void startAttempt() {
    reportStartFailure();
    _callSessionId = '';
    _startFailure = null;
    _hasReportedEnd = false;
    _hasAgentJoined = false;
    _isAgentInRoom = false;
    _agentWaitMilliseconds = 0;
    _waitStartedAt = null;
    _audioRoute = null;
  }

  void setCallSessionId(String callSessionId) {
    _callSessionId = callSessionId;
  }

  /// 안내 카드 없이 시작에 실패했다. 보내기 전에 값이 바뀔 수 있어 실패한 순간의 값을 잡아 둔다.
  void markStartFailed({
    required CallEndPhase phase,
    required Map<String, Object> parameters,
  }) {
    _startFailure = (phase: phase, parameters: parameters);
  }

  /// 안내 카드 없이 실패한 시작이 있으면 그 `call_end`를 보낸다.
  void reportStartFailure() {
    final failure = _startFailure;
    if (failure == null) {
      return;
    }
    reportEnd(
      phase: failure.phase,
      cause: CallEndCause.startFailed,
      isMuted: false,
      parameters: failure.parameters,
    );
  }

  /// 방에 접속했다. 이 방에서 워커를 아직 감지하지 못했으면 대기 측정을 시작한다.
  void roomConnected({required bool isAgentPresent}) {
    if (isAgentPresent) {
      agentJoined();
      return;
    }
    if (_isAgentInRoom) {
      return;
    }
    _waitStartedAt ??= clock();
  }

  /// 재접속 전에 방을 떠난다. 대기 측정을 멈추고 이후 워커 재감지를 받는다.
  void leftRoom() {
    _stopMeasuringWait();
    _isAgentInRoom = false;
  }

  void agentJoined() {
    _stopMeasuringWait();
    _hasAgentJoined = true;
    _isAgentInRoom = true;
  }

  /// 안내 카드 등으로 워커 대기를 멈춘다. 카드가 떠 있는 시간은 대기에 넣지 않는다.
  void stopWaiting() => _stopMeasuringWait();

  /// 지금 오디오 경로를 읽어 둔다. 조회가 null이면 이전 값을 유지한다.
  Future<void> refreshAudioRoute() async {
    final route = await audioEnvironment.currentRoute();
    if (route != null) {
      _audioRoute = route;
    }
  }

  /// 통화 종료 이벤트를 보낸다. 시도당 첫 호출만 보내고 보냈으면 true.
  /// [parameters]는 시도와 관계없이 유지되는 값(고른 답, 방 연결 시간)이다.
  bool reportEnd({
    required CallEndPhase phase,
    required CallEndCause cause,
    required bool isMuted,
    required Map<String, Object> parameters,
  }) {
    if (_hasReportedEnd) {
      return false;
    }
    _hasReportedEnd = true;
    _stopMeasuringWait();
    final route = _audioRoute;
    _send('call_end', {
      'call_session_id': _callSessionId,
      'end_phase': phase.wireName,
      'end_cause': cause.wireName,
      'agent_joined': _hasAgentJoined ? 1 : 0,
      'agent_wait_ms': _agentWaitMilliseconds,
      'muted': isMuted ? 1 : 0,
      if (route != null) 'audio_output': route.outputValue,
      if (route != null) 'audio_input': route.inputValue,
      ...parameters,
    });
    return true;
  }

  void reportNoticeAction(
    CallConnectionNoticeKind kind,
    CallNoticeAction action,
  ) {
    _send('call_notice_action', {
      'call_session_id': _callSessionId,
      'kind': kind.wireName,
      'action': action.wireName,
    });
  }

  void _stopMeasuringWait() {
    final startedAt = _waitStartedAt;
    if (startedAt == null) {
      return;
    }
    _agentWaitMilliseconds += clock().difference(startedAt).inMilliseconds;
    _waitStartedAt = null;
  }

  void _send(String name, Map<String, Object> parameters) {
    unawaited(gateway.logEvent(name, parameters));
  }
}
