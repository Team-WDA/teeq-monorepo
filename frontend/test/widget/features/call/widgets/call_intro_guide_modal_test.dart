import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:teeq/core/design/app_layout.dart';
import 'package:teeq/core/design/app_theme.dart';
import 'package:teeq/core/ui/progress/button_loading_indicator.dart';
import 'package:teeq/features/call/presentation/widgets/call_intro_action_button.dart';
import 'package:teeq/features/call/presentation/widgets/call_intro_guide_modal.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppLayout.horizontalMargin,
      ),
      child: Center(child: child),
    ),
  ),
);

void main() {
  testWidgets('shows the confirmed intro copy and both buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        CallIntroGuideModal(
          checkQuestionsStatus: CallIntroActionButtonStatus.enabled,
          callNowStatus: CallIntroActionButtonStatus.enabled,
          onCheckQuestions: () {},
          onCallNow: () {},
        ),
      ),
    );

    expect(find.text('통화 전에 잠깐!'), findsOneWidget);
    expect(find.textContaining('주변이 조용할수록 네 목소리가 더 또렷하게 전해져'), findsOneWidget);
    expect(find.textContaining('더 잘 맞춰서 얘기하려고 몇 가지만 물어볼게'), findsOneWidget);
    expect(find.text('질문 확인할래'), findsOneWidget);
    expect(find.text('바로 통화할래'), findsOneWidget);
  });

  testWidgets('reports each button tap once', (tester) async {
    var checkQuestionsCount = 0;
    var callNowCount = 0;
    await tester.pumpWidget(
      _wrap(
        CallIntroGuideModal(
          checkQuestionsStatus: CallIntroActionButtonStatus.enabled,
          callNowStatus: CallIntroActionButtonStatus.enabled,
          onCheckQuestions: () => checkQuestionsCount++,
          onCallNow: () => callNowCount++,
        ),
      ),
    );

    await tester.tap(find.text('질문 확인할래'));
    await tester.tap(find.text('바로 통화할래'));

    expect(checkQuestionsCount, 1);
    expect(callNowCount, 1);
  });

  testWidgets(
    'shows loading on the pressed button only and ignores both taps',
    (tester) async {
      var tapCount = 0;
      await tester.pumpWidget(
        _wrap(
          CallIntroGuideModal(
            checkQuestionsStatus: CallIntroActionButtonStatus.loading,
            callNowStatus: CallIntroActionButtonStatus.dimmed,
            onCheckQuestions: () => tapCount++,
            onCallNow: () => tapCount++,
          ),
        ),
      );

      expect(find.text('질문 확인할래'), findsNothing);
      expect(find.byType(ButtonLoadingIndicator), findsOneWidget);
      expect(find.text('바로 통화할래'), findsOneWidget);
      final buttons = find.byType(GestureDetector);
      for (var index = 0; index < buttons.evaluate().length; index++) {
        await tester.tap(buttons.at(index), warnIfMissed: false);
      }

      expect(tapCount, 0);
    },
  );
}
