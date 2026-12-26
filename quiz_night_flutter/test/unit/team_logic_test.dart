import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/features/room/teams/team_logic.dart';

import '../fakes/fakes.dart';

const f = PlayerStatus.finalist;
const out = PlayerStatus.eliminated;

void main() {
  group('Given a game with teams', () {
    RoomState room(
      List<PlayerView> players, {
      List<String> teams = const ['Kings', 'Queens', 'Royals'],
    }) => roomState(
      status: RoomStatus.reveal,
      round: 1,
      players: players,
    ).copyWith(teams: teams);

    List<(int, String)> ranks(RoomState r) => [
      for (final t in teamStandings(r)) (t.rank, t.name),
    ];

    test('when a small team has more players in then it beats a bigger '
        'team with more points', () {
      final r = room([
        player(1, 'A', team: 'Kings', score: 9000),
        player(2, 'B', team: 'Kings', score: 9000, status: out),
        player(3, 'C', team: 'Kings', score: 9000, status: out),
        player(4, 'D', team: 'Queens', score: 100),
        player(5, 'E', team: 'Queens', score: 100),
      ]);
      expect(ranks(r), [(1, 'Queens'), (2, 'Kings'), (3, 'Royals')]);
      expect(teamLineFor(r, r.players.first), contains('1 still in'));
      expect(teamLineFor(r, r.players.first), contains('2nd of 3 teams'));
    });

    test('when as many are in then average points decide, the final '
        'included', () {
      final r = room([
        player(1, 'A', team: 'Kings', score: 2000, status: f),
        player(
          2,
          'B',
          team: 'Queens',
          score: 1500,
          finalScore: 1000,
          status: f,
        ),
      ]);
      expect(ranks(r).first, (1, 'Queens'));
      expect(teamStandings(r).first.average, 2500);
      expect(topTeamLine(r)!.title, 'Top team: Queens');
      expect(
        topTeamLine(r)!.detail,
        '1 in the final, averaging 2,500 points',
      );
    });

    test('when someone left then they are no longer in, and a late joiner '
        'does not lower the average', () {
      final r = room([
        player(1, 'A', team: 'Kings', score: 1000).copyWith(left: true),
        player(2, 'B', team: 'Queens', score: 1000),
        player(3, 'C', team: 'Queens', status: out, eliminatedInRound: 0),
      ]);
      final queens = teamStandings(r).first;
      expect(queens.name, 'Queens');
      expect(queens.average, 1000);
      expect(queens.joined, 2);
      expect(teamStandings(r)[1].stillIn, 0);
    });

    test('when teams are level then they share the place', () {
      final r = room([
        player(1, 'A', team: 'Kings', score: 500),
        player(2, 'B', team: 'Queens', score: 500),
      ]);
      expect(ranks(r), [(1, 'Kings'), (1, 'Queens'), (3, 'Royals')]);
      expect(topTeamLine(r)!.title, 'Top teams: Kings and Queens');
    });

    test('when listed for the lobby then the host\'s order is kept', () {
      final r = room([player(1, 'A', team: 'Royals')]);
      expect(
        [for (final t in teamStandings(r, byRank: false)) t.name],
        ['Kings', 'Queens', 'Royals'],
      );
    });

    test('when the room has no teams then there is nothing to show', () {
      final r = roomState(players: [player(1, 'A')]);
      expect(teamStandings(r), isEmpty);
      expect(teamLineFor(r, r.players.first), isNull);
      expect(topTeamLine(r), isNull);
    });
  });
}
