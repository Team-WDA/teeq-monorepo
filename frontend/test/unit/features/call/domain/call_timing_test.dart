import 'package:flutter_test/flutter_test.dart';
import 'package:teeq/features/call/domain/call_timing.dart';

void main() {
  test('preparedCallMaxAge defaults to 50 seconds', () {
    expect(const CallTiming().preparedCallMaxAge, const Duration(seconds: 50));
  });
}
