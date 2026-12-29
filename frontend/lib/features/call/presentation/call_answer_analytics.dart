import 'dart:async';

import 'package:teeq/core/analytics/analytics_gateway.dart';
import 'package:teeq/features/call/domain/call_selection.dart';

/// 안내 창 버튼부터 밀어서 받을 때까지의 분석 이벤트(`call_ring_view`, `call_answer`)를 보낸다.
///
/// 받을 때 만료된 통화를 다시 만들면 시도가 바뀌어도 시간은 처음 버튼부터 재야 하므로,
/// 시도마다 초기화되는 `CallSessionAnalytics`와 나눠 [reset] 전까지 값을 유지한다.
final class CallAnswerAnalytics {
  CallAnswerAnalytics({required this.gateway, required this.clock});

  final AnalyticsGateway gateway;
  final DateTime Function() clock;

  String? _introAction;
  DateTime? _introPressedAt;
  DateTime? _ringViewedAt;

  /// 밀었지만 아직 `call_answer`를 보내지 않은 시각. 보내면 비워 같은 받기를 두 번 보내지 않는다.
  DateTime? _slidAt;

  /// 받을 때 만료돼 취소한 통화 ID. 새 통화로 `call_answer`를 보낼 때까지 유지한다.
  String? _expiredCallSessionId;

  /// 안내 창 버튼을 눌렀다. 동작은 마지막 버튼을 쓴다. 시각은 통화를 새로 만들 때만 바꿔,
  /// 미리 만든 통화를 다시 쓰면 그 통화를 만든 버튼부터 잰다.
  void introPressed(String introAction, {required bool createsCall}) {
    _introAction = introAction;
    if (createsCall) {
      _introPressedAt = clock();
    }
  }

  /// 밀어서 받기 화면이 떴다.
  void ringViewed({
    required String? callSessionId,
    required CallSelection selection,
  }) {
    final introAction = _introAction;
    final introPressedAt = _introPressedAt;
    if (callSessionId == null ||
        introAction == null ||
        introPressedAt == null) {
      return;
    }
    final viewedAt = _ringViewedAt = clock();
    _send('call_ring_view', {
      'call_session_id': callSessionId,
      'intro_action': introAction,
      ...selection.toParticipantAttributes(),
      'prequestion_ms': viewedAt.difference(introPressedAt).inMilliseconds,
    });
  }

  /// 밀어서 받았다. 쓸 통화 ID가 정해지면 [reportAnswer]가 이 시각으로 보낸다.
  void slid() {
    _slidAt = clock();
  }

  /// 미리 만든 통화가 만료돼 취소하고 새로 만든다.
  void preparedCallExpired(String callSessionId) {
    _expiredCallSessionId = callSessionId;
  }

  /// 밀어서 받은 통화의 ID가 정해졌다. 아직 보내지 않은 받기가 있을 때만 보낸다.
  void reportAnswer({
    required String? callSessionId,
    required CallSelection selection,
  }) {
    final introAction = _introAction;
    final introPressedAt = _introPressedAt;
    final ringViewedAt = _ringViewedAt;
    final slidAt = _slidAt;
    if (callSessionId == null ||
        introAction == null ||
        introPressedAt == null ||
        ringViewedAt == null ||
        slidAt == null) {
      return;
    }
    final expiredCallSessionId = _expiredCallSessionId;
    _slidAt = null;
    _expiredCallSessionId = null;
    _send('call_answer', {
      'call_session_id': callSessionId,
      'intro_action': introAction,
      ...selection.toParticipantAttributes(),
      'ring_wait_ms': slidAt.difference(ringViewedAt).inMilliseconds,
      'since_start_ms': slidAt.difference(introPressedAt).inMilliseconds,
      'recreated': expiredCallSessionId == null ? 0 : 1,
      'prev_call_session_id': ?expiredCallSessionId,
    });
  }

  /// 안내 창부터 새로 시작할 때 모든 값을 비운다.
  void reset() {
    _introAction = null;
    _introPressedAt = null;
    _ringViewedAt = null;
    _slidAt = null;
    _expiredCallSessionId = null;
  }

  /// 기다리지 않고 보낸다. 바로 던진 예외도 비동기 오류로 바꿔 통화 흐름을 막지 않는다.
  void _send(String name, Map<String, Object> parameters) {
    unawaited(Future.sync(() => gateway.logEvent(name, parameters)));
  }
}
