import 'package:quiz_night_client/quiz_night_client.dart';

import 'app_failure.dart';
import 'seat.dart';

/// Getting into a room: creating one, joining, or proving an old seat.
abstract interface class LobbyRepository {
  /// Creates a room and returns the host's seat.
  Future<Seat> createRoom(RoomConfig config);

  /// Joins a room and returns the player's seat. A room with teams fails
  /// with [FailureKind.teamRequired] until [team] is one of them.
  Future<Seat> joinRoom(String code, String nickname, {String? team});

  /// Whether a saved seat still has a game: running, or finished and open to
  /// Play again. Offline counts as live.
  Future<bool> isSeatLive(Seat seat);
}

/// Playing in a room: the live state stream and actions.
abstract interface class GameRepository {
  /// Live room state. The first event is always a full snapshot. With the
  /// [hostToken], the server also counts the host as present while it's open.
  Stream<RoomState> watchRoom(String code, {String? hostToken});

  /// The host tapped Stop hosting: the game ends for everyone. Once it is
  /// finished, this only tells players the host is gone.
  Future<void> endGame(Seat host);

  // Host actions; [host] must be the host's seat.
  Future<void> startGame(Seat host);

  /// From the podium back to the lobby, with the same players and code.
  Future<void> playAgain(Seat host);
  Future<void> nextQuestion(Seat host);
  Future<void> reveal(Seat host);

  /// Runs the elimination cut. Safe to call twice.
  Future<void> endRound(Seat host);

  /// Asks the knocked-out players one question for a place in the final.
  Future<void> startSecondChance(Seat host);

  /// Rescues one eliminated player; once per game, before the final.
  Future<void> useWildcard(Seat host, int playerId);

  /// Removes a player at any point; their answers go with them.
  Future<void> removePlayer(Seat host, int playerId);

  /// Stops (or allows again) new players joining.
  Future<void> setLocked(Seat host, bool locked);

  /// The player tapped Leave; the game stops waiting for their answers.
  Future<void> leaveRoom(Seat player);

  /// Answers [questionId]; eliminated players' answers are shadow only.
  Future<void> submitAnswer(Seat player, int questionId, int choiceIndex);

  /// A spectator picks the finalist they think will win.
  Future<void> backFinalist(Seat spectator, int finalistId);

  /// A finalist tries to claim the buzzer; the server decides who was first.
  Future<BuzzResult> buzz(Seat finalist, int questionId);

  /// The buzzer holder answers. Returns whether it was correct.
  Future<bool> submitBuzzAnswer(Seat finalist, int questionId, int choiceIndex);
}

/// Both repositories over the generated Serverpod [Client].
class ServerpodRoomRepository implements LobbyRepository, GameRepository {
  final Client _client;

  ServerpodRoomRepository(this._client);

  @override
  Future<Seat> createRoom(RoomConfig config) => _guard(() async {
    final r = await _client.room.createRoom(config);
    return Seat(role: SeatRole.host, code: r.roomCode, token: r.hostToken);
  });

  @override
  Future<Seat> joinRoom(
    String code,
    String nickname, {
    String? team,
  }) => _guard(() async {
    final JoinResult r;
    try {
      r = await _client.room.joinRoom(code, nickname, team: team);
    } on QuizException catch (e) {
      // Joining is the one call where "invalid state" means "too late".
      if (e.code == QuizErrorCode.invalidState) {
        throw AppFailure(e.message, kind: FailureKind.gameStarted);
      }
      rethrow;
    }
    return Seat(
      role: SeatRole.player,
      code: r.roomCode,
      token: r.playerToken,
      playerId: r.playerId,
    );
  });

  /// How long to wait for the server before assuming we are offline.
  static const seatCheckTimeout = Duration(seconds: 5);

  /// Whether [seat] still has a game in [room]. A finished one can be played
  /// again, but for a player only while its host may still be there.
  static bool hasGame(Seat seat, RoomState room) {
    if (room.status != RoomStatus.finished) return true;
    // Closed before its first round: nothing to play again.
    if (room.round == 0) return false;
    if (seat.isHost) return true;
    final awayUntil = room.hostAwayUntil;
    return room.endReason != RoomEndReason.hostLeft &&
        room.endReason != RoomEndReason.inactive &&
        (awayUntil == null || room.serverTime.isBefore(awayUntil));
  }

  @override
  Future<bool> isSeatLive(Seat seat) async {
    try {
      if (!seat.isHost) await _client.room.rejoin(seat.code, seat.token);
      final snapshot = await _client.room
          .watchRoom(seat.code)
          .first
          .timeout(seatCheckTimeout);
      return hasGame(seat, snapshot);
    } on QuizException {
      // Room gone or token unknown: the seat is dead.
      return false;
    } catch (_) {
      return true;
    }
  }

  @override
  Stream<RoomState> watchRoom(String code, {String? hostToken}) =>
      (hostToken == null
              ? _client.room.watchRoom(code)
              : _client.room.watchRoomAsHost(code, hostToken))
          .handleError(
            (Object e) => throw toFailure(e),
          );

  @override
  Future<void> endGame(Seat host) =>
      _guard(() => _client.room.endGame(host.code, host.token));

  @override
  Future<void> startGame(Seat host) =>
      _guard(() => _client.room.startGame(host.code, host.token));

  @override
  Future<void> playAgain(Seat host) =>
      _guard(() => _client.room.playAgain(host.code, host.token));

  @override
  Future<void> nextQuestion(Seat host) =>
      _guard(() => _client.room.nextQuestion(host.code, host.token));

  @override
  Future<void> reveal(Seat host) =>
      _guard(() => _client.room.reveal(host.code, host.token));

  @override
  Future<void> endRound(Seat host) =>
      _guard(() => _client.room.endRound(host.code, host.token));

  @override
  Future<void> startSecondChance(Seat host) =>
      _guard(() => _client.room.startSecondChance(host.code, host.token));

  @override
  Future<void> useWildcard(Seat host, int playerId) => _guard(
    () => _client.room.useWildcard(host.code, host.token, playerId),
  );

  @override
  Future<void> setLocked(Seat host, bool locked) => _guard(
    () => _client.room.setLocked(host.code, host.token, locked),
  );

  @override
  Future<void> leaveRoom(Seat player) =>
      _guard(() => _client.room.leaveRoom(player.code, player.token));

  @override
  Future<void> removePlayer(Seat host, int playerId) => _guard(
    () => _client.room.removePlayer(host.code, host.token, playerId),
  );

  @override
  Future<BuzzResult> buzz(Seat finalist, int questionId) =>
      _guard(() => _client.buzzer.buzz(finalist.token, questionId));

  @override
  Future<bool> submitBuzzAnswer(
    Seat finalist,
    int questionId,
    int choiceIndex,
  ) => _guard(
    () => _client.buzzer.submitBuzzAnswer(
      finalist.token,
      questionId,
      choiceIndex,
    ),
  );

  @override
  Future<void> backFinalist(Seat spectator, int finalistId) => _guard(
    () => _client.buzzer.backFinalist(spectator.token, finalistId),
  );

  @override
  Future<void> submitAnswer(Seat player, int questionId, int choiceIndex) =>
      _guard(
        () =>
            _client.answer.submitAnswer(player.token, questionId, choiceIndex),
      );

  static Future<T> _guard<T>(Future<T> Function() call) =>
      guardServerCall(call);

  /// Maps transport errors to [AppFailure].
  static AppFailure toFailure(Object e) {
    if (e is AppFailure) return e;
    if (e is QuizException) {
      return AppFailure(
        e.message,
        kind: _kindOf(e.code),
        teams: e.teams ?? const [],
      );
    }
    return AppFailure.connection;
  }

  static FailureKind _kindOf(QuizErrorCode code) => switch (code) {
    QuizErrorCode.roomNotFound => FailureKind.roomGone,
    QuizErrorCode.alreadyAnswered => FailureKind.alreadyAnswered,
    QuizErrorCode.tooLate => FailureKind.tooLate,
    QuizErrorCode.nicknameTaken => FailureKind.nicknameTaken,
    QuizErrorCode.roomFull => FailureKind.roomFull,
    QuizErrorCode.roomLocked => FailureKind.roomLocked,
    QuizErrorCode.teamRequired => FailureKind.teamRequired,
    _ => FailureKind.other,
  };
}

/// Runs a server call; errors become [AppFailure]s with its message.
Future<T> guardServerCall<T>(Future<T> Function() call) async {
  try {
    return await call();
  } catch (e) {
    throw ServerpodRoomRepository.toFailure(e);
  }
}
