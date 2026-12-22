/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:quiz_night_client/src/protocol/protocol.dart' as _ibnz9izf;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'elimination_event.dart' as _i044r49r;
import 'elimination_rule.dart' as _ix1rmfwn;
import 'player_view.dart' as _ijz1mobl;
import 'question_view.dart' as _irhyxwad;
import 'room_end_reason.dart' as _i1z47hfo;
import 'room_status.dart' as _ilj1at52;

/// Snapshot pushed to every client in a room.
abstract class RoomState
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomState._({
    required this.code,
    required this.status,
    int? gameNumber,
    required this.round,
    required this.questionsPerRound,
    required this.finalistTarget,
    required this.finalQuestionCount,
    required this.finalQuestionsPlayed,
    required this.eliminationRule,
    required this.wildcardUsed,
    this.teams,
    bool? locked,
    this.sessionEndsAt,
    this.endReason,
    this.hostAwayUntil,
    this.question,
    this.questionStartsAt,
    this.questionEndsAt,
    required this.serverTime,
    required this.players,
    this.lastElimination,
    this.buzzerHolderId,
    bool? secondChanceAvailable,
    this.secondChanceWinnerId,
    this.buzzWinnerId,
    bool? showQuestionOnPhones,
    bool? remote,
    this.projectedSurvivors,
  }) : gameNumber = gameNumber ?? 1,
       locked = locked ?? false,
       secondChanceAvailable = secondChanceAvailable ?? false,
       showQuestionOnPhones = showQuestionOnPhones ?? true,
       remote = remote ?? false;

  factory RoomState({
    required String code,
    required _ilj1at52.RoomStatus status,
    int? gameNumber,
    required int round,
    required int questionsPerRound,
    required int finalistTarget,
    required int finalQuestionCount,
    required int finalQuestionsPlayed,
    required _ix1rmfwn.EliminationRule eliminationRule,
    required bool wildcardUsed,
    List<String>? teams,
    bool? locked,
    DateTime? sessionEndsAt,
    _i1z47hfo.RoomEndReason? endReason,
    DateTime? hostAwayUntil,
    _irhyxwad.QuestionView? question,
    DateTime? questionStartsAt,
    DateTime? questionEndsAt,
    required DateTime serverTime,
    required List<_ijz1mobl.PlayerView> players,
    _i044r49r.EliminationEvent? lastElimination,
    int? buzzerHolderId,
    bool? secondChanceAvailable,
    int? secondChanceWinnerId,
    int? buzzWinnerId,
    bool? showQuestionOnPhones,
    bool? remote,
    int? projectedSurvivors,
  }) = _RoomStateImpl;

  factory RoomState.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomState(
      code: jsonSerialization['code'] as String,
      status: _ilj1at52.RoomStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      gameNumber: jsonSerialization['gameNumber'] as int?,
      round: jsonSerialization['round'] as int,
      questionsPerRound: jsonSerialization['questionsPerRound'] as int,
      finalistTarget: jsonSerialization['finalistTarget'] as int,
      finalQuestionCount: jsonSerialization['finalQuestionCount'] as int,
      finalQuestionsPlayed: jsonSerialization['finalQuestionsPlayed'] as int,
      eliminationRule: _ix1rmfwn.EliminationRule.fromJson(
        (jsonSerialization['eliminationRule'] as String),
      ),
      wildcardUsed: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['wildcardUsed'],
      ),
      teams: jsonSerialization['teams'] == null
          ? null
          : _ibnz9izf.Protocol().deserialize<List<String>>(
              jsonSerialization['teams'],
            ),
      locked: jsonSerialization['locked'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['locked']),
      sessionEndsAt: jsonSerialization['sessionEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionEndsAt'],
            ),
      endReason: jsonSerialization['endReason'] == null
          ? null
          : _i1z47hfo.RoomEndReason.fromJson(
              (jsonSerialization['endReason'] as String),
            ),
      hostAwayUntil: jsonSerialization['hostAwayUntil'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['hostAwayUntil'],
            ),
      question: jsonSerialization['question'] == null
          ? null
          : _ibnz9izf.Protocol().deserialize<_irhyxwad.QuestionView>(
              jsonSerialization['question'],
            ),
      questionStartsAt: jsonSerialization['questionStartsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['questionStartsAt'],
            ),
      questionEndsAt: jsonSerialization['questionEndsAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['questionEndsAt'],
            ),
      serverTime: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['serverTime'],
      ),
      players: _ibnz9izf.Protocol().deserialize<List<_ijz1mobl.PlayerView>>(
        jsonSerialization['players'],
      ),
      lastElimination: jsonSerialization['lastElimination'] == null
          ? null
          : _ibnz9izf.Protocol().deserialize<_i044r49r.EliminationEvent>(
              jsonSerialization['lastElimination'],
            ),
      buzzerHolderId: jsonSerialization['buzzerHolderId'] as int?,
      secondChanceAvailable: jsonSerialization['secondChanceAvailable'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['secondChanceAvailable'],
            ),
      secondChanceWinnerId: jsonSerialization['secondChanceWinnerId'] as int?,
      buzzWinnerId: jsonSerialization['buzzWinnerId'] as int?,
      showQuestionOnPhones: jsonSerialization['showQuestionOnPhones'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['showQuestionOnPhones'],
            ),
      remote: jsonSerialization['remote'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['remote']),
      projectedSurvivors: jsonSerialization['projectedSurvivors'] as int?,
    );
  }

  String code;

  _ilj1at52.RoomStatus status;

  /// Goes up with Play again; clients drop what they kept from the last game.
  int gameNumber;

  int round;

  int questionsPerRound;

  int finalistTarget;

  int finalQuestionCount;

  int finalQuestionsPlayed;

  _ix1rmfwn.EliminationRule eliminationRule;

  bool wildcardUsed;

  /// Team names in the host's order; null without teams.
  List<String>? teams;

  /// Host has closed the room to new players.
  bool locked;

  /// When the 30-minute game ends (server clock); null if not running.
  DateTime? sessionEndsAt;

  /// Why the game ended, once it has.
  _i1z47hfo.RoomEndReason? endReason;

  /// Host disconnected: when the game ends unless they come back (server clock).
  DateTime? hostAwayUntil;

  _irhyxwad.QuestionView? question;

  /// When answers open (after the 3-2-1); null when no question is open.
  DateTime? questionStartsAt;

  DateTime? questionEndsAt;

  DateTime serverTime;

  List<_ijz1mobl.PlayerView> players;

  _i044r49r.EliminationEvent? lastElimination;

  int? buzzerHolderId;

  /// The host can run the Second Chance question now.
  bool secondChanceAvailable;

  /// Who won their way back into the final, once revealed.
  int? secondChanceWinnerId;

  /// Finalist who answered the current final question correctly, if any.
  int? buzzWinnerId;

  /// Whether phones show the question text (host setting).
  bool showQuestionOnPhones;

  /// Remote game: phones run the reveals and the cut themselves.
  bool remote;

  /// Danger line: survivors if the round ended now; null with no round cut.
  int? projectedSurvivors;

  /// Returns a shallow copy of this [RoomState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomState copyWith({
    String? code,
    _ilj1at52.RoomStatus? status,
    int? gameNumber,
    int? round,
    int? questionsPerRound,
    int? finalistTarget,
    int? finalQuestionCount,
    int? finalQuestionsPlayed,
    _ix1rmfwn.EliminationRule? eliminationRule,
    bool? wildcardUsed,
    List<String>? teams,
    bool? locked,
    DateTime? sessionEndsAt,
    _i1z47hfo.RoomEndReason? endReason,
    DateTime? hostAwayUntil,
    _irhyxwad.QuestionView? question,
    DateTime? questionStartsAt,
    DateTime? questionEndsAt,
    DateTime? serverTime,
    List<_ijz1mobl.PlayerView>? players,
    _i044r49r.EliminationEvent? lastElimination,
    int? buzzerHolderId,
    bool? secondChanceAvailable,
    int? secondChanceWinnerId,
    int? buzzWinnerId,
    bool? showQuestionOnPhones,
    bool? remote,
    int? projectedSurvivors,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomState',
      'code': code,
      'status': status.toJson(),
      'gameNumber': gameNumber,
      'round': round,
      'questionsPerRound': questionsPerRound,
      'finalistTarget': finalistTarget,
      'finalQuestionCount': finalQuestionCount,
      'finalQuestionsPlayed': finalQuestionsPlayed,
      'eliminationRule': eliminationRule.toJson(),
      'wildcardUsed': wildcardUsed,
      if (teams != null) 'teams': teams?.toJson(),
      'locked': locked,
      if (sessionEndsAt != null) 'sessionEndsAt': sessionEndsAt?.toJson(),
      if (endReason != null) 'endReason': endReason?.toJson(),
      if (hostAwayUntil != null) 'hostAwayUntil': hostAwayUntil?.toJson(),
      if (question != null) 'question': question?.toJson(),
      if (questionStartsAt != null)
        'questionStartsAt': questionStartsAt?.toJson(),
      if (questionEndsAt != null) 'questionEndsAt': questionEndsAt?.toJson(),
      'serverTime': serverTime.toJson(),
      'players': players.toJson(valueToJson: (v) => v.toJson()),
      if (lastElimination != null) 'lastElimination': lastElimination?.toJson(),
      if (buzzerHolderId != null) 'buzzerHolderId': buzzerHolderId,
      'secondChanceAvailable': secondChanceAvailable,
      if (secondChanceWinnerId != null)
        'secondChanceWinnerId': secondChanceWinnerId,
      if (buzzWinnerId != null) 'buzzWinnerId': buzzWinnerId,
      'showQuestionOnPhones': showQuestionOnPhones,
      'remote': remote,
      if (projectedSurvivors != null) 'projectedSurvivors': projectedSurvivors,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomState',
      'code': code,
      'status': status.toJson(),
      'gameNumber': gameNumber,
      'round': round,
      'questionsPerRound': questionsPerRound,
      'finalistTarget': finalistTarget,
      'finalQuestionCount': finalQuestionCount,
      'finalQuestionsPlayed': finalQuestionsPlayed,
      'eliminationRule': eliminationRule.toJson(),
      'wildcardUsed': wildcardUsed,
      if (teams != null) 'teams': teams?.toJson(),
      'locked': locked,
      if (sessionEndsAt != null) 'sessionEndsAt': sessionEndsAt?.toJson(),
      if (endReason != null) 'endReason': endReason?.toJson(),
      if (hostAwayUntil != null) 'hostAwayUntil': hostAwayUntil?.toJson(),
      if (question != null) 'question': question?.toJsonForProtocol(),
      if (questionStartsAt != null)
        'questionStartsAt': questionStartsAt?.toJson(),
      if (questionEndsAt != null) 'questionEndsAt': questionEndsAt?.toJson(),
      'serverTime': serverTime.toJson(),
      'players': players.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (lastElimination != null)
        'lastElimination': lastElimination?.toJsonForProtocol(),
      if (buzzerHolderId != null) 'buzzerHolderId': buzzerHolderId,
      'secondChanceAvailable': secondChanceAvailable,
      if (secondChanceWinnerId != null)
        'secondChanceWinnerId': secondChanceWinnerId,
      if (buzzWinnerId != null) 'buzzWinnerId': buzzWinnerId,
      'showQuestionOnPhones': showQuestionOnPhones,
      'remote': remote,
      if (projectedSurvivors != null) 'projectedSurvivors': projectedSurvivors,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoomStateImpl extends RoomState {
  _RoomStateImpl({
    required String code,
    required _ilj1at52.RoomStatus status,
    int? gameNumber,
    required int round,
    required int questionsPerRound,
    required int finalistTarget,
    required int finalQuestionCount,
    required int finalQuestionsPlayed,
    required _ix1rmfwn.EliminationRule eliminationRule,
    required bool wildcardUsed,
    List<String>? teams,
    bool? locked,
    DateTime? sessionEndsAt,
    _i1z47hfo.RoomEndReason? endReason,
    DateTime? hostAwayUntil,
    _irhyxwad.QuestionView? question,
    DateTime? questionStartsAt,
    DateTime? questionEndsAt,
    required DateTime serverTime,
    required List<_ijz1mobl.PlayerView> players,
    _i044r49r.EliminationEvent? lastElimination,
    int? buzzerHolderId,
    bool? secondChanceAvailable,
    int? secondChanceWinnerId,
    int? buzzWinnerId,
    bool? showQuestionOnPhones,
    bool? remote,
    int? projectedSurvivors,
  }) : super._(
         code: code,
         status: status,
         gameNumber: gameNumber,
         round: round,
         questionsPerRound: questionsPerRound,
         finalistTarget: finalistTarget,
         finalQuestionCount: finalQuestionCount,
         finalQuestionsPlayed: finalQuestionsPlayed,
         eliminationRule: eliminationRule,
         wildcardUsed: wildcardUsed,
         teams: teams,
         locked: locked,
         sessionEndsAt: sessionEndsAt,
         endReason: endReason,
         hostAwayUntil: hostAwayUntil,
         question: question,
         questionStartsAt: questionStartsAt,
         questionEndsAt: questionEndsAt,
         serverTime: serverTime,
         players: players,
         lastElimination: lastElimination,
         buzzerHolderId: buzzerHolderId,
         secondChanceAvailable: secondChanceAvailable,
         secondChanceWinnerId: secondChanceWinnerId,
         buzzWinnerId: buzzWinnerId,
         showQuestionOnPhones: showQuestionOnPhones,
         remote: remote,
         projectedSurvivors: projectedSurvivors,
       );

  /// Returns a shallow copy of this [RoomState]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomState copyWith({
    String? code,
    _ilj1at52.RoomStatus? status,
    int? gameNumber,
    int? round,
    int? questionsPerRound,
    int? finalistTarget,
    int? finalQuestionCount,
    int? finalQuestionsPlayed,
    _ix1rmfwn.EliminationRule? eliminationRule,
    bool? wildcardUsed,
    Object? teams = _Undefined,
    bool? locked,
    Object? sessionEndsAt = _Undefined,
    Object? endReason = _Undefined,
    Object? hostAwayUntil = _Undefined,
    Object? question = _Undefined,
    Object? questionStartsAt = _Undefined,
    Object? questionEndsAt = _Undefined,
    DateTime? serverTime,
    List<_ijz1mobl.PlayerView>? players,
    Object? lastElimination = _Undefined,
    Object? buzzerHolderId = _Undefined,
    bool? secondChanceAvailable,
    Object? secondChanceWinnerId = _Undefined,
    Object? buzzWinnerId = _Undefined,
    bool? showQuestionOnPhones,
    bool? remote,
    Object? projectedSurvivors = _Undefined,
  }) {
    return RoomState(
      code: code ?? this.code,
      status: status ?? this.status,
      gameNumber: gameNumber ?? this.gameNumber,
      round: round ?? this.round,
      questionsPerRound: questionsPerRound ?? this.questionsPerRound,
      finalistTarget: finalistTarget ?? this.finalistTarget,
      finalQuestionCount: finalQuestionCount ?? this.finalQuestionCount,
      finalQuestionsPlayed: finalQuestionsPlayed ?? this.finalQuestionsPlayed,
      eliminationRule: eliminationRule ?? this.eliminationRule,
      wildcardUsed: wildcardUsed ?? this.wildcardUsed,
      teams: teams is List<String>?
          ? teams
          : this.teams?.map((e0) => e0).toList(),
      locked: locked ?? this.locked,
      sessionEndsAt: sessionEndsAt is DateTime?
          ? sessionEndsAt
          : this.sessionEndsAt,
      endReason: endReason is _i1z47hfo.RoomEndReason?
          ? endReason
          : this.endReason,
      hostAwayUntil: hostAwayUntil is DateTime?
          ? hostAwayUntil
          : this.hostAwayUntil,
      question: question is _irhyxwad.QuestionView?
          ? question
          : this.question?.copyWith(),
      questionStartsAt: questionStartsAt is DateTime?
          ? questionStartsAt
          : this.questionStartsAt,
      questionEndsAt: questionEndsAt is DateTime?
          ? questionEndsAt
          : this.questionEndsAt,
      serverTime: serverTime ?? this.serverTime,
      players: players ?? this.players.map((e0) => e0.copyWith()).toList(),
      lastElimination: lastElimination is _i044r49r.EliminationEvent?
          ? lastElimination
          : this.lastElimination?.copyWith(),
      buzzerHolderId: buzzerHolderId is int?
          ? buzzerHolderId
          : this.buzzerHolderId,
      secondChanceAvailable:
          secondChanceAvailable ?? this.secondChanceAvailable,
      secondChanceWinnerId: secondChanceWinnerId is int?
          ? secondChanceWinnerId
          : this.secondChanceWinnerId,
      buzzWinnerId: buzzWinnerId is int? ? buzzWinnerId : this.buzzWinnerId,
      showQuestionOnPhones: showQuestionOnPhones ?? this.showQuestionOnPhones,
      remote: remote ?? this.remote,
      projectedSurvivors: projectedSurvivors is int?
          ? projectedSurvivors
          : this.projectedSurvivors,
    );
  }
}
