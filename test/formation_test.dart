import 'package:flutter_test/flutter_test.dart';
import 'package:tug/game/components.dart';
import 'package:tug/game/data.dart';
import 'package:tug/game/tug_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final team in Team.values) {
    test('Formation spacing for ${team.name}', () {
      final game = TugGame();
      final foot = eras.first.units.firstWhere((u) => !u.mounted);
      final horse = eras.first.units.firstWhere((u) => u.mounted);
      final x = team == Team.player ? kBaseW + 16 : kW - kBaseW - 16;
      final leader = Unit(def: foot, team: team, x: x);
      game.units.add(leader);
      expect(game.spawnClear(team, horse), isFalse);
      leader.position.x += team.dir * 100;
      expect(game.spawnClear(team, horse), isTrue);
      final rider = Unit(def: horse, team: team, x: x);
      final step = game.advanceDistance(rider, 200);
      expect(step, closeTo(100 - leader.halfW - rider.halfW - 4, 1e-9));
    });
  }
}
