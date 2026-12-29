import 'dart:async';

import 'package:teeq/core/analytics/analytics_gateway.dart';
import 'package:teeq/features/call/domain/call_analytics.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';

/// 안내 창과 통화 전 질문의 분석 이벤트(`call_intro_action`, `call_question_*`)를 보낸다.
///
/// 통화를 만들기 전부터 값을 재야 하므로 시도마다 초기화되는 `CallSessionAnalytics`와 나눈다.
/// 통화 ID가 아직 없으면 빈 값으로 보낸다.
final class CallPreCallAnalytics {
  CallPreCallAnalytics({required this.gateway, required this.clock});

  static const String _exitAction = 'exit';

  final AnalyticsGateway gateway;
  final DateTime Function() clock;

  DateTime? _introViewedAt;
  DateTime? _questionViewedAt;

  /// 눌렀지만 통화 ID가 정해지지 않아 아직 보내지 않은 안내 창 버튼.
  ({String action, int elapsedMilliseconds})? _pendingIntroAction;

  /// 안내 창이 떴다. 다시 뜨면 그때부터 새로 잰다.
  void introViewed() {
    _introViewedAt = clock();
  }

  /// 안내 창 버튼을 눌렀다. 통화 ID가 정해지면 [reportPendingIntroAction]이 보낸다.
  void introPressed(String action) {
    _pendingIntroAction = (
      action: action,
      elapsedMilliseconds: _millisecondsSince(_introViewedAt),
    );
  }

  /// 눌러 둔 안내 창 버튼을 보낸다. 이미 보냈으면 아무것도 하지 않는다.
  void reportPendingIntroAction({required String? callSessionId}) {
    final pending = _pendingIntroAction;
    if (pending == null) {
      return;
    }
    _pendingIntroAction = null;
    _sendIntroAction(
      callSessionId,
      pending.action,
      pending.elapsedMilliseconds,
    );
  }

  /// 안내 창에서 버튼을 누르지 않고 나갔다.
  void introExited({required String? callSessionId}) => _sendIntroAction(
    callSessionId,
    _exitAction,
    _millisecondsSince(_introViewedAt),
  );

  /// 질문이 떴다. 뒤로 가서 다시 뜬 것도 포함한다.
  void questionViewed(CallQuestionStep step, {required String? callSessionId}) {
    _questionViewedAt = clock();
    _send('call_question_view', callSessionId, {
      'step': step.analyticsStepValue,
    });
  }

  void questionSelected(
    CallQuestionStep step,
    String value, {
    required String? callSessionId,
  }) => _send('call_question_select', callSessionId, {
    'step': step.analyticsStepValue,
    'value': value,
    'elapsed_ms': _millisecondsSince(_questionViewedAt),
  });

  /// [step] 질문을 뒤로가기로 떠났다.
  void questionBack(CallQuestionStep step, {required String? callSessionId}) =>
      _send('call_question_back', callSessionId, {
        'step': step.analyticsStepValue,
        'elapsed_ms': _millisecondsSince(_questionViewedAt),
      });

  int _millisecondsSince(DateTime? startedAt) =>
      startedAt == null ? 0 : clock().difference(startedAt).inMilliseconds;

  void _sendIntroAction(
    String? callSessionId,
    String action,
    int elapsedMilliseconds,
  ) => _send('call_intro_action', callSessionId, {
    'action': action,
    'elapsed_ms': elapsedMilliseconds,
  });

  /// 기다리지 않고 보낸다. 바로 던진 예외도 비동기 오류로 바꿔 통화 흐름을 막지 않는다.
  void _send(
    String name,
    String? callSessionId,
    Map<String, Object> parameters,
  ) {
    unawaited(
      Future.sync(
        () => gateway.logEvent(name, {
          'call_session_id': callSessionId ?? '',
          ...parameters,
        }),
      ),
    );
  }
}
