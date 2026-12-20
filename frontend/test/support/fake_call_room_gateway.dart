import 'dart:async';

import 'package:teeq/features/call/domain/call_room_event.dart';
import 'package:teeq/features/call/domain/call_room_gateway.dart';
import 'package:teeq/features/call/domain/call_termination.dart';

/// 이벤트를 테스트가 주입하고 호출을 기록하는 테스트용 통화 방 게이트웨이.
class FakeCallRoomGateway implements CallRoomGateway {
  FakeCallRoomGateway({
    this.connectError,
    this.reconnectResult = true,
    this.agentPresentOnConnect = false,
  });

  /// 지정하면 [connect]가 이 오류를 던진다.
  /// 연결 중 취소는 `CallRoomConnectionCancelledException()`을 넣어 흉내 낸다.
  Object? connectError;

  final bool reconnectResult;

  /// true면 [connect] 직후 [CallRoomAgentPresent]를 방출한다.
  final bool agentPresentOnConnect;

  /// 지정하면 [setMicrophoneMuted]가 이 오류를 던진다(테스트 중 바꿀 수 있다).
  Object? microphoneMutedError;

  /// 지정하면 [setSpeakerOutputPreferred]가 이 오류를 던진다(테스트 중 바꿀 수 있다).
  Object? speakerPreferredError;

  final StreamController<CallRoomEvent> _controller =
      StreamController<CallRoomEvent>.broadcast();

  bool _isLocalHangupEmitted = false;

  int connectCount = 0;
  int reconnectCount = 0;
  int disconnectCount = 0;
  int disposeCount = 0;

  /// [connect]가 받은 초기 음소거 값.
  final List<bool> connectMutedArguments = <bool>[];

  /// 접속·재접속마다 보낸 참가자 attributes 기록.
  final List<Map<String, String>> connectParticipantAttributes =
      <Map<String, String>>[];

  /// 지정하면 접속은 성공하되 attributes 전달 실패를 흉내 낸다(통화는 계속된다).
  Object? participantAttributesError;

  Map<String, String> _participantAttributes = const {};

  /// 지정하면 [connect]가 이 게이트가 완료될 때까지 기다린다(연결 지연 재현용).
  Completer<void>? connectGate;
  final List<bool> microphoneMutedCalls = <bool>[];
  final List<bool> speakerPreferredCalls = <bool>[];

  /// 연결·끊기 호출 순서. 순서 검증용이다.
  final List<String> operations = <String>[];

  /// 테스트가 방 이벤트를 흘려보낸다.
  void emit(CallRoomEvent event) => _controller.add(event);

  @override
  Stream<CallRoomEvent> get events => _controller.stream;

  @override
  Future<void> connect({
    required String serverUrl,
    required String accessToken,
    bool isMicrophoneMuted = false,
    Map<String, String> participantAttributes = const {},
  }) async {
    connectCount += 1;
    _participantAttributes = participantAttributes;
    connectMutedArguments.add(isMicrophoneMuted);
    operations.add('connect');
    await connectGate?.future;
    _isLocalHangupEmitted = false;
    final failure = connectError;
    if (failure != null) {
      throw failure;
    }
    _recordParticipantAttributes();
    emit(CallRoomConnected(isAgentPresent: agentPresentOnConnect));
    if (agentPresentOnConnect) {
      emit(const CallRoomAgentPresent());
    }
  }

  @override
  Future<bool> reconnectWithLatestToken() async {
    reconnectCount += 1;
    if (reconnectResult) {
      _recordParticipantAttributes();
      emit(CallRoomConnected(isAgentPresent: agentPresentOnConnect));
    }
    return reconnectResult;
  }

  /// 실제 구현처럼 새 방 접속 직후 비어 있지 않으면 보관한 attributes를 보낸 것으로 기록한다.
  void _recordParticipantAttributes() {
    if (participantAttributesError == null &&
        _participantAttributes.isNotEmpty) {
      connectParticipantAttributes.add(_participantAttributes);
    }
  }

  @override
  Future<void> setMicrophoneMuted(bool isMuted) async {
    microphoneMutedCalls.add(isMuted);
    final failure = microphoneMutedError;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> setSpeakerOutputPreferred(bool isPreferred) async {
    speakerPreferredCalls.add(isPreferred);
    final failure = speakerPreferredError;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<void> disconnect() async {
    disconnectCount += 1;
    operations.add('disconnect');
    // 실제 구현처럼 연결 한 번에 직접 끊음 이벤트는 한 번만 방출한다.
    if (_isLocalHangupEmitted) {
      return;
    }
    _isLocalHangupEmitted = true;
    emit(const CallRoomDisconnected(CallDisconnectCause.localHangup));
  }

  @override
  Future<void> dispose() async {
    disposeCount += 1;
    await _controller.close();
  }
}
