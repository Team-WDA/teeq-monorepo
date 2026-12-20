import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';

void main() {
  const withPrevious = CallQuestionnaire(hasPreviousCall: true);
  const withoutPrevious = CallQuestionnaire(hasPreviousCall: false);

  test('selecting a reason moves to the mode question', () {
    final next = withPrevious.selectReason(CallReason.lonely);

    expect(next.step, CallQuestionStep.mode);
    expect(next.reason, CallReason.lonely);
  });

  test('chat with a previous call asks the continuity question', () {
    final next = withPrevious
        .selectReason(CallReason.bored)
        .selectMode(CallMode.chat);

    expect(next.step, CallQuestionStep.continuity);
  });

  test('chat without a previous call completes after the mode', () {
    final next = withoutPrevious
        .selectReason(CallReason.bored)
        .selectMode(CallMode.chat);

    expect(next.step, CallQuestionStep.completed);
    expect(next.toSelection().continuity, isNull);
  });

  test('non-chat modes never ask the continuity question', () {
    for (final mode in [CallMode.counsel, CallMode.game, CallMode.scary]) {
      final next = withPrevious.selectReason(CallReason.worry).selectMode(mode);

      expect(next.step, CallQuestionStep.completed);
    }
  });

  test('changing the mode clears a previously chosen continuity', () {
    const staleAnswer = CallQuestionnaire(
      hasPreviousCall: true,
      step: CallQuestionStep.mode,
      reason: CallReason.bored,
      continuity: CallContinuity.startNew,
    );

    final next = staleAnswer.selectMode(CallMode.game);

    expect(next.continuity, isNull);
    expect(
      next.toSelection().toParticipantAttributes().keys,
      isNot(contains('call_continuity')),
    );
  });

  test('back from continuity returns to mode and keeps the reason', () {
    final atContinuity = withPrevious
        .selectReason(CallReason.goodNews)
        .selectMode(CallMode.chat);

    final next = atContinuity.back();

    expect(next.step, CallQuestionStep.mode);
    expect(next.reason, CallReason.goodNews);
  });

  test('back at the first question stays and reports isAtFirstStep', () {
    final next = withPrevious.back();

    expect(next.step, CallQuestionStep.reason);
    expect(next.isAtFirstStep, isTrue);
  });

  test('a select call for a different step is ignored', () {
    final atMode = withPrevious.selectReason(CallReason.bored);

    expect(identical(atMode.selectReason(CallReason.worry), atMode), isTrue);
    expect(
      identical(atMode.selectContinuity(CallContinuity.startNew), atMode),
      isTrue,
    );
    expect(
      identical(withPrevious.selectMode(CallMode.chat), withPrevious),
      isTrue,
    );
  });

  test('progressNumber is 1, 2 and null for continuity', () {
    final atMode = withPrevious.selectReason(CallReason.bored);
    final atContinuity = atMode.selectMode(CallMode.chat);

    expect(withPrevious.progressNumber, 1);
    expect(atMode.progressNumber, 2);
    expect(atContinuity.progressNumber, isNull);
  });
}
