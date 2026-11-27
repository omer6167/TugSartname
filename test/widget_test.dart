import 'package:flutter_test/flutter_test.dart';
import 'package:tug/game/data.dart';

void main() {
  test('her çağda 3 birlik var', () {
    expect(eras.length, 3);
    for (final e in eras) {
      expect(e.units.length, 3);
    }
  });

  test('çağ eşikleri artan sırada', () {
    expect(eras[0].nextXp! < eras[1].nextXp!, isTrue);
    expect(eras.last.nextXp, isNull);
  });
}
