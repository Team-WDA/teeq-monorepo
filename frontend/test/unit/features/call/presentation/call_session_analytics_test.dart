import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/domain/call_analytics.dart';
import 'package:teeq/features/call/domain/call_audio_route.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/presentation/call_session_analytics.dart';

import '../../../../support/fake_analytics_gateway.dart';
import '../../../../support/fake_call_audio_environment.dart';

void main() {
  late FakeAnalyticsGateway gateway;
  late FakeCallAudioEnvironment audioEnvironment;
  late DateTime now;
  late CallSessionAnalytics analytics;

  setUp(() {
    gateway = FakeAnalyticsGateway();
    audioEnvironment = FakeCallAudioEnvironment();
    now = DateTime.utc(2026, 12, 18, 12);
    analytics = CallSessionAnalytics(
      gateway: gateway,
      audioEnvironment: audioEnvironment,
      clock: () => now,
    );
    analytics.startAttempt();
  });

  void advance(Duration duration) => now = now.add(duration);

  bool endInProgress({bool isMuted = false}) => analytics.reportEnd(
    phase: CallEndPhase.inProgress,
    cause: CallEndCause.userHangup,
    isMuted: isMuted,
    parameters: const {},
  );

  Map<String, Object> lastParameters() => gateway.loggedEvents.last.parameters;

  test('reportEnd는 시도당 한 번만 보낸다', () {
    expect(endInProgress(), isTrue);
    expect(endInProgress(), isFalse);
    expect(gateway.loggedEvents, hasLength(1));
    expect(gateway.loggedEvents.single.name, 'call_end');
  });

  test('startAttempt 뒤에는 다시 보낸다', () {
    analytics.setCallSessionId('session-1');
    endInProgress();
    analytics.startAttempt();
    endInProgress();

    expect(gateway.loggedEvents, hasLength(2));
    expect(lastParameters()['call_session_id'], '');
  });

  test('세션 ID·경로가 없으면 빈 값이고 오디오 값을 뺀다', () {
    analytics.reportEnd(
      phase: CallEndPhase.ringing,
      cause: CallEndCause.userLeftRinging,
      isMuted: false,
      parameters: const {},
    );

    expect(lastParameters(), {
      'call_session_id': '',
      'end_phase': 'ringing',
      'end_cause': 'user_left_ringing',
      'agent_joined': 0,
      'agent_wait_ms': 0,
      'muted': 0,
    });
  });

  test('세션 ID, 음소거, 경로를 담는다', () async {
    audioEnvironment.route = CallAudioRoute.wired;
    analytics.setCallSessionId('session-1');
    await analytics.refreshAudioRoute();
    endInProgress(isMuted: true);

    expect(lastParameters(), {
      'call_session_id': 'session-1',
      'end_phase': 'in_progress',
      'end_cause': 'user_hangup',
      'agent_joined': 0,
      'agent_wait_ms': 0,
      'muted': 1,
      'audio_output': 'wired',
      'audio_input': 'wired',
    });
  });

  test('접속 뒤 3초에 워커가 오면 agent_wait_ms 3000', () {
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 3));
    analytics.agentJoined();
    advance(const Duration(seconds: 30));
    endInProgress();

    expect(lastParameters()['agent_joined'], 1);
    expect(lastParameters()['agent_wait_ms'], 3000);
  });

  test('접속 때 이미 워커가 있거나 먼저 감지되면 0', () {
    analytics.roomConnected(isAgentPresent: true);
    advance(const Duration(seconds: 5));
    endInProgress();
    expect(lastParameters()['agent_joined'], 1);
    expect(lastParameters()['agent_wait_ms'], 0);

    analytics.startAttempt();
    analytics.agentJoined();
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 5));
    endInProgress();
    expect(lastParameters()['agent_joined'], 1);
    expect(lastParameters()['agent_wait_ms'], 0);
  });

  test('재접속 대기 시간을 더하고 카드 시간은 뺀다', () {
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 40));
    analytics.stopWaiting();
    advance(const Duration(seconds: 10));
    analytics.leftRoom();
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 2));
    analytics.agentJoined();
    endInProgress();

    expect(lastParameters()['agent_wait_ms'], 42000);
  });

  test('끝내 안 오면 reportEnd 시점까지 잰다', () {
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 7));
    analytics.reportEnd(
      phase: CallEndPhase.connecting,
      cause: CallEndCause.userLeftWaiting,
      isMuted: false,
      parameters: const {},
    );

    expect(lastParameters()['agent_joined'], 0);
    expect(lastParameters()['agent_wait_ms'], 7000);
  });

  test('워커가 들어온 뒤 재접속해도 그 대기를 더하고 agent_joined는 1로 남는다', () {
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 1));
    analytics.agentJoined();
    analytics.leftRoom();
    analytics.roomConnected(isAgentPresent: false);
    advance(const Duration(seconds: 9));
    endInProgress();

    expect(lastParameters()['agent_joined'], 1);
    expect(lastParameters()['agent_wait_ms'], 10000);
  });

  test('새 조회가 null이면 마지막 경로를 보낸다', () async {
    audioEnvironment.route = CallAudioRoute.bluetooth;
    await analytics.refreshAudioRoute();
    audioEnvironment.route = null;
    await analytics.refreshAudioRoute();
    endInProgress();

    expect(lastParameters()['audio_output'], 'bluetooth');
    expect(lastParameters()['audio_input'], 'bluetooth');
  });

  test('startAttempt는 경로를 초기화한다', () async {
    audioEnvironment.route = CallAudioRoute.speaker;
    await analytics.refreshAudioRoute();
    analytics.startAttempt();
    endInProgress();

    expect(lastParameters().containsKey('audio_output'), isFalse);
  });

  test('markStartFailed는 hasStartFailed를 켜고 startAttempt가 끈다', () {
    expect(analytics.hasStartFailed, isFalse);
    analytics.markStartFailed(
      phase: CallEndPhase.intro,
      parameters: const {'intro_action': 'skip'},
    );
    expect(analytics.hasStartFailed, isTrue);
    analytics.startAttempt();
    expect(analytics.hasStartFailed, isFalse);
  });

  test('시작 실패를 남긴 채 새 시도를 시작하면 실패한 단계의 start_failed를 먼저 보낸다', () {
    analytics.markStartFailed(
      phase: CallEndPhase.intro,
      parameters: const {'intro_action': 'skip'},
    );
    analytics.startAttempt();

    expect(gateway.loggedEvents.single.name, 'call_end');
    expect(lastParameters()['end_phase'], 'intro');
    expect(lastParameters()['intro_action'], 'skip');
    expect(lastParameters()['end_cause'], 'start_failed');
    expect(lastParameters()['muted'], 0);
  });

  test('나갈 때 이미 보낸 시작 실패는 새 시도에서 다시 보내지 않는다', () {
    analytics.markStartFailed(
      phase: CallEndPhase.intro,
      parameters: const {'intro_action': 'skip'},
    );
    analytics.reportEnd(
      phase: CallEndPhase.ringing,
      cause: CallEndCause.startFailed,
      isMuted: false,
      parameters: const {},
    );
    analytics.startAttempt();

    expect(gateway.loggedEvents, hasLength(1));
  });

  test('reportNoticeAction은 kind와 action을 보낸다', () {
    analytics.setCallSessionId('session-1');
    analytics.reportNoticeAction(
      CallConnectionNoticeKind.connectionTimeout,
      CallNoticeAction.retry,
    );
    analytics.reportNoticeAction(
      CallConnectionNoticeKind.connectionLost,
      CallNoticeAction.close,
    );

    expect(gateway.loggedEvents.map((event) => event.name), [
      'call_notice_action',
      'call_notice_action',
    ]);
    expect(gateway.loggedEvents.first.parameters, {
      'call_session_id': 'session-1',
      'kind': 'connection_timeout',
      'action': 'retry',
    });
    expect(gateway.loggedEvents.last.parameters['kind'], 'connection_lost');
    expect(gateway.loggedEvents.last.parameters['action'], 'close');
  });

  test('callEndPhaseOf는 통화 단계만 대응시킨다', () {
    expect(callEndPhaseOf(const CallStarting()), CallEndPhase.starting);
    expect(callEndPhaseOf(const CallConnecting()), CallEndPhase.connecting);
    expect(
      callEndPhaseOf(
        const CallInProgress(
          elapsed: Duration.zero,
          isMuted: false,
          isSpeakerOn: false,
          isEndConfirmationVisible: false,
          isEndingSoonVisible: false,
          isReconnectNoticeVisible: false,
        ),
      ),
      CallEndPhase.inProgress,
    );
    expect(callEndPhaseOf(const CallRinging()), isNull);
  });
}
