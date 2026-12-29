import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_questionnaire.dart';
import 'package:teeq/features/call/domain/call_reason.dart';

void main() {
  const withPrevious = CallQuestionnaire(hasPreviousCall: true);
  const withoutPrevious = CallQuestionnaire(hasPreviousCall: false);

  test('selecting keeps the step until advance so the choice can be shown', () {
    final selected = withPrevious.selectReason(CallReason.lonely);

    expect(selected.step, CallQuestionStep.reason);
    expect(selected.currentAnswerWireName, 'LONELY');
    expect(
      identical(selected.selectReason(CallReason.worry), selected),
      isTrue,
    );
    expect(selected.advance().step, CallQuestionStep.mode);
  });

  test('advance without an answer is ignored', () {
    expect(identical(withPrevious.advance(), withPrevious), isTrue);
  });

  test('back clears the answer of the question it returns to', () {
    final next = withPrevious.selectReason(CallReason.lonely).advance().back();

    expect(next.step, CallQuestionStep.reason);
    expect(next.answerAttributes, isEmpty);
  });

  test('selecting a reason and advancing moves to the mode question', () {
    final next = withPrevious.selectReason(CallReason.lonely).advance();

    expect(next.step, CallQuestionStep.mode);
    expect(next.reason, CallReason.lonely);
  });

  test('chat with a previous call asks the continuity question', () {
    final next = withPrevious
        .selectReason(CallReason.bored)
        .advance()
        .selectMode(CallMode.chat)
        .advance();

    expect(next.step, CallQuestionStep.continuity);
  });

  test('chat without a previous call completes after the mode', () {
    final next = withoutPrevious
        .selectReason(CallReason.bored)
        .advance()
        .selectMode(CallMode.chat)
        .advance();

    expect(next.step, CallQuestionStep.completed);
    expect(next.toSelection().continuity, isNull);
  });

  test('non-chat modes never ask the continuity question', () {
    for (final mode in [CallMode.counsel, CallMode.game, CallMode.scary]) {
      final next = withPrevious
          .selectReason(CallReason.worry)
          .advance()
          .selectMode(mode)
          .advance();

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

    final next = staleAnswer.selectMode(CallMode.game).advance();

    expect(next.continuity, isNull);
    expect(
      next.toSelection().toParticipantAttributes().keys,
      isNot(contains('call_continuity')),
    );
  });

  test('back from continuity returns to mode and keeps the reason', () {
    final atContinuity = withPrevious
        .selectReason(CallReason.goodNews)
        .advance()
        .selectMode(CallMode.chat)
        .advance();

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
    final atMode = withPrevious.selectReason(CallReason.bored).advance();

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
    final atMode = withPrevious.selectReason(CallReason.bored).advance();
    final atContinuity = atMode.selectMode(CallMode.chat).advance();

    expect(withPrevious.progressNumber, 1);
    expect(atMode.progressNumber, 2);
    expect(atContinuity.progressNumber, isNull);
  });
}
