import 'package:quiz_night_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'game_flow_test.dart' show playerOf, throwsQuiz;
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given a room with teams', (sb, endpoints) {
    Future<CreateRoomResult> create(List<String>? teams) =>
        endpoints.room.createRoom(sb, RoomConfig(teams: teams));

    Future<RoomState> stateOf(String code) =>
        endpoints.room.watchRoom(sb, code).first;

    test('when joining without a team then the teams to pick from come back, '
        'and nobody has joined yet', () async {
      final room = await create([' Kings  College ', 'Queens College', '']);
      await expectLater(
        endpoints.room.joinRoom(sb, room.roomCode, 'Ada'),
        throwsA(
          isA<QuizException>()
              .having((e) => e.code, 'code', QuizErrorCode.teamRequired)
              .having((e) => e.teams, 'teams', [
                'Kings College',
                'Queens College',
              ]),
        ),
      );
      expect((await stateOf(room.roomCode)).players, isEmpty);
    });

    test('when joining with a team then everyone sees who plays for '
        'whom', () async {
      final room = await create(['Kings', 'Queens']);
      await endpoints.room.joinRoom(sb, room.roomCode, 'Ada', team: 'Queens');
      final state = await stateOf(room.roomCode);
      expect(state.teams, ['Kings', 'Queens']);
      expect(state.players.single.team, 'Queens');
    });

    test('when the team is not one of them then it is refused', () async {
      final room = await create(['Kings', 'Queens']);
      await expectLater(
        endpoints.room.joinRoom(sb, room.roomCode, 'Ada', team: 'Hackers'),
        throwsQuiz(QuizErrorCode.teamRequired),
      );
    });

    test('when the nickname is taken then that is said before asking for a '
        'team', () async {
      final room = await create(['Kings', 'Queens']);
      await endpoints.room.joinRoom(sb, room.roomCode, 'Ada', team: 'Kings');
      await expectLater(
        endpoints.room.joinRoom(sb, room.roomCode, 'Ada'),
        throwsQuiz(QuizErrorCode.nicknameTaken),
      );
    });

    test('when the room has no teams then a team is ignored', () async {
      for (final none in [null, <String>[]]) {
        final room = await create(none);
        final ada = await endpoints.room.joinRoom(
          sb,
          room.roomCode,
          'Ada',
          team: 'Kings',
        );
        expect((await playerOf(sb, ada)).team, isNull);
        expect((await stateOf(room.roomCode)).teams, isNull);
      }
    });

    test('when the host plays again then players keep their team', () async {
      final room = await create(['Kings', 'Queens']);
      final code = room.roomCode;
      await endpoints.room.joinRoom(sb, code, 'Ada', team: 'Kings');
      await endpoints.room.joinRoom(sb, code, 'Bo', team: 'Queens');
      await endpoints.room.startGame(sb, code, room.hostToken);
      await endpoints.room.endGame(sb, code, room.hostToken);
      await endpoints.room.playAgain(sb, code, room.hostToken);
      final state = await stateOf(code);
      expect(state.teams, ['Kings', 'Queens']);
      expect(
        {for (final p in state.players) p.nickname: p.team},
        {'Ada': 'Kings', 'Bo': 'Queens'},
      );
    });

    for (final (why, teams) in [
      ('there is only one', ['Kings', ' ']),
      ('there are nine', [for (var i = 1; i <= 9; i++) 'Team $i']),
      ('two are the same', ['Kings', 'KINGS']),
      ('a name is too long', ['Kings', 'K' * 25]),
      ('a name is offensive', ['Kings', 'Sh1t school']),
    ]) {
      test('when $why then the room is not created', () async {
        await expectLater(
          create(teams),
          throwsQuiz(QuizErrorCode.invalidInput),
        );
      });
    }
  });
}
