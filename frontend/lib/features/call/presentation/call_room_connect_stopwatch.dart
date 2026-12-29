/// 밀어서 받은 순간부터 첫 방 연결까지 걸린 시간을 잰다. 권한을 묻는 동안은 멈춘다.
/// 통화를 새로 만들어도 이어서 재야 하므로 시도마다 초기화하지 않는다.
final class CallRoomConnectStopwatch {
  CallRoomConnectStopwatch({required this.clock});

  final DateTime Function() clock;

  Duration _accumulated = Duration.zero;
  DateTime? _runningSince;
  bool _isFinished = true;

  /// 지금까지 잰 시간. 재는 중이면 지금까지, 시작하지 않았으면 0이다.
  int get elapsedMilliseconds {
    final runningSince = _runningSince;
    final running = runningSince == null
        ? Duration.zero
        : clock().difference(runningSince);
    return (_accumulated + running).inMilliseconds;
  }

  /// 0부터 다시 잰다.
  void restart() {
    _accumulated = Duration.zero;
    _runningSince = clock();
    _isFinished = false;
  }

  void pause() {
    final runningSince = _runningSince;
    if (runningSince == null) {
      return;
    }
    _accumulated += clock().difference(runningSince);
    _runningSince = null;
  }

  /// 멈춘 측정을 잇는다. 이미 재는 중이거나 끝났으면 그대로다.
  void resume() {
    if (!_isFinished) {
      _runningSince ??= clock();
    }
  }

  /// 방에 연결됐다. 이후 재접속은 재지 않는다.
  void finish() {
    pause();
    _isFinished = true;
  }

  /// 재지 않은 상태로 되돌린다.
  void reset() {
    _accumulated = Duration.zero;
    _runningSince = null;
    _isFinished = true;
  }
}
