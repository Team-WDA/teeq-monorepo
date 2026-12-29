import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_reason.dart';

/// 통화 전 질문에서 고른 값. 방 접속 직후 참가자 attributes로 AI에 전달한다.
final class CallSelection {
  const CallSelection({required this.mode, this.reason, this.continuity});

  /// 질문 없이 시작한 통화. `call_mode`만 `NONE`으로 보낸다.
  static const CallSelection none = CallSelection(mode: CallMode.none);

  final CallMode mode;
  final CallReason? reason;
  final CallContinuity? continuity;

  /// 방 접속 attributes. 고르지 않은 값은 키를 넣지 않는다.
  Map<String, String> toParticipantAttributes() => {
    'call_mode': mode.wireName,
    if (reason != null) 'call_reason': reason!.wireName,
    if (continuity != null) 'call_continuity': continuity!.wireName,
  };
}
