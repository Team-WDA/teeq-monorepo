import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_reason.dart';
import 'package:teeq/features/call/domain/call_selection.dart';

void main() {
  test('none sends only call_mode', () {
    expect(CallSelection.none.toParticipantAttributes(), {'call_mode': 'NONE'});
  });

  test('omits unanswered values', () {
    const selection = CallSelection(mode: CallMode.game);

    expect(selection.toParticipantAttributes(), {'call_mode': 'GAME'});
  });

  test('includes all three keys when all answered', () {
    const selection = CallSelection(
      mode: CallMode.chat,
      reason: CallReason.walkingHome,
      continuity: CallContinuity.continuePrevious,
    );

    expect(selection.toParticipantAttributes(), {
      'call_mode': 'CHAT',
      'call_reason': 'WALKING_HOME',
      'call_continuity': 'CONTINUE',
    });
  });
}
