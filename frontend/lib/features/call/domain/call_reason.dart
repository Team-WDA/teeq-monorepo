/// 통화를 거는 이유(질문 1). [wireName]은 방 접속 때 AI에 전달하는 값이다.
enum CallReason {
  bored('BORED'),
  lonely('LONELY'),
  walkingHome('WALKING_HOME'),
  worry('WORRY'),
  badMood('BAD_MOOD'),
  goodNews('GOOD_NEWS');

  const CallReason(this.wireName);

  final String wireName;
}
