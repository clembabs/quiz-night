import 'package:serverpod/serverpod.dart';

import '../game/room_service.dart';
import '../generated/protocol.dart';
import '../security/guard.dart';

/// Room lifecycle. Host-only methods need the `hostToken`; all rate limited.
class RoomEndpoint extends Endpoint {
  Future<CreateRoomResult> createRoom(Session session, RoomConfig config) {
    Guard.check(session, Limits.createRoom);
    return RoomService.createRoom(session, config);
  }

  /// In a room with teams, joining without a valid [team] throws
  /// `teamRequired` with the names to pick from.
  Future<JoinResult> joinRoom(
    Session session,
    String code,
    String nickname, {
    String? team,
  }) async {
    // Too many wrong codes from this address: stop it guessing room codes.
    Guard.checkFailures(session, Limits.wrongCode);
    Guard.check(session, Limits.joinRoom);
    Guard.check(session, Limits.joinPerRoom, key: 'room:${code.trim()}');
    try {
      return await RoomService.joinRoom(session, code, nickname, team: team);
    } on QuizException catch (e) {
      if (e.code == QuizErrorCode.roomNotFound) {
        Guard.recordFailure(session, Limits.wrongCode);
      }
      rethrow;
    }
  }

  /// Recovers a player's identity after a reload, using their stored token.
  Future<JoinResult> rejoin(Session session, String code, String playerToken) {
    Guard.check(session, Limits.rejoin);
    return RoomService.rejoin(session, code, playerToken);
  }

  /// The player tapped Leave.
  Future<void> leaveRoom(Session session, String code, String playerToken) {
    Guard.check(session, Limits.playerAction, key: playerToken);
    return RoomService.leaveRoom(session, code, playerToken);
  }

  /// The host tapped Stop hosting: the game ends for everyone now.
  Future<void> endGame(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.endGame(session, code, hostToken);
  }

  /// Same room, same players, new game: back to the lobby from the podium.
  Future<void> playAgain(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.playAgain(session, code, hostToken);
  }

  Future<void> startGame(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.startGame(session, code, hostToken);
  }

  Future<void> nextQuestion(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.nextQuestion(session, code, hostToken);
  }

  Future<void> reveal(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.reveal(session, code, hostToken);
  }

  /// Runs the elimination cut for the current round. Safe to call twice.
  Future<void> endRound(Session session, String code, String hostToken) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.endRound(session, code, hostToken);
  }

  /// One question for the knocked-out players, for a place in the final.
  Future<void> startSecondChance(
    Session session,
    String code,
    String hostToken,
  ) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.startSecondChance(session, code, hostToken);
  }

  Future<void> useWildcard(
    Session session,
    String code,
    String hostToken,
    int playerId,
  ) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.useWildcard(session, code, hostToken, playerId);
  }

  /// Locks the room to new players, or unlocks it.
  Future<void> setLocked(
    Session session,
    String code,
    String hostToken,
    bool locked,
  ) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.setLocked(session, code, hostToken, locked);
  }

  /// Removes a player at any point; their answers go with them.
  Future<void> removePlayer(
    Session session,
    String code,
    String hostToken,
    int playerId,
  ) {
    Guard.check(session, Limits.hostAction, key: hostToken);
    return RoomService.removePlayer(session, code, hostToken, playerId);
  }

  /// Live updates; always starts with a full snapshot so reconnects recover.
  Stream<RoomState> watchRoom(Session session, String code) async* {
    Guard.check(session, Limits.watch);
    final release = Guard.openStream(session);
    try {
      yield* RoomService.watchRoom(session, code);
    } finally {
      release();
    }
  }

  /// The host's live updates. Also tells the room whether the host is here:
  /// when this closes, players wait [RoomService.hostGrace] for them.
  Stream<RoomState> watchRoomAsHost(
    Session session,
    String code,
    String hostToken,
  ) async* {
    Guard.check(session, Limits.watch);
    final release = Guard.openStream(session);
    try {
      yield* RoomService.watchRoomAsHost(session, code, hostToken);
    } finally {
      release();
    }
  }
}
