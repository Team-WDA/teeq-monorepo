/// 이전 통화를 이어갈지 여부(질문 3). [wireName]은 방 접속 때 AI에 전달하는 값이다.
enum CallContinuity {
  continuePrevious('CONTINUE'),
  startNew('NEW');

  const CallContinuity(this.wireName);

  final String wireName;
}
