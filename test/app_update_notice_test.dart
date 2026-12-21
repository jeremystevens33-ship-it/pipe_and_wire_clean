import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/app_update_notice.dart';

void main() {
  test('store versions compare by number rather than text', () {
    expect(AppUpdateNotice.isNewer('1.10.0', '1.9.0'), isTrue);
    expect(AppUpdateNotice.isNewer('2.0', '1.99.99'), isTrue);
    expect(AppUpdateNotice.isNewer('1.2.3', '1.2.3'), isFalse);
    expect(AppUpdateNotice.isNewer('1.2', '1.2.0'), isFalse);
    expect(AppUpdateNotice.isNewer('1.2.9', '1.3.0'), isFalse);
    expect(AppUpdateNotice.isNewer('', '1.0'), isFalse);
    expect(AppUpdateNotice.isNewer('invalid', '1.0'), isFalse);
  });
}
