import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/data/platform_call_audio_environment.dart';
import 'package:teeq/features/call/domain/call_audio_route.dart';

void main() {
  group('callAudioRouteFromAndroid', () {
    const expected = <AndroidAudioDeviceType, CallAudioRoute?>{
      AndroidAudioDeviceType.bluetoothSco: CallAudioRoute.bluetooth,
      AndroidAudioDeviceType.bluetoothA2dp: CallAudioRoute.bluetooth,
      AndroidAudioDeviceType.wiredHeadset: CallAudioRoute.wired,
      AndroidAudioDeviceType.wiredHeadphones: CallAudioRoute.wired,
      AndroidAudioDeviceType.usbHeadset: CallAudioRoute.wired,
      AndroidAudioDeviceType.usbDevice: CallAudioRoute.wired,
      AndroidAudioDeviceType.builtInSpeaker: CallAudioRoute.speaker,
      AndroidAudioDeviceType.builtInEarpiece: CallAudioRoute.earpiece,
      AndroidAudioDeviceType.hdmi: null,
      AndroidAudioDeviceType.unknown: null,
    };

    test('표에 있는 장치 종류를 매핑한다', () {
      expected.forEach((type, route) {
        expect(callAudioRouteFromAndroid(type), route, reason: '$type');
      });
    });

    test('표에 없는 장치 종류는 null이다', () {
      final unlisted = AndroidAudioDeviceType.values.where(
        (type) => !expected.containsKey(type),
      );
      for (final type in unlisted) {
        expect(callAudioRouteFromAndroid(type), isNull, reason: '$type');
      }
    });
  });

  group('callAudioRouteFromIos', () {
    const expected = <AVAudioSessionPort, CallAudioRoute?>{
      AVAudioSessionPort.bluetoothHfp: CallAudioRoute.bluetooth,
      AVAudioSessionPort.bluetoothA2dp: CallAudioRoute.bluetooth,
      AVAudioSessionPort.bluetoothLe: CallAudioRoute.bluetooth,
      AVAudioSessionPort.headphones: CallAudioRoute.wired,
      AVAudioSessionPort.headsetMic: CallAudioRoute.wired,
      AVAudioSessionPort.usbAudio: CallAudioRoute.wired,
      AVAudioSessionPort.builtInSpeaker: CallAudioRoute.speaker,
      AVAudioSessionPort.builtInReceiver: CallAudioRoute.earpiece,
      AVAudioSessionPort.airPlay: null,
      AVAudioSessionPort.hdmi: null,
    };

    test('표에 있는 포트를 매핑한다', () {
      expected.forEach((port, route) {
        expect(callAudioRouteFromIos(port), route, reason: '$port');
      });
    });

    test('표에 없는 포트는 null이다', () {
      final unlisted = AVAudioSessionPort.values.where(
        (port) => !expected.containsKey(port),
      );
      for (final port in unlisted) {
        expect(callAudioRouteFromIos(port), isNull, reason: '$port');
      }
    });
  });

  test('CallAudioRoute의 출력·입력 값', () {
    expect(CallAudioRoute.speaker.outputValue, 'speaker');
    expect(CallAudioRoute.earpiece.outputValue, 'earpiece');
    expect(CallAudioRoute.bluetooth.inputValue, 'bluetooth');
    expect(CallAudioRoute.wired.inputValue, 'wired');
    expect(CallAudioRoute.speaker.inputValue, 'builtin');
    expect(CallAudioRoute.earpiece.inputValue, 'builtin');
  });
}
