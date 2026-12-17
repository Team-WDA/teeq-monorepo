/// 통화 중 실제로 소리가 나오는 경로.
enum CallAudioRoute {
  bluetooth,
  wired,
  speaker,
  earpiece;

  /// 분석 이벤트의 출력 경로 값.
  String get outputValue => name;

  /// 분석 이벤트의 입력 경로 값. 블루투스·유선이 아니면 기기 내장 마이크다.
  String get inputValue => switch (this) {
    CallAudioRoute.bluetooth => 'bluetooth',
    CallAudioRoute.wired => 'wired',
    CallAudioRoute.speaker || CallAudioRoute.earpiece => 'builtin',
  };
}
