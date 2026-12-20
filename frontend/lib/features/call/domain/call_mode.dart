/// 통화 방식. [wireName]은 방 접속 때 AI에 전달하는 값이다.
enum CallMode {
  chat('CHAT'),
  counsel('COUNSEL'),
  game('GAME'),
  scary('SCARY'),

  /// 질문을 거치지 않고 통화를 시작한 경우.
  none('NONE');

  const CallMode(this.wireName);

  final String wireName;
}
