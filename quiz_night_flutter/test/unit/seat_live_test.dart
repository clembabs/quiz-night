import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/data/room_repositories.dart';

import '../fakes/fakes.dart';

void main() {
  final now = DateTime.utc(2026);
  RoomState finished({
    int round = 2,
    RoomEndReason reason = RoomEndReason.completed,
    DateTime? awayUntil,
  }) => roomState(
    status: RoomStatus.finished,
    round: round,
    serverTime: now,
  ).copyWith(endReason: reason, hostAwayUntil: awayUntil);

  bool player(RoomState r) => ServerpodRoomRepository.hasGame(playerSeat, r);
  bool host(RoomState r) => ServerpodRoomRepository.hasGame(hostSeat, r);

  group('Given a finished game', () {
    test('when the host is there, or only just dropped, then both seats '
        'are kept for Play again', () {
      for (final r in [
        finished(),
        finished(reason: RoomEndReason.timeUp),
        finished(awayUntil: now.add(const Duration(seconds: 10))),
      ]) {
        expect(player(r), isTrue);
        expect(host(r), isTrue);
      }
    });

    test('when the host is gone then only the host can come back', () {
      for (final r in [
        finished(reason: RoomEndReason.hostLeft),
        finished(reason: RoomEndReason.inactive),
        finished(awayUntil: now),
      ]) {
        expect(player(r), isFalse);
        expect(host(r), isTrue);
      }
    });

    test('when it closed in the lobby then nobody has a game', () {
      final r = finished(round: 0, reason: RoomEndReason.hostLeft);
      expect(player(r), isFalse);
      expect(host(r), isFalse);
    });
  });

  test('Given a running game then the seat is live', () {
    expect(player(roomState(status: RoomStatus.question)), isTrue);
  });
}
