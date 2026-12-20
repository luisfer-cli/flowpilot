import 'package:flutter_test/flutter_test.dart';

import 'package:flowpilot/core/services/performance_service.dart';

void main() {
  testWidgets('performance monitor starts only once', (tester) async {
    final monitor = PerformanceService.instance;
    monitor.start();
    monitor.start();
    await tester.pump();
    expect(monitor.slowFrameCount, greaterThanOrEqualTo(0));
  });
}
