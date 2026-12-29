import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:teeq/core/analytics/firebase_analytics_gateway.dart';
import 'package:teeq/core/auth/current_member_controller.dart';
import 'package:teeq/core/error/error_handler.dart';
import 'package:teeq/core/logging/app_log_level.dart';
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
import 'package:teeq/features/call/domain/call_analytics.dart';
import 'package:teeq/features/call/domain/call_destination.dart';
import 'package:teeq/features/call/domain/call_event_message.dart';
import 'package:teeq/features/call/domain/call_keep_alive.dart';
import 'package:teeq/features/call/domain/call_limit_kind.dart';
import 'package:teeq/features/call/domain/call_phase.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_repository.dart';
import 'package:teeq/features/call/domain/call_room_event.dart';
import 'package:teeq/features/call/domain/call_room_gateway.dart';
import 'package:teeq/features/call/domain/call_selection.dart';
import 'package:teeq/features/call/domain/call_start_failure.dart';
import 'package:teeq/features/call/domain/call_start_info.dart';
import 'package:teeq/features/call/domain/call_termination.dart';
import 'package:teeq/features/call/domain/call_timing.dart';
import 'package:teeq/features/call/presentation/call_answer_analytics.dart';
import 'package:teeq/features/call/presentation/call_pre_call_analytics.dart';
import 'package:teeq/features/call/presentation/call_room_connect_stopwatch.dart';
import 'package:teeq/features/call/presentation/call_session_analytics.dart';
import 'package:teeq/features/call/presentation/call_session_audio_feedback.dart';
import 'package:teeq/features/call/presentation/call_session_timers.dart';
import 'package:teeq/features/call/presentation/call_timing_provider.dart';
import 'package:teeq/features/home/presentation/home_summary_provider.dart';

part 'call_session_controller.g.dart';

/// 안내 창에서 고른 버튼. 질문을 거칠지 바로 통화할지 정한다. [wireName]은 분석 이벤트 값이다.
enum CallIntroChoice {
  checkQuestions('start'),
  callNow('skip');

  const CallIntroChoice(this.wireName);

  final String wireName;
}

/// 미리 만들어 보관 중인 통화와 그 생성 요청을 보낸 시각.
typedef _PreparedCall = ({CallStartInfo startInfo, DateTime requestedAt});

/// 통화 화면 하나의 상태 머신. 통화 전 안내 창에서 시작해 [CallFinished]로 끝나며,
/// 화면 이동은 하지 않고 [CallFinished.destination]만 정한다.
@riverpod
class CallSessionController extends _$CallSessionController {
  static const String _logName = 'CallSessionController';

  late CallRoomGateway _gateway;
  late CallKeepAlive _keepAlive;
  late CallSessionAudioFeedback _audioFeedback;
  late CallSessionTimers _timers;
  late CallSessionAnalytics _analytics;
  late CallAnswerAnalytics _answerAnalytics;
  late CallPreCallAnalytics _preCallAnalytics;
  late CallRoomConnectStopwatch _roomConnectStopwatch;
  late DateTime Function() _clock;
  late CallTiming _timing;

  /// 통화 시도마다(시작·종료) 늘어난다. 늦게 끝난 비동기 작업이 새 상태를 건드리지 않게 구분한다.
  int _attempt = 0;
  bool _isGatewayDisposed = false;

  /// 연결 실패 카드의 다시 연결하기가 진행 중인지 여부. 재진입을 막는다.
  bool _isRetryingFailedConnection = false;
  bool _isKeepAliveActive = false;

  String? _callSessionId;

  /// 미리 만든 통화. 받을 때 접속에 쓰면 비우고, 취소할 세션을 가져갈 때도 함께 비운다.
  /// 재시도·재생성에서 살아남아야 해서 [_beginAttempt]가 지우지 않는다.
  _PreparedCall? _preparedCall;

  /// 질문에서 고른 값. 없으면 선택 없이 시작한 통화로 본다.
  CallSelection? _selection;

  /// 떠 있는 질문의 진행 상태. 질문 화면이 아니면 null.
  CallQuestionnaire? _questionnaire;

  /// 방 속성과 분석 이벤트가 함께 쓰는 선택값.
  CallSelection get _effectiveSelection => _selection ?? CallSelection.none;

  /// 안내 창에서 마지막으로 고른 버튼. 생성 단계 실패를 재시도할 때 같은 선택을 반복한다.
  CallIntroChoice? _lastIntroChoice;

  /// 받기를 한 번이라도 했는지 여부.
  bool _hasAnswered = false;

  /// 워커가 한 번이라도 보였는지 여부. true면 통화가 시작된 것으로 본다.
  bool _callStarted = false;
  bool _isAgentPresent = false;

  /// 워커가 처음 보인 시각. 재접속 뒤에도 경과 시간은 이 시각부터 센다.
  DateTime? _callStartedAt;
  String? _lastRoomMetadata;
  CallLimitKind? _receivedLimitKind;
  bool _isEndingSoonShown = false;
  bool _isEndingSoonVisible = false;
  bool _isMuted = false;
  bool _isSpeakerOn = false;

  /// 음소거·스피커 전환 요청 순번. 실패한 요청이 가장 최근 요청일 때만 되돌린다.
  int _muteRequestSequence = 0;
  int _speakerRequestSequence = 0;

  /// 안내 카드가 뜨기 직전의 종료 단계. 카드를 닫을 때 `call_end`의 단계로 쓴다.
  CallEndPhase? _noticeEndPhase;

  @override
  CallPhase build() {
    _gateway = ref.watch(callRoomGatewayProvider);
    _keepAlive = ref.watch(callKeepAliveProvider);
    _timing = ref.watch(callTimingProvider);
    _timers = CallSessionTimers(_timing);
    _clock = ref.watch(callClockProvider);
    _analytics = CallSessionAnalytics(
      gateway: ref.watch(analyticsGatewayProvider),
      audioEnvironment: ref.watch(callAudioEnvironmentProvider),
      clock: _clock,
    );
    _answerAnalytics = CallAnswerAnalytics(
      gateway: ref.watch(analyticsGatewayProvider),
      clock: _clock,
    );
    _preCallAnalytics = CallPreCallAnalytics(
      gateway: ref.watch(analyticsGatewayProvider),
      clock: _clock,
    );
    _roomConnectStopwatch = CallRoomConnectStopwatch(clock: _clock);
    // 연결 직후 방출되는 이벤트를 놓치지 않도록 연결 전에 구독한다.
    final subscription = _gateway.events.listen(_handleRoomEvent);
    final audioFeedback = _audioFeedback = CallSessionAudioFeedback(
      soundPlayer: ref.watch(callSoundPlayerProvider),
      vibrator: ref.watch(callVibratorProvider),
      audioEnvironment: ref.watch(callAudioEnvironmentProvider),
      proximityScreen: ref.watch(callProximityScreenProvider),
      readPhase: () => state,
      isMounted: () => ref.mounted,
    );
    // 컨트롤러가 정리돼도 취소가 나가도록 저장소를 미리 잡아 둔다.
    final repository = ref.read(callRepositoryProvider);
    ref.onDispose(() {
      final abandonedCallSessionId = _takeAbandonedCallSessionId();
      if (abandonedCallSessionId != null) {
        unawaited(_cancelCallQuietly(repository, abandonedCallSessionId));
      }
      unawaited(subscription.cancel());
      _timers.cancelAll();
      _stopKeepAlive();
      _disposeGateway();
      audioFeedback.dispose();
      // 전송이 실패해도 위의 취소와 정리는 끝나 있도록 마지막에 보낸다.
      _reportEndIfQuestioning();
    });
    listenSelf(audioFeedback.syncPhase);
    _preCallAnalytics.introViewed();
    return const CallIntroGuide();
  }

  /// 앱이 백그라운드로 가면 울리는 중의 벨소리·진동을 멈춘다.
  void handleAppPaused() => _audioFeedback.handleAppPaused();

  /// 백그라운드에서 멈춘 벨소리·진동을 아직 울리는 중일 때만 다시 시작한다.
  void handleAppResumed() => _audioFeedback.handleAppResumed();

  /// 안내 창의 버튼. 통화를 아직 만들지 않았으면 만들고, 선택에 따라 질문 또는 울리는 화면으로 간다.
  /// 이미 미리 만든 통화가 있으면 다시 만들지 않는다.
  Future<void> prepareCall(CallIntroChoice choice) async {
    if (state is! CallIntroGuide) {
      return;
    }
    _preCallAnalytics.introPressed(choice.wireName);
    await _prepareCall(choice);
  }

  /// [prepareCall]의 본체. 실패 카드의 재시도는 안내 창 버튼을 누른 것이 아니라 바로 이것을 부른다.
  Future<void> _prepareCall(CallIntroChoice choice) async {
    _lastIntroChoice = choice;
    final createsCall = _preparedCall == null;
    _answerAnalytics.introPressed(choice.wireName, createsCall: createsCall);
    if (createsCall) {
      final attempt = _beginAttempt();
      state = CallPreparing(
        asksQuestions: choice == CallIntroChoice.checkQuestions,
      );
      if (await _createCall(attempt, const CallIntroGuide()) == null) {
        return;
      }
    }
    _preCallAnalytics.reportPendingIntroAction(callSessionId: _callSessionId);
    switch (choice) {
      case CallIntroChoice.checkQuestions:
        _enterQuestioning();
      case CallIntroChoice.callNow:
        _enterRinging();
    }
  }

  /// 질문 답을 저장하고 울리는 화면으로 간다.
  void completeQuestions(CallSelection selection) {
    if (state is! CallQuestioning) {
      return;
    }
    _selection = selection;
    _questionnaire = null;
    _enterRinging();
  }

  /// 첫 질문부터 시작한다. 이후 진행은 [questionnaireChanged]가 받는다.
  void _enterQuestioning() {
    const questionnaire = CallQuestionnaire(hasPreviousCall: false);
    _questionnaire = questionnaire;
    state = const CallQuestioning();
    _preCallAnalytics.questionViewed(
      questionnaire.step,
      callSessionId: _callSessionId,
    );
  }

  /// 질문의 진행 상태가 바뀌었다. 고르기·뒤로가기·다음 질문을 분석 이벤트로 보낸다.
  void questionnaireChanged(
    CallQuestionnaire previous,
    CallQuestionnaire next,
  ) {
    if (state is! CallQuestioning) {
      return;
    }
    final answer = next.currentAnswerWireName;
    if (next.step == previous.step) {
      if (answer != null && previous.currentAnswerWireName == null) {
        _preCallAnalytics.questionSelected(
          next.step,
          answer,
          callSessionId: _callSessionId,
        );
      }
    } else if (next.step.index < previous.step.index) {
      _preCallAnalytics.questionBack(
        previous.step,
        callSessionId: _callSessionId,
      );
    }
    // 질문이 끝난 상태는 바로 [completeQuestions]로 이어지므로 마지막 질문을 유지한다.
    if (next.step == CallQuestionStep.completed) {
      return;
    }
    _questionnaire = next;
    if (next.step != previous.step) {
      _preCallAnalytics.questionViewed(
        next.step,
        callSessionId: _callSessionId,
      );
    }
  }

  /// 안내 창·질문을 마치고 밀어서 받기 화면을 띄운다.
  void _enterRinging() {
    state = const CallRinging();
    _answerAnalytics.ringViewed(
      callSessionId: _callSessionId,
      selection: _effectiveSelection,
    );
  }

  /// 질문에서 안내 창으로 돌아간다. 미리 만든 통화는 유지하고 고른 값만 지운다.
  void returnToIntroGuide() {
    if (state is! CallQuestioning) {
      return;
    }
    _preCallAnalytics.questionBack(
      CallQuestionStep.reason,
      callSessionId: _callSessionId,
    );
    _selection = null;
    _questionnaire = null;
    _lastIntroChoice = null;
    _enterIntroGuide();
  }

  void _enterIntroGuide() {
    state = const CallIntroGuide();
    _preCallAnalytics.introViewed();
  }

  /// 밀어서 통화하기 완료. 여러 번 불려도 한 번만 진행한다.
  Future<void> answer() async {
    if (state is! CallRinging) {
      return;
    }
    _hasAnswered = true;
    _answerAnalytics.slid();
    _roomConnectStopwatch.restart();
    state = const CallRequestingPermission();
    try {
      await _checkPermissionThenStart();
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      ref.read(errorHandlerProvider).handle(error);
      _roomConnectStopwatch.reset();
      state = const CallRinging();
    }
  }

  /// 받기 전 단계(안내 창·질문·울리는 화면)의 이탈과 권한 카드의 "나중에 하기".
  /// 통화를 시작하지 않고 홈으로 끝내며, 미리 만든 통화가 있으면 취소한다.
  void rejectIncomingCall() {
    switch (state) {
      case CallIntroGuide():
        _preCallAnalytics.introExited(callSessionId: _callSessionId);
        _reportLeaving(CallEndPhase.intro, CallEndCause.userLeftIntro);
      case CallPreparing():
        // 누른 버튼을 먼저 보낸다. 생성 응답을 받지 못했으므로 ID는 비어 있다.
        _preCallAnalytics.reportPendingIntroAction(callSessionId: null);
        _reportLeaving(CallEndPhase.intro, CallEndCause.userLeftIntro);
      case CallQuestioning():
        _reportEndIfQuestioning();
      case CallRinging():
        _reportLeaving(CallEndPhase.ringing, CallEndCause.userLeftRinging);
      case CallPermissionRequired():
        // 밀어서 받았지만 권한 때문에 시작하지 못한 통화다.
        _reportAnswer();
        _reportEndWith(CallEndPhase.permission, CallEndCause.permissionDenied);
      default:
        return;
    }
    _cancelAbandonedCall();
    _finish(const CallDestinationHome());
  }

  /// 권한 카드의 "권한 허용하기". 이미 허용됐으면 바로 시작하고, 영구 거절이면 설정을 연다.
  Future<void> retryAfterPermissionRequired() async {
    final current = state;
    if (current is! CallPermissionRequired) {
      return;
    }
    state = const CallRequestingPermission();
    try {
      final permissionGateway = ref.read(appPermissionGatewayProvider);
      final status = await permissionGateway.status(AppPermission.microphone);
      if (!ref.mounted) {
        return;
      }
      if (status == AppPermissionStatus.granted) {
        await _startCall();
      } else if (current.shouldOpenSettings) {
        await permissionGateway.openSettings();
        if (ref.mounted) {
          state = current;
        }
      } else {
        await _requestPermissionThenStart();
      }
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      ref.read(errorHandlerProvider).handle(error);
      state = current;
    }
  }

  /// 종료 요청. 워커가 보이기 전(시작 요청 중·연결중)에는 확인 없이 바로 끝낸다.
  void requestEnd() {
    if (_isWaitingForAgent) {
      _endWhileWaitingForAgent();
      return;
    }
    _updateInProgress(
      (phase) => phase.copyWith(isEndConfirmationVisible: true),
    );
  }

  void cancelEnd() => _updateInProgress(
    (phase) => phase.copyWith(isEndConfirmationVisible: false),
  );

  /// 방을 나가고 통화를 끝낸다. 워커가 보이기 전이면 진행 중인 시작을 버리고 바로 끝낸다.
  Future<void> confirmEnd() async {
    if (_isWaitingForAgent) {
      _endWhileWaitingForAgent();
      return;
    }
    final current = state;
    if (current is! CallInProgress) {
      return;
    }
    // disconnect가 직접 끊음 이벤트를 내보내므로 그 전에 사용자가 끊은 것으로 기록한다.
    final isEndReported = _reportEnd(CallEndCause.userHangup);
    if (isEndReported &&
        current.isReconnectNoticeVisible &&
        !current.isEndConfirmationVisible) {
      _analytics.reportNoticeAction(
        CallConnectionNoticeKind.connectionLost,
        CallNoticeAction.close,
      );
    }
    final attempt = _attempt;
    try {
      await _gateway.disconnect();
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      _logWarning('통화 방 나가기 실패', error);
    }
    // 보통은 직접 끊음 이벤트가 먼저 처리해 이미 끝나 있다.
    // 이벤트 경로가 먼저 끝냈으면 세대가 바뀌어 여기서 종료음을 다시 내지 않는다.
    if (!_isStale(attempt)) {
      _playEndToneIfCallStarted();
      _finish(_destinationAfterCall());
    }
  }

  Future<void> toggleMute() async {
    final current = state;
    if (current is! CallControlsPhase) {
      return;
    }
    final previousIsMuted = current.isMuted;
    final sequence = ++_muteRequestSequence;
    _setMuted(!previousIsMuted);
    // 시작 요청 중에는 방이 없으므로 연결 뒤에 한 번에 적용한다.
    if (current is CallStarting) {
      return;
    }
    try {
      await _gateway.setMicrophoneMuted(!previousIsMuted);
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      _logWarning('음소거 전환 실패', error);
      // 그 사이 새 전환이 있었으면 그 결과가 실제 상태이므로 되돌리지 않는다.
      if (sequence == _muteRequestSequence) {
        _setMuted(previousIsMuted);
      }
    }
  }

  Future<void> toggleSpeaker() async {
    final current = state;
    if (current is! CallControlsPhase) {
      return;
    }
    final previousIsSpeakerOn = current.isSpeakerOn;
    final sequence = ++_speakerRequestSequence;
    _setSpeakerOn(!previousIsSpeakerOn);
    if (current is CallStarting) {
      return;
    }
    try {
      await _gateway.setSpeakerOutputPreferred(!previousIsSpeakerOn);
      unawaited(_analytics.refreshAudioRoute());
    } on Object catch (error) {
      if (!ref.mounted) {
        return;
      }
      _logWarning('스피커 전환 실패', error);
      if (sequence == _speakerRequestSequence) {
        _setSpeakerOn(previousIsSpeakerOn);
      }
    }
  }

  void dismissEndingSoon() {
    _isEndingSoonVisible = false;
    _updateInProgress((phase) => phase.copyWith(isEndingSoonVisible: false));
  }

  /// 안내 카드의 "다시 연결하기". 연결 실패는 새 통화를 시작하고, 시간 초과·끊김·재연결 중은
  /// SDK가 갱신한 최신 토큰으로 같은 방에 다시 들어간다.
  Future<void> retryConnection() async {
    final current = state;
    if (current is CallConnectionNotice) {
      if (current.kind == CallConnectionNoticeKind.connectionFailed) {
        // 취소를 기다리는 사이 다시 탭해도 취소 완료 전에 새 시작이 나가지 않게 재진입을 막는다.
        if (_isRetryingFailedConnection) {
          return;
        }
        _isRetryingFailedConnection = true;
        if (_hasAnswered) {
          _roomConnectStopwatch.restart();
        }
        // 새 시작이 시도를 초기화하기 전에 보내 이전 통화의 세션 ID를 싣는다.
        _analytics.reportNoticeAction(current.kind, CallNoticeAction.retry);
        try {
          // 첫 await 전에 동기로 꺼내 두어 기다리는 사이 닫기가 같은 세션을 또 취소하지 않는다.
          final abandonedCallSessionId = _takeAbandonedCallSessionId();
          final repository = ref.read(callRepositoryProvider);
          // 새 세션을 요청하기 전에 이전 방이 남아 있지 않게 먼저 나간다.
          await _disconnectLoggingFailure();
          if (abandonedCallSessionId != null) {
            // 이전 세션이 활성으로 남아 새 시작이 409가 되지 않게 취소를 기다린다(상한 없음).
            await _cancelCallQuietly(repository, abandonedCallSessionId);
          }
          // 기다리는 사이 카드가 닫혔거나 다른 시도가 진행됐으면 멈춘다.
          if (!ref.mounted || !identical(state, current)) {
            return;
          }
          if (_hasAnswered) {
            // 이미 시작된 통화였다면 새 세션이 생기고, 이전 세션의 피드백은 홈 안전망이 연다.
            await _startCall();
          } else {
            // 받기 전 생성 단계 실패는 안내 창의 같은 선택을 다시 한다.
            final introChoice = _lastIntroChoice;
            if (introChoice != null) {
              state = const CallIntroGuide();
              await _prepareCall(introChoice);
            }
          }
        } finally {
          _isRetryingFailedConnection = false;
        }
      } else {
        _analytics.reportNoticeAction(current.kind, CallNoticeAction.retry);
        await _reconnect();
      }
    } else if (current is CallInProgress && current.isReconnectNoticeVisible) {
      _analytics.reportNoticeAction(
        CallConnectionNoticeKind.connectionLost,
        CallNoticeAction.retry,
      );
      await _reconnect();
    }
  }

  /// 안내 카드의 닫기·통화 마치기. 통화가 시작됐으면 피드백, 아니면 홈으로 끝낸다.
  void closeConnectionNotice() {
    final current = state;
    if (current is CallConnectionNotice) {
      _reportEndOnNoticeClose(current.kind);
      _analytics.reportNoticeAction(current.kind, CallNoticeAction.close);
      _cancelAbandonedCall();
      _finish(_destinationAfterCall());
    }
  }

  void finishLimitScreenToFeedback() {
    if (state is CallLimitReached) {
      _finish(_destinationAfterCall());
    }
  }

  void finishLimitScreenToHome() {
    if (state is CallLimitReached) {
      _finish(const CallDestinationHome());
    }
  }

  /// 한도 화면의 "다시 통화하기". 이전 통화 값을 모두 비우고 안내 창으로 돌아간다.
  /// 게이트웨이와 이벤트 구독은 그대로 다시 쓴다(새 연결은 [answer]가 만든다).
  void restartAfterLimitReached() {
    if (state is! CallLimitReached) {
      return;
    }
    // 한도 화면은 항상 `_stopAttempt`로 들어와 포그라운드 유지가 이미 멈춰 있다.
    _beginAttempt();
    _preparedCall = null;
    _selection = null;
    _lastIntroChoice = null;
    _hasAnswered = false;
    _answerAnalytics.reset();
    _roomConnectStopwatch.reset();
    _enterIntroGuide();
  }

  Future<void> _checkPermissionThenStart() async {
    final status = await ref
        .read(appPermissionGatewayProvider)
        .status(AppPermission.microphone);
    if (!ref.mounted) {
      return;
    }
    switch (status) {
      case AppPermissionStatus.granted:
        await _startCall();
      case AppPermissionStatus.permanentlyDenied:
        _roomConnectStopwatch.pause();
        state = const CallPermissionRequired(shouldOpenSettings: true);
      case AppPermissionStatus.denied:
        await _requestPermissionThenStart();
    }
  }

  Future<void> _requestPermissionThenStart() async {
    // 권한 팝업과 이어지는 권한 카드가 떠 있는 시간은 방 연결 시간에 넣지 않는다.
    _roomConnectStopwatch.pause();
    final result = await ref
        .read(appPermissionGatewayProvider)
        .request(AppPermission.microphone);
    if (!ref.mounted) {
      return;
    }
    if (result == AppPermissionStatus.granted) {
      await _startCall();
      return;
    }
    state = CallPermissionRequired(
      shouldOpenSettings: result == AppPermissionStatus.permanentlyDenied,
    );
  }

  /// 통화 시작 API 호출은 [_createCall]이 맡는다. 미리 만든 통화가 있으면 그대로 접속하고,
  /// 없으면 새로 만든 뒤 방 연결 → 마이크 켜기·수화기 출력 → 워커 대기.
  Future<void> _startCall() async {
    _roomConnectStopwatch.resume();
    final preparedCall = _preparedCall;
    final isExpired =
        preparedCall != null &&
        _clock().difference(preparedCall.requestedAt) >=
            _timing.preparedCallMaxAge;
    // 취소를 기다리는 사이 끝나거나 다른 시도가 시작됐는지 알 수 있게 await 전에 잡아 둔다.
    var attempt = preparedCall == null ? _beginAttempt() : _attempt;
    state = CallStarting(isMuted: _isMuted, isSpeakerOn: _isSpeakerOn);
    if (isExpired) {
      // 만료된 통화는 취소가 끝난 뒤에 새로 만든다(활성 세션이 남아 409가 되지 않게).
      final abandonedCallSessionId = _takeAbandonedCallSessionId();
      if (abandonedCallSessionId != null) {
        _answerAnalytics.preparedCallExpired(abandonedCallSessionId);
        await _cancelCallQuietly(
          ref.read(callRepositoryProvider),
          abandonedCallSessionId,
        );
      }
      if (_isStale(attempt) || state is! CallStarting) {
        return;
      }
      attempt = _beginAttempt(keepControls: true);
    }
    final prepared = isExpired || preparedCall == null
        ? await _createCall(attempt, const CallRinging())
        : preparedCall;
    if (prepared == null) {
      return;
    }
    _preparedCall = null;
    _reportAnswer();
    final startInfo = prepared.startInfo;
    var isRoomConnected = false;
    final isMutedAtConnect = _isMuted;
    try {
      await _gateway.connect(
        serverUrl: startInfo.serverUrl,
        accessToken: startInfo.accessToken,
        isMicrophoneMuted: isMutedAtConnect,
        participantAttributes: _effectiveSelection.toParticipantAttributes(),
      );
      isRoomConnected = true;
      await _applyControlsAfterConnect(isMutedAtConnect: isMutedAtConnect);
    } on CallRoomConnectionCancelledException {
      // 화면이 닫히거나 사용자가 끊어 연결을 멈춘 것이라 실패가 아니다.
      return;
    } on Object catch (error) {
      if (!_isStale(attempt)) {
        _logWarning('통화 방 연결 실패', error);
        _reportEndWith(CallEndPhase.connecting, CallEndCause.roomConnectFailed);
        _showNotice(CallConnectionNoticeKind.connectionFailed);
        // 연결된 방은 마이크가 켜져 있으므로 실패 카드 뒤에 남기지 않는다.
        // 카드를 먼저 띄워 이어지는 직접 끊음 이벤트는 무시된다.
        if (isRoomConnected) {
          unawaited(_disconnectLoggingFailure());
        }
      }
      return;
    }
    if (!_isStale(attempt)) {
      _waitForAgent();
    }
  }

  /// 통화 시작 API를 호출해 미리 만든 통화로 보관한다. 실패는 여기서 화면에 반영하고 null을 돌려준다.
  /// 응답이 늦게 와 쓰이지 못한 세션은 취소한다. [unknownErrorPhase]는 알 수 없는 오류 때 돌아갈 단계다.
  Future<_PreparedCall?> _createCall(
    int attempt,
    CallPhase unknownErrorPhase,
  ) async {
    // 컨트롤러가 정리돼도 취소가 끝나도록 await 전에 저장소를 잡아 둔다.
    final repository = ref.read(callRepositoryProvider);
    final requestedAt = _clock();
    final CallStartInfo startInfo;
    try {
      startInfo = await repository.startCall();
    } on Object catch (error) {
      _preCallAnalytics.reportPendingIntroAction(callSessionId: null);
      if (!_isStale(attempt)) {
        _showStartFailure(error, unknownErrorPhase);
      }
      return null;
    }
    if (_isStale(attempt)) {
      _preCallAnalytics.reportPendingIntroAction(callSessionId: null);
      // 응답이 늦게 와 쓰이지 못한 세션이므로 항상 취소 대상이다.
      unawaited(_cancelCallQuietly(repository, startInfo.callSessionId));
      return null;
    }
    _callSessionId = startInfo.callSessionId;
    _analytics.setCallSessionId(startInfo.callSessionId);
    return _preparedCall = (startInfo: startInfo, requestedAt: requestedAt);
  }

  /// 연결하는 동안·적용하는 동안(아직 시작 요청 중이라 방에 보내지 않은) 사용자가 고른
  /// 음소거·스피커 값을 방에 적용한다. 적용하는 사이 값이 또 바뀌면 같아질 때까지 다시 적용한다.
  Future<void> _applyControlsAfterConnect({
    required bool isMutedAtConnect,
  }) async {
    bool? appliedIsSpeakerOn;
    var appliedIsMuted = isMutedAtConnect;
    while (appliedIsSpeakerOn != _isSpeakerOn || appliedIsMuted != _isMuted) {
      if (appliedIsSpeakerOn != _isSpeakerOn) {
        appliedIsSpeakerOn = _isSpeakerOn;
        await _gateway.setSpeakerOutputPreferred(appliedIsSpeakerOn);
      }
      if (appliedIsMuted != _isMuted) {
        appliedIsMuted = _isMuted;
        await _gateway.setMicrophoneMuted(appliedIsMuted);
      }
    }
    // 스피커 적용이 끝난 뒤의 경로를 읽어 연결중에 끝나도 그 값을 보낸다.
    unawaited(_analytics.refreshAudioRoute());
  }

  /// 새 통화 시도를 시작하며 이전 통화의 값을 비운다.
  /// [keepControls]가 true면 사용자가 이미 고른 음소거·스피커 값은 유지한다(받은 뒤의 내부 재생성).
  int _beginAttempt({bool keepControls = false}) {
    _attempt += 1;
    _analytics.startAttempt();
    _timers.cancelAll();
    _callSessionId = null;
    _callStarted = false;
    _isAgentPresent = false;
    _callStartedAt = null;
    _lastRoomMetadata = null;
    _receivedLimitKind = null;
    _isEndingSoonShown = false;
    _isEndingSoonVisible = false;
    if (!keepControls) {
      _isMuted = false;
      _isSpeakerOn = false;
    }
    return _attempt;
  }

  bool _isStale(int attempt) => !ref.mounted || attempt != _attempt;

  void _showStartFailure(Object error, CallPhase unknownErrorPhase) {
    final isPreparing = state is CallPreparing;
    final endPhase = isPreparing ? CallEndPhase.intro : CallEndPhase.starting;
    switch (mapCallStartError(error)) {
      case CallStartDailyLimitExceeded():
        _reportEndWith(endPhase, CallEndCause.limitReached);
        _stopAttempt(
          const CallLimitReached(
            limitKind: CallLimitKind.perDay,
            callStarted: false,
          ),
        );
      case CallStartServiceLimitExceeded():
        _reportEndWith(endPhase, CallEndCause.limitReached);
        _stopAttempt(
          const CallLimitReached(
            limitKind: CallLimitKind.wholeService,
            callStarted: false,
          ),
        );
      case CallStartConnectionFailed():
        _reportEndWith(endPhase, CallEndCause.startFailed);
        _showNotice(CallConnectionNoticeKind.connectionFailed);
      case null:
        _analytics.markStartFailed(
          phase: isPreparing ? CallEndPhase.intro : CallEndPhase.ringing,
          parameters: _endParameters(),
        );
        _roomConnectStopwatch.reset();
        ref.read(errorHandlerProvider).handle(error);
        if (unknownErrorPhase is CallIntroGuide) {
          _enterIntroGuide();
        } else {
          state = unknownErrorPhase;
        }
    }
  }

  Future<void> _reconnect() async {
    final attempt = _attempt;
    _leaveCall();
    _analytics.leftRoom();
    _isAgentPresent = false;
    state = CallConnecting(isMuted: _isMuted, isSpeakerOn: _isSpeakerOn);
    final isReconnected = await _gateway.reconnectWithLatestToken();
    if (_isStale(attempt)) {
      return;
    }
    if (!isReconnected) {
      _reportEndWith(CallEndPhase.connecting, CallEndCause.roomConnectFailed);
      _showNotice(CallConnectionNoticeKind.connectionFailed);
      return;
    }
    // 새 방이므로 시간 초과 카드에서 꺼 둔 마이크와 고른 출력 경로를 다시 적용한다.
    unawaited(_applyMicrophoneMuted(_isMuted));
    unawaited(_applySpeakerOutputPreferred(_isSpeakerOn));
    if (state is CallConnecting) {
      _waitForAgent();
    }
  }

  /// 연결중으로 바꾸고, 워커가 이미 보였으면 바로 통화중으로, 아니면 대기 시간을 잰다.
  void _waitForAgent() {
    state = CallConnecting(isMuted: _isMuted, isSpeakerOn: _isSpeakerOn);
    if (_isAgentPresent) {
      _enterInProgress();
      return;
    }
    _timers.startAgentWait(() {
      if (state is CallConnecting) {
        _showNotice(CallConnectionNoticeKind.connectionTimeout);
        // 카드가 떠 있는 동안 사용자 목소리가 방에 나가지 않게 마이크를 끈다.
        unawaited(_applyMicrophoneMuted(true));
      }
    });
  }

  void _enterInProgress() {
    _timers.cancelAgentWait();
    _callStarted = true;
    final startedAt = _callStartedAt ??= _clock();
    state = CallInProgress(
      elapsed: _clock().difference(startedAt),
      isMuted: _isMuted,
      isSpeakerOn: _isSpeakerOn,
      isEndConfirmationVisible: false,
      // 재접속 뒤 돌아와도 닫지 않은 곧 종료 카드는 그대로 보여 준다.
      isEndingSoonVisible: _isEndingSoonVisible,
      isReconnectNoticeVisible: false,
    );
    // 타이머는 화면 갱신용이고 값은 시각 차이로 계산해 타이머가 멈췄다 돌아와도 맞다.
    _timers.startElapsedRefresh(() {
      unawaited(_analytics.refreshAudioRoute());
      _updateInProgress(
        (phase) => phase.copyWith(elapsed: _clock().difference(startedAt)),
      );
    });
    _startKeepAlive();
  }

  void _handleRoomEvent(CallRoomEvent event) {
    switch (event) {
      case CallRoomConnected(:final isAgentPresent):
        _roomConnectStopwatch.finish();
        _analytics.roomConnected(isAgentPresent: isAgentPresent);
      case CallRoomAgentPresent():
        _handleAgentPresent();
      case CallRoomReconnecting():
        _handleReconnecting();
      case CallRoomReconnected():
        _timers.cancelReconnectNoticeGrace();
        _updateInProgress(
          (phase) => phase.copyWith(isReconnectNoticeVisible: false),
        );
      case CallRoomMetadataChanged(:final metadata):
        _lastRoomMetadata = metadata;
      case CallRoomDataReceived(:final topic, :final payload):
        _handleDataMessage(topic, payload);
      case CallRoomDisconnected(:final cause):
        _handleDisconnected(cause);
    }
  }

  void _handleAgentPresent() {
    _analytics.agentJoined();
    _isAgentPresent = true;
    final current = state;
    if (current is CallConnecting) {
      _enterInProgress();
    } else if (current is CallConnectionNotice &&
        current.kind == CallConnectionNoticeKind.connectionTimeout) {
      // 시간 초과 카드가 뜬 뒤 워커가 늦게 들어오면 통화를 회복한다.
      _attempt += 1;
      unawaited(_applyMicrophoneMuted(_isMuted));
      _enterInProgress();
    }
  }

  /// 자동 재연결이 유예 시간을 넘길 때만 재연결 카드를 띄운다.
  void _handleReconnecting() {
    if (state is! CallInProgress) {
      return;
    }
    _timers.startReconnectNoticeGrace(() {
      _updateInProgress(
        (phase) => phase.copyWith(isReconnectNoticeVisible: true),
      );
    });
  }

  void _handleDataMessage(String? topic, List<int> payload) {
    if (topic != callEventTopic) {
      return;
    }
    switch (parseCallEventMessage(payload)) {
      case CallEndingSoonMessage():
        // 남은 시간 숫자는 화면에 보이지 않으므로 쓰지 않는다(음수여도 카드만 띄운다).
        if (state is CallInProgress && !_isEndingSoonShown) {
          _isEndingSoonShown = true;
          _isEndingSoonVisible = true;
          _updateInProgress(
            (phase) => phase.copyWith(isEndingSoonVisible: true),
          );
        }
      case CallLimitReachedMessage(:final limitKind):
        // 한도 화면은 방이 닫힌 뒤에 보여 준다.
        _receivedLimitKind = limitKind;
      case null:
        return;
    }
  }

  void _handleDisconnected(CallDisconnectCause cause) {
    if (state is! CallConnecting && state is! CallInProgress) {
      return;
    }
    final termination = resolveCallTermination(
      cause: cause,
      lastRoomMetadata: _lastRoomMetadata,
      receivedLimitKind: _receivedLimitKind,
      callStarted: _callStarted,
    );
    switch (termination) {
      case CallEndedNormally():
        _reportEnd(
          cause == CallDisconnectCause.localHangup
              ? CallEndCause.userHangup
              : CallEndCause.roomClosed,
        );
        _playEndToneIfCallStarted();
        _finish(_destinationAfterCall());
      case CallEndedByAgentError():
        _reportEnd(CallEndCause.agentError);
        _showNotice(CallConnectionNoticeKind.connectionFailed);
      case CallEndedByLimit(:final limitKind):
        _reportEnd(CallEndCause.limitReached);
        _playEndToneIfCallStarted();
        _stopAttempt(
          CallLimitReached(limitKind: limitKind, callStarted: _callStarted),
        );
      case CallConnectionLost():
        _showNotice(CallConnectionNoticeKind.connectionLost);
    }
  }

  void _showNotice(CallConnectionNoticeKind kind) {
    _noticeEndPhase = callEndPhaseOf(state);
    _stopAttempt(CallConnectionNotice(kind: kind, callStarted: _callStarted));
  }

  /// 진행 중인 시도를 멈추고 [phase]로 바꾼다. 세대를 올려 늦게 끝난 비동기 작업이 이 상태를 덮지 않게 한다.
  void _stopAttempt(CallPhase phase) {
    _attempt += 1;
    _analytics.stopWaiting();
    _leaveCall();
    state = phase;
  }

  bool get _isWaitingForAgent =>
      state is CallStarting || state is CallConnecting;

  /// 워커가 보이기 전에 끝낸다. 시작·연결 결과는 버리고 방을 나간다(재접속 중이었다면 피드백으로 간다).
  void _endWhileWaitingForAgent() {
    _reportEnd(CallEndCause.userLeftWaiting);
    if (state is CallConnecting) {
      unawaited(_disconnectLoggingFailure());
    }
    _cancelAbandonedCall();
    _playEndToneIfCallStarted();
    _finish(_destinationAfterCall());
  }

  /// 통화가 시작되지 않았고 세션 ID가 있으면 그 ID를 꺼내면서 비운다. 한 번만 꺼내므로
  /// 어떤 경로·재진입에서도 같은 세션이 두 번 취소되지 않는다.
  String? _takeAbandonedCallSessionId() {
    final callSessionId = _callSessionId;
    if (_callStarted || callSessionId == null) {
      return null;
    }
    _callSessionId = null;
    _preparedCall = null;
    return callSessionId;
  }

  /// 버려진 세션이 있으면 기다리지 않고 BE에 취소를 알린다.
  void _cancelAbandonedCall() {
    final callSessionId = _takeAbandonedCallSessionId();
    if (callSessionId != null) {
      unawaited(
        _cancelCallQuietly(ref.read(callRepositoryProvider), callSessionId),
      );
    }
  }

  /// 취소 실패는 화면 이동·상태에 영향을 주지 않고 경고 로그만 남긴다.
  Future<void> _cancelCallQuietly(
    CallRepository repository,
    String callSessionId,
  ) async {
    try {
      await repository.cancelCall(callSessionId);
    } on Object catch (error) {
      if (ref.mounted) {
        _logWarning('통화 취소 실패', error);
      }
    }
  }

  /// 통화가 시작된 뒤 끝날 때만 종료음을 낸다.
  void _playEndToneIfCallStarted() {
    if (_callStarted) {
      _audioFeedback.playEndTone();
    }
  }

  Future<void> _disconnectLoggingFailure() async {
    try {
      await _gateway.disconnect();
    } on Object catch (error) {
      if (ref.mounted) {
        _logWarning('통화 방 나가기 실패', error);
      }
    }
  }

  Future<void> _applyMicrophoneMuted(bool isMuted) async {
    try {
      await _gateway.setMicrophoneMuted(isMuted);
    } on Object catch (error) {
      if (ref.mounted) {
        _logWarning('마이크 상태 변경 실패', error);
      }
    }
  }

  Future<void> _applySpeakerOutputPreferred(bool isSpeakerOn) async {
    try {
      await _gateway.setSpeakerOutputPreferred(isSpeakerOn);
      unawaited(_analytics.refreshAudioRoute());
    } on Object catch (error) {
      if (ref.mounted) {
        _logWarning('출력 경로 변경 실패', error);
      }
    }
  }

  /// 밀어서 받은 통화의 `call_answer`를 보낸다. 이미 보냈으면 아무것도 하지 않는다.
  void _reportAnswer() => _answerAnalytics.reportAnswer(
    callSessionId: _callSessionId,
    selection: _effectiveSelection,
  );

  /// 현재 단계를 종료 단계로 해서 `call_end`를 보낸다. 상태를 바꾸기 전에 불러야 한다.
  bool _reportEnd(CallEndCause cause) {
    final phase = callEndPhaseOf(state);
    return phase != null && _reportEndWith(phase, cause);
  }

  bool _reportEndWith(CallEndPhase phase, CallEndCause cause) =>
      _analytics.reportEnd(
        phase: phase,
        cause: cause,
        isMuted: _isMuted,
        parameters: _endParameters(),
      );

  /// 받기 전에 나갔다. 직전 시작이 안내 카드 없이 실패했으면 그 실패를 원인으로 보낸다.
  void _reportLeaving(CallEndPhase phase, CallEndCause cause) {
    if (_analytics.hasStartFailed) {
      _analytics.reportStartFailure();
    } else {
      _reportEndWith(phase, cause);
    }
  }

  /// 질문이 떠 있는 채로 통화 화면을 떠나면 `call_end`를 보낸다. 컨트롤러가 정리될 때도 부르므로
  /// `state`를 읽지 않는다.
  void _reportEndIfQuestioning() {
    final questionnaire = _questionnaire;
    if (questionnaire == null) {
      return;
    }
    _reportEndWith(questionnaire.step.endPhase, CallEndCause.userLeftQuestion);
    _questionnaire = null;
  }

  /// `call_end`에 싣는, 끝나는 순간까지 고른 값과 방 연결 시간.
  Map<String, Object> _endParameters() {
    final introChoice = _lastIntroChoice;
    return {
      if (introChoice != null) ...{
        'intro_action': introChoice.wireName,
        ...switch (introChoice) {
          CallIntroChoice.callNow =>
            CallSelection.none.toParticipantAttributes(),
          CallIntroChoice.checkQuestions =>
            _selection?.toParticipantAttributes() ??
                _questionnaire?.answerAttributes ??
                const <String, String>{},
        },
      },
      'room_connect_ms': _roomConnectStopwatch.elapsedMilliseconds,
    };
  }

  /// 안내 카드를 닫을 때 아직 보내지 않은 `call_end`를 보낸다. 연결 실패 카드는 뜰 때 이미 보냈다.
  void _reportEndOnNoticeClose(CallConnectionNoticeKind kind) {
    switch (kind) {
      case CallConnectionNoticeKind.connectionFailed:
        return;
      case CallConnectionNoticeKind.connectionTimeout:
        _reportEndWith(CallEndPhase.connecting, CallEndCause.agentTimeout);
      case CallConnectionNoticeKind.connectionLost:
        final phase = _noticeEndPhase;
        if (phase != null) {
          _reportEndWith(phase, CallEndCause.connectionLost);
        }
    }
  }

  CallDestination _destinationAfterCall() {
    final callSessionId = _callSessionId;
    if (_callStarted && callSessionId != null) {
      return CallDestinationFeedback(callSessionId: callSessionId);
    }
    return const CallDestinationHome();
  }

  /// 통화를 끝낸다. 방과 포그라운드 유지를 정리하고, 진행 중인 비동기 작업은 무시되게 한다.
  void _finish(CallDestination destination) {
    _stopAttempt(CallFinished(destination: destination));
    _disposeGateway();
  }

  /// 통화중을 벗어날 때 타이머와 포그라운드 유지를 멈춘다.
  void _leaveCall() {
    _timers.cancelAll();
    _stopKeepAlive();
  }

  void _startKeepAlive() {
    if (_isKeepAliveActive) {
      return;
    }
    _isKeepAliveActive = true;
    unawaited(
      _keepAlive.start(
        notificationBody: buildCallNotificationBody(_characterName()),
      ),
    );
  }

  void _stopKeepAlive() {
    if (!_isKeepAliveActive) {
      return;
    }
    _isKeepAliveActive = false;
    unawaited(_keepAlive.stop());
  }

  void _disposeGateway() {
    if (_isGatewayDisposed) {
      return;
    }
    _isGatewayDisposed = true;
    unawaited(_gateway.dispose());
  }

  /// 통화 화면이 구독 중인 홈 요약의 캐릭터 이름. 아직 없으면 null.
  String? _characterName() {
    final member = ref.read(currentMemberControllerProvider);
    if (member == null) {
      return null;
    }
    return ref.read(homeSummaryProvider(member.memberId)).value?.characterName;
  }

  void _setMuted(bool isMuted) {
    _isMuted = isMuted;
    _syncControls();
  }

  void _setSpeakerOn(bool isSpeakerOn) {
    _isSpeakerOn = isSpeakerOn;
    _syncControls();
  }

  /// 음소거·스피커 값을 현재 단계에 반영한다.
  void _syncControls() {
    final current = state;
    if (current is CallControlsPhase) {
      state = current.copyWithControls(
        isMuted: _isMuted,
        isSpeakerOn: _isSpeakerOn,
      );
    }
  }

  void _updateInProgress(CallInProgress Function(CallInProgress) update) {
    final current = state;
    if (current is CallInProgress) {
      state = update(current);
    }
  }

  void _logWarning(String message, Object error) {
    ref
        .read(appLoggerProvider)
        .log(
          '$message: ${error.runtimeType}',
          name: _logName,
          level: AppLogLevel.warning,
        );
  }
}
