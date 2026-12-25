import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/app_failure.dart';
import '../../data/room_repositories.dart';
import '../../data/seat.dart';
import '../../data/seat_repository.dart';

/// Which field an error belongs to, so the form can show it in place.
enum JoinError {
  missingFields,
  roomNotFound,
  gameStarted,
  roomFull,
  roomLocked,
  nicknameTaken,
  other,
}

class JoinState extends Equatable {
  final bool submitting;
  final String? error;
  final JoinError? errorKind;

  /// The room's teams to pick from; empty until the server asks for one.
  final List<String> teams;

  /// Set once joined; the screen moves into the room.
  final Seat? seat;

  const JoinState({
    this.submitting = false,
    this.error,
    this.errorKind,
    this.teams = const [],
    this.seat,
  });

  @override
  List<Object?> get props => [submitting, error, errorKind, teams, seat];
}

class JoinCubit extends Cubit<JoinState> {
  final LobbyRepository _lobby;
  final SeatRepository _seats;

  JoinCubit(this._lobby, this._seats) : super(const JoinState());

  /// A different room code: its teams, if any, are not these.
  void codeChanged() {
    // A join is on its way: a reset here would allow a second one.
    if (state.submitting) return;
    if (state.teams.isNotEmpty) emit(const JoinState());
  }

  /// Joins; in a room with teams the first try brings back the teams, and
  /// the player's pick is the second.
  Future<void> join(String code, String nickname, {String? team}) async {
    if (state.submitting) return;
    final teams = state.teams;
    final cleanCode = code.trim().toUpperCase();
    final cleanName = nickname.trim();
    if (cleanCode.isEmpty || cleanName.isEmpty) {
      emit(
        JoinState(
          error: 'Enter the room code and a nickname',
          errorKind: JoinError.missingFields,
          teams: teams,
        ),
      );
      return;
    }
    emit(JoinState(submitting: true, teams: teams));
    try {
      final seat = await _lobby.joinRoom(cleanCode, cleanName, team: team);
      await _seats.save(seat);
      emit(JoinState(seat: seat));
    } on AppFailure catch (f) {
      if (f.kind == FailureKind.teamRequired) {
        // Not an error: the next step.
        emit(JoinState(teams: f.teams));
        return;
      }
      emit(
        JoinState(
          error: _messageFor(f),
          errorKind: _kindFor(f),
          teams: teams,
        ),
      );
    }
  }

  static JoinError _kindFor(AppFailure f) => switch (f.kind) {
    FailureKind.roomGone => JoinError.roomNotFound,
    FailureKind.gameStarted => JoinError.gameStarted,
    FailureKind.roomFull => JoinError.roomFull,
    FailureKind.roomLocked => JoinError.roomLocked,
    FailureKind.nicknameTaken => JoinError.nicknameTaken,
    _ => JoinError.other,
  };

  /// The design system's wording for the errors players actually hit.
  static String _messageFor(AppFailure f) => switch (f.kind) {
    FailureKind.roomGone =>
      "This game session doesn't exist. Check the code on the big screen.",
    FailureKind.gameStarted =>
      'This game already started. Ask the host to open a new room.',
    _ => f.message,
  };
}
