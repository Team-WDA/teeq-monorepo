/// 디자인 토큰: 애니메이션 길이.
abstract final class AppAnimationDurations {
  static const Duration fast = Duration(milliseconds: 150);

  /// 고른 선택지를 보여 준 뒤 다음 화면으로 넘어가기까지의 길이.
  static const Duration selectionFeedback = Duration(milliseconds: 200);

  /// 캐릭터 생성 중 화면에서 한 단계를 보여 주는 길이.
  static const Duration generationStage = Duration(milliseconds: 3000);
}
