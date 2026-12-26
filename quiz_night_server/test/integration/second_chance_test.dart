import 'package:quiz_night_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'game_flow_test.dart'
    show Game, currentQuestion, playerOf, roomOf, setUpGame, throwsQuiz, wrong;
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the finalists are decided and two are out', (
    sb,
    endpoints,
  ) {
    /// Five players, one round: P0-P2 are finalists, P3 and P4 are out.
    Future<Game> finalistsDecided({RoomConfig? config}) async {
      final g = await setUpGame(sb, endpoints, config: config);
      await endpoints.room.startGame(sb, g.code, g.hostToken);
      final q = await currentQuestion(sb, g.code);
      for (final (i, p) in g.players.indexed) {
        await endpoints.answer.submitAnswer(
          sb,
          p.playerToken,
          q.id!,
          i < 3 ? q.correctIndex : wrong(q),
        );
      }
      await endpoints.room.endRound(sb, g.code, g.hostToken);
      return g;
    }

    Future<RoomState> stateOf(Game g) =>
        endpoints.room.watchRoom(sb, g.code).first;

    Future<Question> start(Game g) async {
      await endpoints.room.startSecondChance(sb, g.code, g.hostToken);
      return currentQuestion(sb, g.code);
    }

    Future<void> answer(Game g, int i, Question q, {required bool right}) =>
        endpoints.answer.submitAnswer(
          sb,
          g.players[i].playerToken,
          q.id!,
          right ? q.correctIndex : wrong(q),
        );

    test('when both answer right then the faster one joins as an extra '
        'finalist, and the final follows', () async {
      final g = await finalistsDecided();
      expect((await stateOf(g)).secondChanceAvailable, isTrue);
      final q = await start(g);

      var s = await stateOf(g);
      expect(s.status, RoomStatus.question);
      expect(s.question!.isSecondChance, isTrue);
      expect(s.question!.correctIndex, isNull);
      expect(s.secondChanceAvailable, isFalse);
      expect(s.projectedSurvivors, isNull);

      await answer(g, 4, q, right: true);
      expect((await stateOf(g)).secondChanceWinnerId, isNull);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await answer(g, 3, q, right: true);

      // Both are in, so it was revealed early.
      s = await stateOf(g);
      expect(s.status, RoomStatus.reveal);
      expect(s.secondChanceWinnerId, g.players[4].playerId);
      expect(s.question!.answerCounts![q.correctIndex], 2);
      expect(
        s.players.where((p) => p.status == PlayerStatus.finalist),
        hasLength(4),
      );
      final back = await playerOf(sb, g.players[4]);
      expect(back.eliminatedInRound, isNull);
      expect(back.score, 0, reason: 'the round score is untouched');

      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      expect((await stateOf(g)).status, RoomStatus.buzzerFinal);
      final fq = await currentQuestion(sb, g.code);
      final buzz = await endpoints.buzzer.buzz(
        sb,
        g.players[4].playerToken,
        fq.id!,
      );
      expect(buzz.gotBuzzer, isTrue);
    });

    test('when the first answer is wrong then the slower right one '
        'wins', () async {
      final g = await finalistsDecided();
      final q = await start(g);
      await answer(g, 3, q, right: false);
      await answer(g, 4, q, right: true);
      expect((await stateOf(g)).secondChanceWinnerId, g.players[4].playerId);
    });

    test('when nobody is right then nobody returns and the final can '
        'start', () async {
      final g = await finalistsDecided();
      final q = await start(g);
      await answer(g, 3, q, right: false);
      await answer(g, 4, q, right: false);
      final s = await stateOf(g);
      expect(s.status, RoomStatus.reveal);
      expect(s.secondChanceWinnerId, isNull);
      expect(
        s.players.where((p) => p.status == PlayerStatus.finalist),
        hasLength(3),
      );
      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      expect((await stateOf(g)).status, RoomStatus.buzzerFinal);
    });

    test('when a finalist or a late joiner answers then they are '
        'refused', () async {
      final g = await finalistsDecided();
      final late = await endpoints.room.joinRoom(sb, g.code, 'Late');
      final q = await start(g);
      await expectLater(
        answer(g, 0, q, right: true),
        throwsQuiz(QuizErrorCode.notAllowed),
      );
      await expectLater(
        endpoints.answer.submitAnswer(
          sb,
          late.playerToken,
          q.id!,
          q.correctIndex,
        ),
        throwsQuiz(QuizErrorCode.notAllowed),
      );
    });

    test('when the fastest leaves before the reveal then the next right '
        'answer wins', () async {
      final g = await finalistsDecided();
      final q = await start(g);
      await answer(g, 3, q, right: true);
      await endpoints.room.leaveRoom(sb, g.code, g.players[3].playerToken);
      await answer(g, 4, q, right: true);
      expect((await stateOf(g)).secondChanceWinnerId, g.players[4].playerId);
    });

    test('when it has been used then it cannot run again', () async {
      final g = await finalistsDecided();
      final q = await start(g);
      await answer(g, 3, q, right: false);
      await answer(g, 4, q, right: false);
      await expectLater(
        endpoints.room.startSecondChance(sb, g.code, g.hostToken),
        throwsQuiz(QuizErrorCode.invalidState),
      );
    });

    test('when everyone knocked out has left then it is not offered', () async {
      final g = await finalistsDecided();
      for (final i in [3, 4]) {
        await endpoints.room.leaveRoom(sb, g.code, g.players[i].playerToken);
      }
      expect((await stateOf(g)).secondChanceAvailable, isFalse);
      await expectLater(
        endpoints.room.startSecondChance(sb, g.code, g.hostToken),
        throwsQuiz(QuizErrorCode.invalidState),
      );
    });

    test('when someone other than the host starts it then they are '
        'refused', () async {
      final g = await finalistsDecided();
      await expectLater(
        endpoints.room.startSecondChance(sb, g.code, 'nope'),
        throwsQuiz(QuizErrorCode.notHost),
      );
    });

    test('when the rule is sudden death then a miss here cuts '
        'nobody', () async {
      final g = await finalistsDecided(
        config: RoomConfig(
          eliminationRule: EliminationRule.suddenDeath,
          questionsPerRound: 1,
          finalistTarget: 3,
          finalQuestionCount: 1,
        ),
      );
      final q = await start(g);
      await endpoints.room.reveal(sb, g.code, g.hostToken);
      final s = await stateOf(g);
      expect(s.question!.id, q.id);
      expect(
        s.players.where((p) => p.status == PlayerStatus.finalist),
        hasLength(3),
      );
    });

    test('when the host plays again then the next game has its own', () async {
      final g = await finalistsDecided();
      final q = await start(g);
      await answer(g, 3, q, right: true);
      await answer(g, 4, q, right: false);
      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      await endpoints.room.reveal(sb, g.code, g.hostToken);
      await endpoints.room.nextQuestion(sb, g.code, g.hostToken);
      await endpoints.room.playAgain(sb, g.code, g.hostToken);
      final room = await roomOf(sb, g.code);
      expect(room.secondChanceUsed, isFalse);
      expect(room.secondChanceWinnerId, isNull);
    });
  });
}
