import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/core/analytics/firebase_analytics_gateway.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/core/auth/login_type.dart';
import 'package:teeq/core/auth/member.dart';
import 'package:teeq/core/error/app_exception.dart';
import 'package:teeq/core/error/error_code.dart';
import 'package:teeq/core/error/error_handler.dart';
import 'package:teeq/core/logging/app_logger.dart';
import 'package:teeq/core/permission/app_permission_status.dart';
import 'package:teeq/core/permission/permission_handler_gateway.dart';
import 'package:teeq/features/call/data/audioplayers_call_sound_player.dart';
import 'package:teeq/features/call/data/call_repository_impl.dart';
import 'package:teeq/features/call/data/foreground_call_keep_alive.dart';
import 'package:teeq/features/call/data/livekit_call_room_gateway.dart';
import 'package:teeq/features/call/data/platform_call_audio_environment.dart';
import 'package:teeq/features/call/data/platform_call_proximity_screen.dart';
import 'package:teeq/features/call/data/platform_call_vibrator.dart';
import 'package:teeq/features/call/domain/call_audio_route.dart';
import 'package:teeq/features/call/domain/call_event_message.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/domain/call_room_event.dart';
import 'package:teeq/features/call/domain/call_start_info.dart';
import 'package:teeq/features/call/domain/call_termination.dart';
import 'package:teeq/features/call/presentation/call_session_controller.dart';
import 'package:teeq/features/call/presentation/call_timing_provider.dart';
import 'package:teeq/features/home/data/home_repository_impl.dart';
import 'package:teeq/features/home/domain/character_mood.dart';
import 'package:teeq/features/home/domain/home_summary.dart';
import 'package:teeq/features/onboarding/domain/character_type.dart';

import '../../../../support/fake_analytics_gateway.dart';
import '../../../../support/fake_app_permission_gateway.dart';
import '../../../../support/fake_call_audio_environment.dart';
import '../../../../support/fake_call_keep_alive.dart';
import '../../../../support/fake_call_proximity_screen.dart';
import '../../../../support/fake_call_repository.dart';
import '../../../../support/fake_call_room_gateway.dart';
import '../../../../support/fake_call_sound_player.dart';
import '../../../../support/fake_call_vibrator.dart';
import '../../../../support/fake_current_member_controller.dart';
import '../../../../support/fake_home_repository.dart';

const _member = Member(
  memberId: 'member-1',
  nickname: '소연',
  hasAiCharacter: true,
  loginType: LoginType.google,
);

const _startInfo = CallStartInfo(
  callSessionId: 'call-1',
  maxDurationSeconds: 600,
  serverUrl: 'wss://livekit.example.com',
  accessToken: 'token',
);

final _startTime = DateTime.utc(2026, 11, 1, 12);

class _SilentErrorHandler extends Fake implements ErrorHandler {
  @override
  void handle(Object error, {bool blocking = false}) {}
}

/// 스피커 적용 때 실제 소리 경로가 바뀌는 상황을 흉내 내는 게이트웨이.
class _RouteChangingCallRoomGateway extends FakeCallRoomGateway {
  _RouteChangingCallRoomGateway(this.audioEnvironment);

  final FakeCallAudioEnvironment audioEnvironment;

  @override
  Future<void> setSpeakerOutputPreferred(bool isPreferred) async {
    await super.setSpeakerOutputPreferred(isPreferred);
    audioEnvironment.route = isPreferred
        ? CallAudioRoute.speaker
        : CallAudioRoute.earpiece;
  }
}

class _Harness {
  _Harness({
    required this.async,
    required this.container,
    required this.repository,
    required this.gateway,
    required this.analytics,
  });

  final FakeAsync async;
  final ProviderContainer container;
  final FakeCallRepository repository;
  final FakeCallRoomGateway gateway;
  final FakeAnalyticsGateway analytics;

  CallSessionController get controller =>
      container.read(callSessionControllerProvider.notifier);

  CallPhase get phase => container.read(callSessionControllerProvider);

  void flush() => async.flushMicrotasks();

  void emit(CallRoomEvent event) {
    gateway.emit(event);
    flush();
  }

  void elapse(Duration duration) {
    async.elapse(duration);
    flush();
  }

  void answer() {
    controller.prepareCall(CallIntroChoice.callNow);
    flush();
    controller.answer();
    flush();
  }

  void answerAndJoinAgent() {
    answer();
    emit(const CallRoomAgentPresent());
  }

  List<Map<String, Object>> eventsNamed(String name) => [
    for (final event in analytics.loggedEvents)
      if (event.name == name) event.parameters,
  ];

  List<Map<String, Object>> get callEnds => eventsNamed('call_end');

  List<Map<String, Object>> get noticeActions =>
      eventsNamed('call_notice_action');
}

void _runWithHarness(
  void Function(_Harness harness) body, {
  FakeCallRepository? repository,
  FakeCallRoomGateway? gateway,
  FakeAppPermissionGateway? permissionGateway,
  FakeCallAudioEnvironment? audioEnvironment,
}) {
  fakeAsync((async) {
    final callRepository =
        repository ?? FakeCallRepository(startInfo: _startInfo);
    final roomGateway = gateway ?? FakeCallRoomGateway();
    final analytics = FakeAnalyticsGateway();
    final container = ProviderContainer(
      retry: (retryCount, error) => null,
      overrides: [
        analyticsGatewayProvider.overrideWithValue(analytics),
        callRepositoryProvider.overrideWithValue(callRepository),
        callRoomGatewayProvider.overrideWithValue(roomGateway),
        appPermissionGatewayProvider.overrideWithValue(
          permissionGateway ??
              FakeAppPermissionGateway(
                initialStatus: AppPermissionStatus.granted,
              ),
        ),
        callKeepAliveProvider.overrideWithValue(FakeCallKeepAlive()),
        callSoundPlayerProvider.overrideWithValue(FakeCallSoundPlayer()),
        callVibratorProvider.overrideWithValue(FakeCallVibrator()),
        callAudioEnvironmentProvider.overrideWithValue(
          audioEnvironment ?? FakeCallAudioEnvironment(),
        ),
        callProximityScreenProvider.overrideWithValue(
          FakeCallProximityScreen(),
        ),
        callClockProvider.overrideWithValue(
          () => _startTime.add(async.elapsed),
        ),
        errorHandlerProvider.overrideWithValue(_SilentErrorHandler()),
        appLoggerProvider.overrideWithValue(AppLogger()),
        currentMemberControllerProvider.overrideWith(
          () => FakeCurrentMemberController(_member),
        ),
        homeRepositoryProvider.overrideWithValue(
          FakeHomeRepository(
            summary: const HomeSummary(
              characterName: '티티',
              characterType: CharacterType.character1,
              characterMood: CharacterMood.welcome,
              personalityTags: ['다정함', '차분함', '유쾌함'],
              greeting: '안녕',
            ),
          ),
        ),
      ],
    );
    container.listen(callSessionControllerProvider, (_, _) {});
    async.flushMicrotasks();
    body(
      _Harness(
        async: async,
        container: container,
        repository: callRepository,
        gateway: roomGateway,
        analytics: analytics,
      ),
    );
    container.dispose();
    async.flushMicrotasks();
  });
}

ApiException _apiError(ErrorCode errorCode) =>
    ApiException(errorCode: errorCode, httpStatus: 403);

Matcher _callEnd(
  String phase,
  String cause, {
  String callSessionId = 'call-1',
}) => allOf(
  containsPair('call_session_id', callSessionId),
  containsPair('end_phase', phase),
  containsPair('end_cause', cause),
);

Map<String, Object> _notice(String kind, String action, String callSessionId) =>
    {'call_session_id': callSessionId, 'kind': kind, 'action': action};

const _agentErrorMetadata = CallRoomMetadataChanged(
  '{"v":1,"end_reason":"agent_error"}',
);

const _limitMetadata = CallRoomMetadataChanged(
  '{"v":1,"end_reason":"limit_reached"}',
);

void main() {
  group('call_end 시작 전', () {
    test('울리는 화면에서 거절하면 user_left_ringing이고 muted는 0이다', () {
      _runWithHarness((harness) {
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          allOf(
            _callEnd('ringing', 'user_left_ringing', callSessionId: ''),
            containsPair('muted', 0),
          ),
        ]);
      });
    });

    test('시작이 안내 없이 실패한 뒤 거절하면 start_failed다', () {
      _runWithHarness(
        (harness) {
          harness.answer();
          expect(harness.phase, isA<CallIntroGuide>());
          harness.controller.rejectIncomingCall();
          harness.flush();

          expect(harness.callEnds, [
            _callEnd('ringing', 'start_failed', callSessionId: ''),
          ]);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.unknown),
        ),
      );
    });

    test('권한 카드에서 거절하면 permission_denied이고 muted는 0이다', () {
      _runWithHarness(
        (harness) {
          harness.answer();
          expect(harness.phase, isA<CallPermissionRequired>());
          harness.controller.rejectIncomingCall();
          harness.flush();

          expect(harness.callEnds, [
            allOf(
              _callEnd('permission', 'permission_denied'),
              containsPair('muted', 0),
            ),
          ]);
        },
        permissionGateway: FakeAppPermissionGateway(
          requestResult: AppPermissionStatus.denied,
        ),
      );
    });

    test('시작 요청이 한도 초과면 starting/limit_reached다', () {
      _runWithHarness(
        (harness) {
          harness.answer();

          expect(harness.callEnds, [
            _callEnd('starting', 'limit_reached', callSessionId: ''),
          ]);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.callLimitInsufficient),
        ),
      );
    });

    test('시작 요청이 연결 실패면 starting/start_failed다', () {
      _runWithHarness(
        (harness) {
          harness.answer();

          expect(harness.callEnds, [
            _callEnd('starting', 'start_failed', callSessionId: ''),
          ]);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.aiServerUnavailable),
        ),
      );
    });

    test('그 밖의 시작 실패는 call_end를 보내지 않는다', () {
      _runWithHarness(
        (harness) {
          harness.answer();

          expect(harness.callEnds, isEmpty);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.unknown),
        ),
      );
    });

    test('방 연결에 실패하면 connecting/room_connect_failed다', () {
      _runWithHarness((harness) {
        harness.answer();

        expect(harness.callEnds, [
          _callEnd('connecting', 'room_connect_failed'),
        ]);
      }, gateway: FakeCallRoomGateway(connectError: StateError('connect')));
    });
  });

  group('call_end 통화 중', () {
    test('재접속에 실패하면 connecting/room_connect_failed고 retry도 남긴다', () {
      _runWithHarness((harness) {
        harness.answer();
        harness.elapse(const Duration(seconds: 40));
        expect(harness.callEnds, isEmpty);

        harness.controller.retryConnection();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('connecting', 'room_connect_failed'),
        ]);
        expect(harness.noticeActions, [
          _notice('connection_timeout', 'retry', 'call-1'),
        ]);
      }, gateway: FakeCallRoomGateway(reconnectResult: false));
    });

    test('에이전트 오류로 방이 닫히면 현재 단계와 agent_error다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(_agentErrorMetadata);
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );

        expect(harness.callEnds, [_callEnd('in_progress', 'agent_error')]);
      });
    });

    test('한도 도달로 방이 닫히면 현재 단계와 limit_reached다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(
          CallRoomDataReceived(
            topic: callEventTopic,
            payload: utf8.encode(
              jsonEncode({
                'type': 'CALL_LIMIT_REACHED',
                'v': 1,
                'limitKind': 'PER_DAY',
              }),
            ),
          ),
        );
        harness.emit(_limitMetadata);
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );

        expect(harness.callEnds, [_callEnd('in_progress', 'limit_reached')]);
      });
    });

    test('방이 정상으로 닫히면 room_closed다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );

        expect(harness.callEnds, [_callEnd('in_progress', 'room_closed')]);
      });
    });

    test('종료 확인 밖의 직접 끊음은 user_hangup이다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.localHangup),
        );

        expect(harness.callEnds, [_callEnd('in_progress', 'user_hangup')]);
      });
    });

    test('종료를 두 번 눌러도 call_end는 1건이다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.controller.confirmEnd();
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.callEnds, [_callEnd('in_progress', 'user_hangup')]);
      });
    });

    test('연결중에 끝내면 connecting/user_left_waiting이다', () {
      _runWithHarness((harness) {
        harness.answer();
        harness.controller.requestEnd();
        harness.flush();

        expect(harness.callEnds, [_callEnd('connecting', 'user_left_waiting')]);
      });
    });

    test('통화를 미리 만드는 요청 중에 나가면 ringing/user_left_ringing이다', () {
      _runWithHarness((harness) {
        harness.repository.startGate = Completer<void>();
        harness.controller.prepareCall(CallIntroChoice.callNow);
        harness.flush();
        expect(harness.phase, isA<CallPreparing>());
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('ringing', 'user_left_ringing', callSessionId: ''),
        ]);
      });
    });
  });

  group('call_end 받기 전 이탈', () {
    test('leaving from questioning reports call_end ringing user_left_ringing '
        'once', () {
      _runWithHarness((harness) {
        harness.controller.prepareCall(CallIntroChoice.checkQuestions);
        harness.flush();
        expect(harness.phase, isA<CallQuestioning>());

        harness.controller.rejectIncomingCall();
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [_callEnd('ringing', 'user_left_ringing')]);
      });
    });

    test('leaving from the intro guide reports call_end once with an empty '
        'session id', () {
      _runWithHarness((harness) {
        harness.controller.rejectIncomingCall();
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('ringing', 'user_left_ringing', callSessionId: ''),
        ]);
      });
    });
  });

  group('안내 카드', () {
    test('시간 초과 카드에서는 보내지 않고 닫을 때 agent_timeout과 close를 보낸다', () {
      _runWithHarness((harness) {
        harness.answer();
        harness.elapse(const Duration(seconds: 40));
        expect(harness.callEnds, isEmpty);

        harness.controller.closeConnectionNotice();
        harness.flush();

        expect(harness.callEnds, [
          allOf(
            _callEnd('connecting', 'agent_timeout'),
            containsPair('muted', 0),
            containsPair('agent_wait_ms', 40000),
          ),
        ]);
        expect(harness.noticeActions, [
          _notice('connection_timeout', 'close', 'call-1'),
        ]);
      });
    });

    test('연결 끊김 카드는 닫을 때 카드 직전 단계와 connection_lost를 보낸다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.connectionLost),
        );
        expect(harness.callEnds, isEmpty);

        harness.controller.closeConnectionNotice();
        harness.flush();

        expect(harness.callEnds, [_callEnd('in_progress', 'connection_lost')]);
        expect(harness.noticeActions, [
          _notice('connection_lost', 'close', 'call-1'),
        ]);
      });
    });

    test('연결 실패 카드는 뜰 때 보냈으므로 닫을 때는 close만 보낸다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(_agentErrorMetadata);
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );
        harness.controller.closeConnectionNotice();
        harness.flush();

        expect(harness.callEnds, hasLength(1));
        expect(harness.noticeActions, [
          _notice('connection_failed', 'close', 'call-1'),
        ]);
      });
    });

    test('연결 실패 카드의 다시 연결은 이전 통화 call_end 1건, retry 1건, 새 통화는 따로 기록한다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(_agentErrorMetadata);
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );

        harness.controller.retryConnection();
        harness.controller.retryConnection();
        harness.flush();
        harness.emit(const CallRoomAgentPresent());
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.noticeActions, [
          _notice('connection_failed', 'retry', 'call-1'),
        ]);
        expect(harness.callEnds, [
          _callEnd('in_progress', 'agent_error'),
          _callEnd('in_progress', 'user_hangup'),
        ]);
      });
    });

    test(
      '시간 초과 카드의 다시 시도 뒤 직접 끝내면 call_end는 1건(user_hangup)이고 대기 시간이 합쳐진다',
      () {
        _runWithHarness((harness) {
          harness.answer();
          harness.elapse(const Duration(seconds: 40));

          harness.controller.retryConnection();
          harness.flush();
          harness.elapse(const Duration(seconds: 2));
          harness.emit(const CallRoomAgentPresent());
          harness.controller.confirmEnd();
          harness.flush();

          expect(harness.callEnds, [
            allOf(
              _callEnd('in_progress', 'user_hangup'),
              containsPair('agent_joined', 1),
              containsPair('agent_wait_ms', 42000),
            ),
          ]);
          expect(harness.noticeActions, [
            _notice('connection_timeout', 'retry', 'call-1'),
          ]);
        });
      },
    );

    test('통화 중 재연결 카드의 통화 마치기는 close와 user_hangup을 보낸다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(const CallRoomReconnecting());
        harness.elapse(const Duration(seconds: 5));

        harness.controller.confirmEnd();
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.callEnds, [_callEnd('in_progress', 'user_hangup')]);
        expect(harness.noticeActions, [
          _notice('connection_lost', 'close', 'call-1'),
        ]);
      });
    });

    test('통화 중 재연결 카드의 다시 연결은 connection_lost retry를 보낸다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.emit(const CallRoomReconnecting());
        harness.elapse(const Duration(seconds: 5));

        harness.controller.retryConnection();
        harness.flush();

        expect(harness.noticeActions, [
          _notice('connection_lost', 'retry', 'call-1'),
        ]);
      });
    });
  });

  group('값', () {
    test('시작 요청 중 스피커를 켜고 연결중에 끝나면 스피커 적용 뒤 읽은 경로를 보낸다', () {
      final audioEnvironment = FakeCallAudioEnvironment()
        ..route = CallAudioRoute.earpiece;
      _runWithHarness(
        (harness) {
          harness.gateway.connectGate = Completer<void>();
          harness.answer();
          expect(harness.phase, isA<CallStarting>());
          harness.controller.toggleSpeaker();
          harness.flush();
          harness.gateway.connectGate?.complete();
          harness.flush();
          expect(harness.phase, isA<CallConnecting>());

          harness.controller.requestEnd();
          harness.flush();

          expect(harness.callEnds, [
            allOf(
              _callEnd('connecting', 'user_left_waiting'),
              containsPair('audio_output', 'speaker'),
              containsPair('audio_input', 'builtin'),
            ),
          ]);
        },
        gateway: _RouteChangingCallRoomGateway(audioEnvironment),
        audioEnvironment: audioEnvironment,
      );
    });

    test('안내 카드 없는 시작 실패 뒤 다시 받으면 그 실패를 먼저 보낸다', () {
      _runWithHarness((harness) {
        harness.answer();
        expect(harness.phase, isA<CallIntroGuide>());

        harness.answerAndJoinAgent();
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('ringing', 'start_failed', callSessionId: ''),
          _callEnd('in_progress', 'user_hangup'),
        ]);
      }, repository: _FailsOnceCallRepository());
    });

    test('사용자가 음소거한 값만 muted로 보낸다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.controller.toggleMute();
        harness.flush();
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.callEnds, [containsPair('muted', 1)]);
      });
    });
  });
}

/// 첫 시작 요청만 처리되지 않은 오류로 실패하는 저장소.
class _FailsOnceCallRepository extends FakeCallRepository {
  _FailsOnceCallRepository() : super(startInfo: _startInfo);

  bool _hasFailed = false;

  @override
  Future<CallStartInfo> startCall() async {
    if (!_hasFailed) {
      _hasFailed = true;
      throw _apiError(ErrorCode.unknown);
    }
    return super.startCall();
  }
}
