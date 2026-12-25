import 'package:quiz_night_server/src/game/question_bank.dart';
import 'package:quiz_night_server/src/game/room_service.dart';
import 'package:quiz_night_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'game_flow_test.dart' show Game, currentQuestion, roomOf, throwsQuiz;
import 'game_flow_test.dart' as flow show setUpGame, wrong;
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given a finished game', (sb, endpoints) {
    /// Plays round 1 (the last two players miss) and then runs out of time.
    Future<Game> finishedGame({RoomConfig? config}) async {
      final g = await flow.setUpGame(sb, endpoints, config: config);
      await endpoints.room.startGame(sb, g.code, g.hostToken);
      final q = await currentQuestion(sb, g.code);
      for (final (i, p) in g.players.indexed) {
        await endpoints.answer.submitAnswer(
          sb,
          p.playerToken,
          q.id!,
          i < 3 ? q.correctIndex : flow.wrong(q),
        );
      }
      await endpoints.room.endRound(sb, g.code, g.hostToken);
      await endpoints.buzzer.backFinalist(
        sb,
        g.players[4].playerToken,
        g.players[0].playerId,
      );
      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      await endpoints.room.reveal(sb, g.code, g.hostToken);
      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      expect((await roomOf(sb, g.code)).status, RoomStatus.finished);
      return g;
    }

    Future<RoomState> stateOf(String code) =>
        endpoints.room.watchRoom(sb, code).first;

    test('when the host plays again then the same players are back in the '
        'lobby with nothing carried over', () async {
      final g = await finishedGame();
      await endpoints.room.playAgain(sb, g.code, g.hostToken);

      final s = await stateOf(g.code);
      expect(s.status, RoomStatus.lobby);
      expect(s.gameNumber, 2);
      expect(s.round, 0);
      expect(s.question, isNull);
      expect(s.lastElimination, isNull);
      expect(s.endReason, isNull);
      expect(s.sessionEndsAt, isNull);
      expect(
        s.players.map((p) => p.id).toSet(),
        g.players.map((p) => p.playerId).toSet(),
      );
      for (final p in s.players) {
        expect(p.status, PlayerStatus.active);
        expect([p.score, p.shadowScore, p.finalScore], [0, 0, 0]);
        expect(p.eliminatedInRound, isNull);
        expect(p.exitLine, isNull);
      }
      final rows = await Player.db.find(sb.build());
      expect(rows.every((p) => p.backedPlayerId == null), isTrue);
    });

    test('when the second game is played then old seats work, the questions '
        'are new and the cut runs again', () async {
      final g = await finishedGame();
      final first = (await Question.db.find(
        sb.build(),
      )).map((q) => q.text).toSet();
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      await endpoints.room.startGame(sb, g.code, g.hostToken);

      final q = await currentQuestion(sb, g.code);
      expect(first, isNot(contains(q.text)));
      expect(q.gameNumber, 2);
      // This time the first two miss, and they are the ones cut.
      for (final (i, p) in g.players.indexed) {
        await endpoints.answer.submitAnswer(
          sb,
          p.playerToken,
          q.id!,
          i < 2 ? flow.wrong(q) : q.correctIndex,
        );
      }
      await endpoints.room.endRound(sb, g.code, g.hostToken);
      final s = await stateOf(g.code);
      expect(s.status, RoomStatus.elimination);
      expect(s.lastElimination!.eliminatedPlayerIds.toSet(), {
        g.players[0].playerId,
        g.players[1].playerId,
      });
    });

    test('when a player had left then they are not in the next game', () async {
      final g = await finishedGame();
      await endpoints.room.leaveRoom(sb, g.code, g.players[2].playerToken);
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      final ids = (await stateOf(g.code)).players.map((p) => p.id);
      expect(ids, hasLength(4));
      expect(ids, isNot(contains(g.players[2].playerId)));
    });

    test('when the host leaves or drops at the podium then players see they '
        'are gone, until the host is back', () async {
      final g = await finishedGame();
      final id = (await roomOf(sb, g.code)).id!;
      await endpoints.room.endGame(sb, g.code, g.hostToken);
      var s = await stateOf(g.code);
      expect(s.hostAwayUntil, isNotNull);
      expect(s.endReason, RoomEndReason.completed);

      await RoomService.hostConnected(sb.build(), id);
      expect((await stateOf(g.code)).hostAwayUntil, isNull);

      expect(await RoomService.hostDisconnected(sb.build(), id), isNull);
      s = await stateOf(g.code);
      expect(s.hostAwayUntil, isNotNull);
      expect(s.endReason, RoomEndReason.completed);
    });

    test('when the room locks on start then new players can join the next '
        'game until it starts', () async {
      final g = await finishedGame(
        config: RoomConfig(
          questionsPerRound: 1,
          finalQuestionCount: 1,
          lockOnStart: true,
        ),
      );
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      await endpoints.room.joinRoom(sb, g.code, 'Newcomer');
      expect((await stateOf(g.code)).players, hasLength(6));
      await endpoints.room.startGame(sb, g.code, g.hostToken);
      expect((await stateOf(g.code)).locked, isTrue);
    });

    test('when Play again is tapped twice then it is one new game', () async {
      final g = await finishedGame();
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      expect((await stateOf(g.code)).gameNumber, 2);
    });

    test('when someone else asks then they are refused', () async {
      final g = await finishedGame();
      await expectLater(
        endpoints.room.playAgain(sb, g.code, 'not-the-host'),
        throwsQuiz(QuizErrorCode.notHost),
      );
    });

    test('when the game is still running then it is refused', () async {
      final g = await flow.setUpGame(sb, endpoints);
      await endpoints.room.startGame(sb, g.code, g.hostToken);
      await expectLater(
        endpoints.room.playAgain(sb, g.code, g.hostToken),
        throwsQuiz(QuizErrorCode.invalidState),
      );
    });

    test('when the lobby closed before any game then there is nothing to '
        'play again', () async {
      final g = await flow.setUpGame(sb, endpoints);
      await endpoints.room.endGame(sb, g.code, g.hostToken);
      await expectLater(
        endpoints.room.playAgain(sb, g.code, g.hostToken),
        throwsQuiz(QuizErrorCode.invalidState),
      );
    });

    test('when every built-in question has been asked then the ones asked '
        'longest ago come back', () async {
      final g = await finishedGame();
      final room = await roomOf(sb, g.code);
      await Question.db.deleteWhere(
        sb.build(),
        where: (t) => t.roomId.equals(room.id!),
      );
      await Question.db.insert(sb.build(), [
        for (final (i, q) in roundQuestions.indexed)
          Question(
            roomId: room.id!,
            orderIndex: i + 1,
            round: 1,
            text: q.text,
            options: q.options,
            correctIndex: q.correctIndex,
            timeLimitSeconds: 20,
          ),
      ]);
      await RoomService.playAgain(sb.build(), g.code, g.hostToken);
      await RoomService.startGame(sb.build(), g.code, g.hostToken);
      final q = await currentQuestion(sb, g.code);
      expect(roundQuestions.take(3).map((b) => b.text), contains(q.text));
    });
  });
}
