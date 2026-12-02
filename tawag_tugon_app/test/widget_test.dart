import 'package:flutter_test/flutter_test.dart';

import 'package:tawag_tugon_app/dialer.dart';

void main() {
  group('buildDialString', () {
    test('plain hotline is dialed as-is', () {
      expect(buildDialString('911'), '911');
      expect(buildDialString('0947-885-9929'), '09478859929');
    });

    test('local written into the number is split and appended after pauses', () {
      expect(buildDialString('(02) 8988-4242 local 8038'), '0289884242,,8038');
      expect(buildDialString('(02) 8988-4242 loc. 8038'), '0289884242,,8038');
      expect(buildDialString('02-8988-4242 ext 8038'), '0289884242,,8038');
      expect(buildDialString('(02) 8988-4242 x8038'), '0289884242,,8038');
    });

    test('explicit extension field wins over the text', () {
      expect(
        buildDialString('(02) 8988-4242', extension: '8038'),
        '0289884242,,8038',
      );
      expect(
        buildDialString('(02) 8988-4242 local 1111', extension: '8038'),
        '0289884242,,8038',
      );
    });

    test('pause count is configurable; 0 means wait for the caller', () {
      expect(
        buildDialString('(02) 8988-4242', extension: '8038', pauses: 3),
        '0289884242,,,8038',
      );
      expect(
        buildDialString('(02) 8988-4242', extension: '8038', pauses: 0),
        '0289884242;8038',
      );
    });

    test('the old bug: the local is no longer glued onto the trunkline', () {
      expect(buildDialString('(02) 8988-4242 local 8038'), isNot('02898842428038'));
    });
  });

  test('displayNumber shows an explicit local', () {
    expect(displayNumber('(02) 8988-4242', '8038'), '(02) 8988-4242 loc. 8038');
    expect(displayNumber('(02) 8988-4242 local 8038', null), '(02) 8988-4242 local 8038');
    // Explicit local wins and the text one is not shown alongside it.
    expect(displayNumber('(02) 8988-4242 local 7245', '8038'), '(02) 8988-4242 loc. 8038');
  });
}
