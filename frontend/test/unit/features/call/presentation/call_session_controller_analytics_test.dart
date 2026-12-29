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
import 'package:teeq/core/permission/app_permission.dart';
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
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_event_message.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/call/domain/call_room_event.dart';
import 'package:teeq/features/call/domain/call_selection.dart';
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

  /// 안내 창 버튼을 누르고 통화가 만들어질 때까지 진행한다.
  void chooseIntro(CallIntroChoice choice) {
    controller.prepareCall(choice);
    flush();
  }

  void slide() {
    controller.answer();
    flush();
  }

  /// 질문 화면이 진행 상태를 바꿀 때처럼 이전·다음 상태를 차례로 알린다.
  CallQuestionnaire questionnaire = const CallQuestionnaire(
    hasPreviousCall: true,
  );

  void changeQuestionnaire(
    CallQuestionnaire Function(CallQuestionnaire current) change,
  ) {
    final previous = questionnaire;
    questionnaire = change(previous);
    controller.questionnaireChanged(previous, questionnaire);
    flush();
  }

  /// 선택지를 누르고 선택 표시가 끝나 다음으로 넘어간다.
  void selectAndAdvance(
    CallQuestionnaire Function(CallQuestionnaire current) select,
  ) {
    changeQuestionnaire(select);
    changeQuestionnaire((current) => current.advance());
  }

  List<Map<String, Object>> get introActions =>
      eventsNamed('call_intro_action');

  /// 질문 이벤트를 보낸 순서대로 이름과 함께 모은다.
  List<Map<String, Object>> get questionEvents => [
    for (final event in analytics.loggedEvents)
      if (event.name.startsWith('call_question_'))
        {'event': event.name, ...event.parameters},
  ];

  List<Map<String, Object>> get ringViews => eventsNamed('call_ring_view');

  List<Map<String, Object>> get callAnswers => eventsNamed('call_answer');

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
  FakeAnalyticsGateway? analyticsGateway,
}) {
  fakeAsync((async) {
    final callRepository =
        repository ?? FakeCallRepository(startInfo: _startInfo);
    final roomGateway = gateway ?? FakeCallRoomGateway();
    final analytics = analyticsGateway ?? FakeAnalyticsGateway();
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
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          allOf(
            _callEnd('ringing', 'user_left_ringing'),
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
            _callEnd('intro', 'start_failed', callSessionId: ''),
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

    test('안내 창 버튼에서 한도 초과면 intro/limit_reached다', () {
      _runWithHarness(
        (harness) {
          harness.answer();

          expect(harness.callEnds, [
            _callEnd('intro', 'limit_reached', callSessionId: ''),
          ]);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.callLimitInsufficient),
        ),
      );
    });

    test('안내 창 버튼에서 생성에 실패하면 intro/start_failed다', () {
      _runWithHarness(
        (harness) {
          harness.answer();

          expect(harness.callEnds, [
            _callEnd('intro', 'start_failed', callSessionId: ''),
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

    test('통화를 미리 만드는 요청 중에 나가면 intro/user_left_intro다', () {
      _runWithHarness((harness) {
        harness.repository.startGate = Completer<void>();
        harness.controller.prepareCall(CallIntroChoice.callNow);
        harness.flush();
        expect(harness.phase, isA<CallPreparing>());
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('intro', 'user_left_intro', callSessionId: ''),
        ]);
      });
    });
  });

  group('call_end 받기 전 이탈', () {
    test('leaving from questioning reports call_end question_1 '
        'user_left_question once', () {
      _runWithHarness((harness) {
        harness.controller.prepareCall(CallIntroChoice.checkQuestions);
        harness.flush();
        expect(harness.phase, isA<CallQuestioning>());

        harness.controller.rejectIncomingCall();
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('question_1', 'user_left_question'),
        ]);
      });
    });

    test('leaving from the intro guide reports call_end once with an empty '
        'session id', () {
      _runWithHarness((harness) {
        harness.controller.rejectIncomingCall();
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [
          _callEnd('intro', 'user_left_intro', callSessionId: ''),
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
          _callEnd('intro', 'start_failed', callSessionId: ''),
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

  group('call_ring_view·call_answer', () {
    const counselSelection = CallSelection(
      mode: CallMode.counsel,
      reason: CallReason.lonely,
    );

    test('질문 경로는 질문이 끝나 밀어서 받기 화면이 뜰 때와 밀 때 선택값을 담아 보낸다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 8));
        expect(harness.ringViews, isEmpty);

        harness.controller.completeQuestions(counselSelection);
        harness.elapse(const Duration(seconds: 3));
        expect(harness.callAnswers, isEmpty);
        harness.slide();

        expect(harness.ringViews, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'start',
            'call_mode': 'COUNSEL',
            'call_reason': 'LONELY',
            'prequestion_ms': 8000,
          },
        ]);
        expect(harness.callAnswers, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'start',
            'call_mode': 'COUNSEL',
            'call_reason': 'LONELY',
            'ring_wait_ms': 3000,
            'since_start_ms': 11000,
            'recreated': 0,
          },
        ]);
      });
    });

    test('질문 3에 답했으면 call_continuity를 담고 값은 방 속성과 같다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.controller.completeQuestions(
          const CallSelection(
            mode: CallMode.chat,
            reason: CallReason.bored,
            continuity: CallContinuity.continuePrevious,
          ),
        );
        harness.slide();

        const selectionKeys = {'call_mode', 'call_reason', 'call_continuity'};
        for (final event in [
          harness.ringViews.single,
          harness.callAnswers.single,
        ]) {
          expect(
            {
              for (final key in selectionKeys)
                if (event.containsKey(key)) key: event[key],
            },
            {
              'call_mode': 'CHAT',
              'call_reason': 'BORED',
              'call_continuity': 'CONTINUE',
            },
          );
        }
      });
    });

    test('바로 통화는 skip과 NONE만 담고 버튼부터 통화 생성까지 걸린 시간을 잰다', () {
      _runWithHarness((harness) {
        harness.repository.startGate = Completer<void>();
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(milliseconds: 700));
        expect(harness.ringViews, isEmpty);
        harness.repository.startGate?.complete();
        harness.flush();
        harness.elapse(const Duration(seconds: 2));
        harness.slide();

        expect(harness.ringViews, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'skip',
            'call_mode': 'NONE',
            'prequestion_ms': 700,
          },
        ]);
        expect(harness.callAnswers, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'skip',
            'call_mode': 'NONE',
            'ring_wait_ms': 2000,
            'since_start_ms': 2700,
            'recreated': 0,
          },
        ]);
      });
    });

    test('질문에서 안내 창으로 돌아가 바로 통화하면 마지막 버튼을 담고 시간은 처음 버튼부터 잰다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 4));
        harness.controller.returnToIntroGuide();
        harness.elapse(const Duration(seconds: 1));
        harness.chooseIntro(CallIntroChoice.callNow);

        expect(harness.ringViews, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'skip',
            'call_mode': 'NONE',
            'prequestion_ms': 5000,
          },
        ]);
      });
    });

    test('50초가 지나 받으면 새 ID가 나온 뒤 이전 ID와 함께 보내고 시간은 민 순간까지 잰다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 10));
        harness.controller.completeQuestions(counselSelection);
        harness.elapse(const Duration(seconds: 45));
        repository
          ..cancelGate = Completer<void>()
          ..startGate = Completer<void>();
        harness.slide();
        harness.elapse(const Duration(seconds: 2));
        expect(harness.callAnswers, isEmpty);
        repository.cancelGate?.complete();
        harness.elapse(const Duration(seconds: 1));
        expect(harness.callAnswers, isEmpty);
        repository.startGate?.complete();
        harness.flush();

        expect(harness.callAnswers, [
          {
            'call_session_id': 'call-2',
            'intro_action': 'start',
            'call_mode': 'COUNSEL',
            'call_reason': 'LONELY',
            'ring_wait_ms': 45000,
            'since_start_ms': 55000,
            'recreated': 1,
            'prev_call_session_id': 'call-1',
          },
        ]);
        expect(harness.ringViews, hasLength(1));
      }, repository: repository);
    });

    test('재생성이 실패하면 보내지 않고, 다시 밀어 새 ID가 나오면 그때 민 순간으로 1건 보낸다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 50));
        repository.startError = _apiError(ErrorCode.unknown);
        harness.slide();
        expect(harness.phase, isA<CallRinging>());
        expect(harness.callAnswers, isEmpty);

        repository.startError = null;
        harness.elapse(const Duration(seconds: 5));
        harness.slide();

        expect(harness.callAnswers, [
          allOf(
            containsPair('call_session_id', 'call-2'),
            containsPair('recreated', 1),
            containsPair('prev_call_session_id', 'call-1'),
            containsPair('ring_wait_ms', 55000),
            containsPair('since_start_ms', 55000),
          ),
        ]);
        expect(harness.ringViews, hasLength(1));
      }, repository: repository);
    });

    test('재생성 실패 카드에서 다시 연결하면 처음 민 순간으로 1건 보낸다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 50));
        repository.startError = _apiError(ErrorCode.aiServerUnavailable);
        harness.slide();
        expect(harness.phase, isA<CallConnectionNotice>());
        expect(harness.callAnswers, isEmpty);

        repository.startError = null;
        harness.elapse(const Duration(seconds: 5));
        harness.controller.retryConnection();
        harness.flush();

        expect(harness.callAnswers, [
          allOf(
            containsPair('call_session_id', 'call-2'),
            containsPair('recreated', 1),
            containsPair('prev_call_session_id', 'call-1'),
            containsPair('since_start_ms', 50000),
          ),
        ]);
      }, repository: repository);
    });

    test('재생성을 기다리다 끊으면 새 ID가 없으므로 보내지 않는다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 50));
        repository.startGate = Completer<void>();
        harness.slide();
        harness.controller.requestEnd();
        repository.startGate?.complete();
        harness.flush();

        expect(harness.callAnswers, isEmpty);
      }, repository: repository);
    });

    test('권한을 거절했다가 허용하면 민 순간의 시간으로 1건만 보낸다', () {
      final permissionGateway = _DeniedThenGrantedPermissionGateway();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 2));
        harness.slide();
        expect(harness.phase, isA<CallPermissionRequired>());
        expect(harness.callAnswers, isEmpty);

        harness.elapse(const Duration(seconds: 6));
        harness.controller.retryAfterPermissionRequired();
        harness.flush();

        expect(harness.callAnswers, [
          {
            'call_session_id': 'call-1',
            'intro_action': 'skip',
            'call_mode': 'NONE',
            'ring_wait_ms': 2000,
            'since_start_ms': 2000,
            'recreated': 0,
          },
        ]);
      }, permissionGateway: permissionGateway);
    });

    test('권한 카드에 머무는 사이 50초가 지나 새로 만들면 새 ID로 1건만 보낸다', () {
      _runWithHarness(
        (harness) {
          harness.chooseIntro(CallIntroChoice.callNow);
          harness.elapse(const Duration(seconds: 2));
          harness.slide();
          harness.elapse(const Duration(seconds: 50));
          harness.controller.retryAfterPermissionRequired();
          harness.flush();

          expect(harness.callAnswers, [
            allOf(
              containsPair('call_session_id', 'call-2'),
              containsPair('recreated', 1),
              containsPair('prev_call_session_id', 'call-1'),
              containsPair('since_start_ms', 2000),
            ),
          ]);
        },
        repository: _SequentialCallRepository(),
        permissionGateway: _DeniedThenGrantedPermissionGateway(),
      );
    });

    test('권한 카드에서 나가면 밀었던 사실을 원래 ID로 1건 보낸다', () {
      _runWithHarness(
        (harness) {
          harness.chooseIntro(CallIntroChoice.callNow);
          harness.elapse(const Duration(seconds: 2));
          harness.slide();
          harness.controller.rejectIncomingCall();
          harness.controller.rejectIncomingCall();
          harness.flush();

          expect(harness.callAnswers, [
            allOf(
              containsPair('call_session_id', 'call-1'),
              containsPair('recreated', 0),
              containsPair('since_start_ms', 2000),
            ),
          ]);
          expect(harness.callEnds, [
            _callEnd('permission', 'permission_denied'),
          ]);
        },
        permissionGateway: FakeAppPermissionGateway(
          requestResult: AppPermissionStatus.denied,
        ),
      );
    });

    test('같은 방 재접속과 새 통화 재시도는 call_answer를 다시 보내지 않는다', () {
      _runWithHarness((harness) {
        harness.answer();
        harness.elapse(const Duration(seconds: 40));
        harness.controller.retryConnection();
        harness.flush();
        harness.emit(const CallRoomAgentPresent());
        harness.emit(_agentErrorMetadata);
        harness.emit(
          const CallRoomDisconnected(CallDisconnectCause.roomDeleted),
        );
        harness.controller.retryConnection();
        harness.flush();

        expect(harness.repository.startCallCount, 2);
        expect(harness.callAnswers, [
          containsPair('call_session_id', 'call-1'),
        ]);
        expect(harness.ringViews, hasLength(1));
      }, repository: _SequentialCallRepository());
    });

    test('받지 않고 나가면 call_answer가 없다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.ringViews, hasLength(1));
        expect(harness.callAnswers, isEmpty);
      });
    });

    test('한도 화면에서 다시 통화하면 시간을 새 버튼부터 다시 잰다', () {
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
        expect(harness.phase, isA<CallLimitReached>());
        harness.elapse(const Duration(seconds: 30));
        harness.controller.restartAfterLimitReached();
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 1));
        harness.slide();

        expect(harness.ringViews.last, containsPair('prequestion_ms', 0));
        expect(harness.callAnswers, [
          containsPair('call_session_id', 'call-1'),
          allOf(
            containsPair('call_session_id', 'call-2'),
            containsPair('ring_wait_ms', 1000),
            containsPair('since_start_ms', 1000),
            containsPair('recreated', 0),
          ),
        ]);
      }, repository: _SequentialCallRepository());
    });

    test('통화 생성 실패로 안내 창에 돌아왔다가 다시 누르면 시간을 새 버튼부터 잰다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        repository.startError = _apiError(ErrorCode.unknown);
        harness.chooseIntro(CallIntroChoice.callNow);
        expect(harness.phase, isA<CallIntroGuide>());

        repository.startError = null;
        harness.elapse(const Duration(minutes: 5));
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 4));
        harness.controller.completeQuestions(counselSelection);
        harness.elapse(const Duration(seconds: 1));
        harness.slide();

        expect(harness.ringViews, [containsPair('prequestion_ms', 4000)]);
        expect(harness.callAnswers, [containsPair('since_start_ms', 5000)]);
      }, repository: repository);
    });

    test('통화 생성 실패 카드에서 다시 연결하면 시간을 다시 연결한 때부터 잰다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        repository.startError = _apiError(ErrorCode.aiServerUnavailable);
        harness.chooseIntro(CallIntroChoice.callNow);
        expect(harness.phase, isA<CallConnectionNotice>());

        repository.startError = null;
        harness.elapse(const Duration(minutes: 5));
        harness.controller.retryConnection();
        harness.flush();

        expect(harness.ringViews, [containsPair('prequestion_ms', 0)]);
      }, repository: repository);
    });

    test('재생성이 한도에 걸린 뒤 다시 통화하면 이전 만료 기록이 남지 않는다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 50));
        repository.startError = _apiError(ErrorCode.callLimitInsufficient);
        harness.slide();
        expect(harness.phase, isA<CallLimitReached>());
        expect(harness.callAnswers, isEmpty);

        repository.startError = null;
        harness.controller.restartAfterLimitReached();
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.slide();

        expect(harness.callAnswers, [
          {
            'call_session_id': 'call-2',
            'intro_action': 'skip',
            'call_mode': 'NONE',
            'ring_wait_ms': 0,
            'since_start_ms': 0,
            'recreated': 0,
          },
        ]);
      }, repository: repository);
    });

    test('전송이 바로 예외를 던져도 통화는 그대로 진행된다', () {
      final uncaughtErrors = <Object>[];
      runZonedGuarded(
        () => _runWithHarness((harness) {
          harness.answer();

          expect(harness.phase, isA<CallConnecting>());
        }, analyticsGateway: _ThrowingAnalyticsGateway()),
        (error, _) => uncaughtErrors.add(error),
      );
      expect(uncaughtErrors, [
        isA<StateError>(),
        isA<StateError>(),
        isA<StateError>(),
      ]);
    });
  });

  group('call_intro_action', () {
    test('통화 생성 응답 뒤에 ID를 붙여 보내고 시간은 누른 순간까지 잰다', () {
      _runWithHarness((harness) {
        harness.elapse(const Duration(seconds: 3));
        harness.repository.startGate = Completer<void>();
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 2));
        expect(harness.introActions, isEmpty);
        harness.repository.startGate?.complete();
        harness.flush();

        expect(harness.introActions, [
          {'call_session_id': 'call-1', 'action': 'start', 'elapsed_ms': 3000},
        ]);
        expect(harness.analytics.loggedEvents.map((event) => event.name), [
          'call_intro_action',
          'call_question_view',
        ]);
      });
    });

    test('안내 창으로 돌아와 다시 누르면 같은 ID로 바로 보내고 다시 뜬 때부터 잰다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 4));
        harness.controller.returnToIntroGuide();
        harness.elapse(const Duration(seconds: 1));
        harness.chooseIntro(CallIntroChoice.callNow);

        expect(harness.introActions.last, {
          'call_session_id': 'call-1',
          'action': 'skip',
          'elapsed_ms': 1000,
        });
      });
    });

    test('생성에 실패하면 빈 ID로 call_end보다 먼저 보낸다', () {
      _runWithHarness(
        (harness) {
          harness.chooseIntro(CallIntroChoice.callNow);

          expect(harness.introActions, [
            {'call_session_id': '', 'action': 'skip', 'elapsed_ms': 0},
          ]);
          expect(harness.analytics.loggedEvents.map((event) => event.name), [
            'call_intro_action',
            'call_end',
          ]);
        },
        repository: FakeCallRepository(
          startError: _apiError(ErrorCode.aiServerUnavailable),
        ),
      );
    });

    test('실패 카드의 다시 연결은 안내 창 버튼이 아니므로 다시 보내지 않는다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        repository.startError = _apiError(ErrorCode.aiServerUnavailable);
        harness.chooseIntro(CallIntroChoice.callNow);
        repository.startError = null;
        harness.controller.retryConnection();
        harness.flush();

        expect(harness.phase, isA<CallRinging>());
        expect(harness.introActions, hasLength(1));
      }, repository: repository);
    });

    test('생성 중에 나가면 누른 버튼만 빈 ID로 1건 보내고 exit는 보내지 않는다', () {
      _runWithHarness((harness) {
        harness.repository.startGate = Completer<void>();
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.controller.rejectIncomingCall();
        harness.repository.startGate?.complete();
        harness.flush();

        expect(harness.introActions, [
          {'call_session_id': '', 'action': 'start', 'elapsed_ms': 0},
        ]);
        expect(harness.callEnds, [containsPair('intro_action', 'start')]);
      });
    });

    test('생성 중에 화면이 닫힌 뒤 생성에 성공해도 누른 버튼을 빈 ID로 보낸다', () {
      _runWithHarness((harness) {
        harness.repository.startGate = Completer<void>();
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.container.dispose();
        harness.repository.startGate?.complete();
        harness.flush();

        expect(harness.introActions, [
          {'call_session_id': '', 'action': 'skip', 'elapsed_ms': 0},
        ]);
      });
    });

    test('바로 나가면 빈 ID로 exit를 보낸다', () {
      _runWithHarness((harness) {
        harness.elapse(const Duration(seconds: 2));
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.introActions, [
          {'call_session_id': '', 'action': 'exit', 'elapsed_ms': 2000},
        ]);
        expect(harness.callEnds.single.keys, isNot(contains('intro_action')));
      });
    });

    test('질문을 보고 돌아와 나가면 만든 통화 ID로 exit를 보낸다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.controller.returnToIntroGuide();
        harness.elapse(const Duration(seconds: 1));
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.introActions.last, {
          'call_session_id': 'call-1',
          'action': 'exit',
          'elapsed_ms': 1000,
        });
        expect(harness.callEnds, [_callEnd('intro', 'user_left_intro')]);
        expect(harness.callEnds.single.keys, isNot(contains('intro_action')));
      });
    });
  });

  group('call_question_*', () {
    test('질문 3개를 답하면 뜰 때와 누를 때를 순서대로 보낸다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.elapse(const Duration(seconds: 2));
        harness.selectAndAdvance((q) => q.selectReason(CallReason.lonely));
        harness.elapse(const Duration(seconds: 3));
        harness.selectAndAdvance((q) => q.selectMode(CallMode.chat));
        harness.elapse(const Duration(seconds: 4));
        harness.selectAndAdvance(
          (q) => q.selectContinuity(CallContinuity.startNew),
        );

        const id = 'call-1';
        expect(harness.questionEvents, [
          {'event': 'call_question_view', 'call_session_id': id, 'step': '1'},
          {
            'event': 'call_question_select',
            'call_session_id': id,
            'step': '1',
            'value': 'LONELY',
            'elapsed_ms': 2000,
          },
          {'event': 'call_question_view', 'call_session_id': id, 'step': '2'},
          {
            'event': 'call_question_select',
            'call_session_id': id,
            'step': '2',
            'value': 'CHAT',
            'elapsed_ms': 3000,
          },
          {'event': 'call_question_view', 'call_session_id': id, 'step': '3'},
          {
            'event': 'call_question_select',
            'call_session_id': id,
            'step': '3',
            'value': 'NEW',
            'elapsed_ms': 4000,
          },
        ]);
      });
    });

    test('뒤로 가면 떠난 질문 번호를 보내고 다시 뜬 질문은 그때부터 잰다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.selectAndAdvance((q) => q.selectReason(CallReason.lonely));
        harness.elapse(const Duration(seconds: 3));
        harness.changeQuestionnaire((q) => q.back());
        harness.elapse(const Duration(seconds: 1));
        harness.controller.returnToIntroGuide();
        harness.flush();

        expect(harness.questionEvents.skip(3), [
          {
            'event': 'call_question_back',
            'call_session_id': 'call-1',
            'step': '2',
            'elapsed_ms': 3000,
          },
          {
            'event': 'call_question_view',
            'call_session_id': 'call-1',
            'step': '1',
          },
          {
            'event': 'call_question_back',
            'call_session_id': 'call-1',
            'step': '1',
            'elapsed_ms': 1000,
          },
        ]);
      });
    });

    test('질문이 떠 있지 않을 때의 진행 상태 변화는 보내지 않는다', () {
      _runWithHarness((harness) {
        harness.changeQuestionnaire((q) => q.selectReason(CallReason.lonely));

        expect(harness.questionEvents, isEmpty);
      });
    });
  });

  group('call_end 선택값', () {
    test('질문 2에서 화면이 닫히면 question_2와 그때까지 고른 값을 보낸다', () {
      late FakeAnalyticsGateway analytics;
      _runWithHarness((harness) {
        analytics = harness.analytics;
        harness.chooseIntro(CallIntroChoice.checkQuestions);
        harness.selectAndAdvance((q) => q.selectReason(CallReason.worry));
        expect(harness.callEnds, isEmpty);
      });

      final callEnd = analytics.loggedEvents.last;
      expect(callEnd.name, 'call_end');
      expect(
        callEnd.parameters,
        allOf(
          _callEnd('question_2', 'user_left_question'),
          containsPair('intro_action', 'start'),
          containsPair('call_reason', 'WORRY'),
          containsPair('room_connect_ms', 0),
        ),
      );
      expect(callEnd.parameters.keys, isNot(contains('call_mode')));
    });

    test('바로 통화는 skip과 NONE을 담는다', () {
      _runWithHarness((harness) {
        harness.answerAndJoinAgent();
        harness.controller.confirmEnd();
        harness.flush();

        expect(harness.callEnds, [
          allOf(
            containsPair('intro_action', 'skip'),
            containsPair('call_mode', 'NONE'),
          ),
        ]);
      });
    });

    test('생성 실패 뒤 다른 버튼을 누르면 실패한 시도의 버튼을 담는다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.chooseIntro(CallIntroChoice.checkQuestions);

        expect(harness.callEnds, [
          allOf(
            _callEnd('intro', 'start_failed', callSessionId: ''),
            containsPair('intro_action', 'skip'),
          ),
        ]);
      }, repository: _FailsOnceCallRepository());
    });
  });

  group('call_end room_connect_ms', () {
    void endCall(_Harness harness) {
      harness.controller.requestEnd();
      harness.flush();
    }

    test('밀지 않고 나가면 0이다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 9));
        harness.controller.rejectIncomingCall();
        harness.flush();

        expect(harness.callEnds, [containsPair('room_connect_ms', 0)]);
      });
    });

    test('민 순간부터 방 연결까지 재고 재접속 시간은 넣지 않는다', () {
      _runWithHarness((harness) {
        harness.gateway.connectGate = Completer<void>();
        harness.answer();
        harness.elapse(const Duration(milliseconds: 1500));
        harness.gateway.connectGate?.complete();
        harness.flush();
        harness.elapse(const Duration(seconds: 40));
        harness.controller.retryConnection();
        harness.elapse(const Duration(seconds: 3));
        endCall(harness);

        expect(harness.callEnds, [containsPair('room_connect_ms', 1500)]);
      });
    });

    test('연결 전에 끊으면 그때까지의 시간이다', () {
      _runWithHarness((harness) {
        harness.gateway.connectGate = Completer<void>();
        harness.answer();
        harness.elapse(const Duration(seconds: 4));
        endCall(harness);

        expect(harness.callEnds, [containsPair('room_connect_ms', 4000)]);
      });
    });

    test('권한 카드가 떠 있던 시간은 뺀다', () {
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.slide();
        harness.elapse(const Duration(seconds: 6));
        harness.gateway.connectGate = Completer<void>();
        harness.controller.retryAfterPermissionRequired();
        harness.elapse(const Duration(seconds: 2));
        endCall(harness);

        expect(harness.callEnds, [containsPair('room_connect_ms', 2000)]);
      }, permissionGateway: _DeniedThenGrantedPermissionGateway());
    });

    test('50초가 지나 새로 만든 시간은 넣는다', () {
      final repository = _SequentialCallRepository();
      _runWithHarness((harness) {
        harness.chooseIntro(CallIntroChoice.callNow);
        harness.elapse(const Duration(seconds: 50));
        repository.startGate = Completer<void>();
        harness.slide();
        harness.elapse(const Duration(seconds: 3));
        repository.startGate?.complete();
        harness.flush();
        endCall(harness);

        expect(harness.callEnds, [
          allOf(
            containsPair('call_session_id', 'call-2'),
            containsPair('room_connect_ms', 3000),
          ),
        ]);
      }, repository: repository);
    });

    test('연결 실패 뒤 다시 연결하면 다시 누른 때부터 잰다', () {
      _runWithHarness((harness) {
        harness.answer();
        harness.elapse(const Duration(seconds: 10));
        harness.gateway
          ..connectError = null
          ..connectGate = Completer<void>();
        harness.controller.retryConnection();
        harness.elapse(const Duration(seconds: 2));
        endCall(harness);

        expect(harness.callEnds, [
          containsPair('room_connect_ms', 0),
          containsPair('room_connect_ms', 2000),
        ]);
      }, gateway: FakeCallRoomGateway(connectError: StateError('connect')));
    });
  });
}

/// 만들 때마다 `call-1`, `call-2`처럼 새 ID를 주는 저장소.
class _SequentialCallRepository extends FakeCallRepository {
  _SequentialCallRepository() : super(startInfo: _startInfo);

  int _createdCount = 0;

  @override
  Future<CallStartInfo> startCall() async {
    final startInfo = await super.startCall();
    _createdCount += 1;
    return CallStartInfo(
      callSessionId: 'call-$_createdCount',
      maxDurationSeconds: startInfo.maxDurationSeconds,
      serverUrl: startInfo.serverUrl,
      accessToken: startInfo.accessToken,
    );
  }
}

/// 첫 권한 요청은 거절하고 두 번째부터 허용하는 게이트웨이.
class _DeniedThenGrantedPermissionGateway extends FakeAppPermissionGateway {
  @override
  Future<AppPermissionStatus> request(AppPermission permission) async {
    requestCount += 1;
    return requestCount == 1
        ? AppPermissionStatus.denied
        : AppPermissionStatus.granted;
  }
}

/// 이벤트를 보내는 순간 동기 예외를 던지는 게이트웨이.
class _ThrowingAnalyticsGateway extends FakeAnalyticsGateway {
  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) =>
      throw StateError('analytics');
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
