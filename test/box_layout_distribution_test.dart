import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_layout_distribution.dart';

void main() {
  test(
      'mixed-size clear gaps preserve endpoints and equalize all interior gaps',
      () {
    final original = [2.0, 3.5, 10.0, 14.0];
    final result = distributeBoxConduits(original, [1, 3, 2, 1], 3, 0,
        equalCenters: false);
    expect(result.canApply, isTrue);
    expect(result.centers, [2, 6, 10.5, 14]);
    expect(result.clearGap, 2);
    expect(original, [2, 3.5, 10, 14]);
    expect(result.indices, [0, 1, 2, 3]);
  });

  test('equal centers differ from equal gaps for mixed sizes', () {
    final result = distributeBoxConduits([2, 3.5, 10, 14], [1, 3, 2, 1], 0, 3,
        equalCenters: true);
    expect(result.centers, [2, 6, 10, 14]);
    expect(result.centerSpacing, 4);
    expect(result.clearGap, 1.5);
  });

  test('only conduits strictly between selected endpoints move', () {
    final result = distributeBoxConduits(
        [0, 2, 4, 7, 12, 20], [1, 1, 3, 2, 1, 1], 1, 4,
        equalCenters: false);
    expect(result.centers[0], 0);
    expect(result.centers[1], 2);
    expect(result.centers[4], 12);
    expect(result.centers[5], 20);
    expect(result.clearGap, closeTo(4 / 3, 1e-9));
  });

  test('zero clear gap fits exactly without moving endpoint centers', () {
    final result =
        distributeBoxConduits([1, 3, 7], [2, 3, 4], 0, 2, equalCenters: false);
    expect(result.canApply, isTrue);
    expect(result.clearGap, 0);
    expect(result.centers, [1, 3.5, 7]);
  });

  test('equal centers can overlap when equal gaps still fit', () {
    final gaps = distributeBoxConduits([1, 4, 8, 12], [1, 5, 5, 1], 0, 3,
        equalCenters: false);
    final centers = distributeBoxConduits([1, 4, 8, 12], [1, 5, 5, 1], 0, 3,
        equalCenters: true);
    expect(gaps.canApply, isTrue);
    expect(centers.canApply, isFalse);
    expect(centers.error, contains('try Equal clear gaps'));
  });

  test(
      'insufficient space and adjacent endpoints explain why Apply is unavailable',
      () {
    for (final centersMode in [false, true]) {
      final result = distributeBoxConduits([1, 3, 5], [2, 6, 2], 0, 2,
          equalCenters: centersMode);
      expect(result.canApply, isFalse);
      expect(result.centers.first, 1);
      expect(result.centers.last, 5);
    }
    expect(
        distributeBoxConduits([1, 3, 5], [1, 1, 1], 0, 1, equalCenters: false)
            .error,
        contains('at least one conduit'));
    expect(
        () => distributeBoxConduits([1, 2], [1, 1], 0, 0, equalCenters: false),
        throwsArgumentError);
  });
}
