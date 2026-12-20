import 'package:teeq/features/call/domain/call_room_event.dart';

/// 통화 방(LiveKit) 연결 계약. 테스트에서는 가짜 구현으로 바꾼다.
///
/// 계약:
/// - [connect]와 성공한 [reconnectWithLatestToken]은 방에 접속한 직후, 마이크를 켜기 전에
///   [CallRoomConnected]를 한 번 방출한다.
/// - [connect]가 끝난 뒤 워커가 이미 방에 있으면 [CallRoomAgentPresent]를 한 번 방출한다.
/// - [disconnect]는 연결 한 번에 `CallRoomDisconnected(CallDisconnectCause.localHangup)`을
///   한 번만 방출한다(두 번 불러도 한 번).
/// - 연결 중에 [dispose]되거나 [disconnect]되면 [connect]는 [CallRoomConnectionCancelledException]을
///   던지고, [reconnectWithLatestToken]은 false를 돌려준다.
/// - [connect]가 받은 `participantAttributes`는 보관해 두었다가, 새 방에 접속할 때마다
///   ([connect]와 [reconnectWithLatestToken] 모두) 접속 성공 직후 비어 있지 않으면 기다리지 않고
///   참가자 attributes로 보낸다. 전달 실패는 통화를 끊지 않고 경고 로그만 남긴다.
abstract interface class CallRoomGateway {
  Stream<CallRoomEvent> get events;

  /// [isMicrophoneMuted]가 true이면 연결 직후 마이크를 켜지 않고 음소거 상태로 둔다.
  /// [participantAttributes]는 접속 직후 AI에 전달할 참가자 attributes다.
  Future<void> connect({
    required String serverUrl,
    required String accessToken,
    bool isMicrophoneMuted = false,
    Map<String, String> participantAttributes = const {},
  });

  /// 최신 토큰으로 다시 연결한다. 성공하면 true.
  Future<bool> reconnectWithLatestToken();

  Future<void> setMicrophoneMuted(bool isMuted);

  Future<void> setSpeakerOutputPreferred(bool isPreferred);

  Future<void> disconnect();

  Future<void> dispose();
}

/// 연결 도중 게이트웨이가 정리되거나 사용자가 직접 끊어 연결을 중단했다.
final class CallRoomConnectionCancelledException implements Exception {
  const CallRoomConnectionCancelledException();

  @override
  String toString() => 'CallRoomConnectionCancelledException';
}
