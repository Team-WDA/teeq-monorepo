import 'package:teeq/features/call/domain/call_continuity.dart';
import 'package:teeq/features/call/domain/call_mode.dart';
import 'package:teeq/features/call/domain/call_reason.dart';

/// 통화 전 안내 창과 질문에 쓰는 문구를 한곳에 모은다.
/// 디자인 확정 전이라 `// 임시:` 표시가 붙은 문구는 확정되면 이 파일에서만 바꾼다.
abstract final class CallQuestionTexts {
  static const String introTitle = '통화 전에 잠깐!';
  static const String introDescriptionQuiet = '주변이 조용할수록 네 목소리가 더 또렷하게 전해져.';
  static const String introDescriptionQuestions = '더 잘 맞춰서 얘기하려고 몇 가지만 물어볼게.';
  static const String introCheckQuestionsLabel = '질문 확인할래';
  static const String introCallNowLabel = '바로 통화할래';

  /// 질문 번호의 분모. 질문 1·2만 번호를 보인다.
  static const int numberedQuestionCount = 2;

  static String progress(int number) => '$number/$numberedQuestionCount';

  static const String reasonQuestion = '왜 전화했어?';
  static const String modeQuestion = '오늘 뭐 하고 싶어?';
  static const String continuityQuestion = '지난번 얘기 이어서 할까?'; // 임시:

  /// 질문 1 선택지. 표시 순서는 선언 순서다.
  static const Map<CallReason, String> reasonLabels = {
    CallReason.bored: '심심해서',
    CallReason.lonely: '외로워서',
    CallReason.walkingHome: '혼자 집 가는 길이라',
    CallReason.worry: '고민이 생겨서',
    CallReason.badMood: '기분이 안 좋아서',
    CallReason.goodNews: '즐거운 일이 생겨서',
  };

  /// 질문 2 선택지. `none`은 질문에서 고를 수 없어 넣지 않는다.
  static const Map<CallMode, String> modeLabels = {
    CallMode.chat: '그냥 평소처럼 수다 떨래',
    CallMode.counsel: '고민 상담해줘',
    CallMode.game: '잼컨이 필요해. 게임하자!',
    CallMode.scary: '무서운 이야기해줘',
  };

  /// 질문 3은 번호 대신 이 문구를 보인다.
  static const String continuityProgressLabel = '하나만 더!'; // 임시:

  static const Map<CallContinuity, String> continuityLabels = {
    CallContinuity.continuePrevious: '이어서 대화하기',
    CallContinuity.startNew: '새로운 내용으로 대화하기',
  };
}
