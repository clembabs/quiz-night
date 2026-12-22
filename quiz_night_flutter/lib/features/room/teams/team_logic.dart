import 'package:quiz_night_client/quiz_night_client.dart';

import '../../../widgets/qn/standings_row.dart' show formatScore;
import '../round_logic.dart';
import '../standings_logic.dart';

/// How one team is doing.
class TeamStanding {
  final String name;

  /// 1-based; teams that can't be told apart share a rank.
  final int rank;

  /// Everyone who picked this team.
  final int joined;

  /// Still active, or in the final.
  final int stillIn;

  /// Average points, the final's included. Late joiners never played a round,
  /// so they don't drag it down.
  final int average;

  const TeamStanding({
    required this.name,
    required this.rank,
    required this.joined,
    required this.stillIn,
    required this.average,
  });
}

/// Teams best first: most players still in, then the best average points.
/// Nobody joined: last. In the host's order when not [byRank]; empty without
/// teams.
List<TeamStanding> teamStandings(RoomState room, {bool byRank = true}) {
  final names = room.teams ?? const <String>[];
  final rows = [
    for (final name in names)
      () {
        final all = room.players.where((p) => p.team == name).toList();
        final played = all.where((p) => !joinedLate(p)).toList();
        final points = played.fold(0, (sum, p) => sum + p.score + p.finalScore);
        return (
          name: name,
          joined: all.length,
          stillIn: all
              .where((p) => p.status != PlayerStatus.eliminated && !p.left)
              .length,
          average: played.isEmpty ? 0 : (points / played.length).round(),
        );
      }(),
  ];
  bool ahead(int a, int b) {
    final (x, y) = (rows[a], rows[b]);
    if (x.stillIn != y.stillIn) return x.stillIn > y.stillIn;
    if (x.average != y.average) return x.average > y.average;
    return x.joined > 0 && y.joined == 0;
  }

  final standings = [
    for (var i = 0; i < rows.length; i++)
      TeamStanding(
        name: rows[i].name,
        rank:
            1 +
            [
              for (var j = 0; j < rows.length; j++)
                if (ahead(j, i)) j,
            ].length,
        joined: rows[i].joined,
        stillIn: rows[i].stillIn,
        average: rows[i].average,
      ),
  ];
  if (!byRank) return standings;
  // By rank, the host's order within a shared rank.
  return [
    for (var rank = 1; rank <= standings.length; rank++)
      ...standings.where((t) => t.rank == rank),
  ];
}

bool _finalistsKnown(RoomState room) =>
    room.players.any((p) => p.status == PlayerStatus.finalist);

/// "3 still in", or "2 in the final" once the finalists are known.
String stillInLabel(RoomState room, int count) =>
    _finalistsKnown(room) ? '$count in the final' : '$count still in';

/// "Kings College: 3 still in · 1st of 4 teams"; null without teams.
String? teamLineFor(RoomState room, PlayerView? me) {
  final standings = teamStandings(room);
  final mine = standings.where((t) => t.name == me?.team).firstOrNull;
  if (mine == null) return null;
  return '${mine.name}: ${stillInLabel(room, mine.stillIn)} · '
      '${ordinal(mine.rank)} of ${standings.length} teams';
}

/// The podium's team result, or null when no team played.
({String title, String detail})? topTeamLine(RoomState room) {
  final top = teamStandings(
    room,
  ).where((t) => t.rank == 1 && t.joined > 0).toList();
  if (top.isEmpty) return null;
  return (
    title: top.length == 1
        ? 'Top team: ${top.single.name}'
        : 'Top teams: ${top.map((t) => t.name).join(' and ')}',
    detail:
        '${stillInLabel(room, top.first.stillIn)}, '
        'averaging ${formatScore(top.first.average)} points',
  );
}
