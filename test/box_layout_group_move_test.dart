import 'package:flutter_test/flutter_test.dart';
import 'package:pipe_and_wire_clean/box_layout_group_move.dart';

void main() {
  test('box resizing centers mixed sizes without changing internal spacing',
      () {
    const marks = [2.5815, 6.324, 10.0];
    const diameters = [1.163, 2.197, 1.163];
    final moved = centerBoxConduits(marks, diameters, 36);
    expect(
        (moved.first - diameters.first / 2) + (moved.last + diameters.last / 2),
        closeTo(36, 1e-10));
    expect(moved[1] - moved[0], closeTo(marks[1] - marks[0], 1e-12));
    expect(moved[2] - moved[1], closeTo(marks[2] - marks[1], 1e-12));
    final narrow = centerBoxConduits(marks, diameters, 4);
    expect(narrow.first,
        lessThan(0)); // Preserve geometry; fit warning handles it.
    expect(
        narrow.last - narrow.first, closeTo(marks.last - marks.first, 1e-12));
  });
  test('midpoint label preserves thirty-seconds for odd sixteenth box widths',
      () {
    expect(formatBoxRulerValue(15.0625 / 2), '7 17/32');
    expect(formatBoxRulerValue(24 / 2), '12');
  });
  test('group movement snaps one anchor and preserves internal offsets', () {
    const original = [2.5815, 6.324, 10.0];
    final moved = translateBoxConduits(original, {0, 1}, 0, 1.43);
    expect(moved[0], 4);
    expect(moved[1] - moved[0], closeTo(original[1] - original[0], 1e-12));
    expect(moved[2], original[2]);
    expect(original, [2.5815, 6.324, 10.0]);
    expect(translateBoxConduits(original, {0, 1}, 0, 0), original);
  });

  test('crossing conduits retains stable identities and a shared displacement',
      () {
    final moved = translateBoxConduits([4, 8, 12], {0, 1}, 0, 10);
    expect(moved, [14, 18, 12]);
    expect(boxConduitOrder(moved), [2, 0, 1]);
    expect(boxConduitOrder([4, 4, 4]), [0, 1, 2]);
    expect(translateBoxConduits([1, 2], {0, 1}, 0, -3), [-2, -1]);
    expect(() => translateBoxConduits([1], {2}, 2, 1), throwsArgumentError);
  });

  test('ruler labels stay sparse and become finer when zoomed', () {
    for (final scale in [.01, .5, 3.0, 20.0, 100.0, 600.0]) {
      final interval = boxRulerInterval(scale);
      expect(interval * scale, greaterThanOrEqualTo(64));
      expect(boxRulerInterval(scale * 2), lessThanOrEqualTo(interval));
    }
    expect(() => boxRulerInterval(0), throwsArgumentError);
  });
}
