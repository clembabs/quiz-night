import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/app/quiz_night_app.dart';
import 'package:quiz_night_flutter/data/app_failure.dart';
import 'package:quiz_night_flutter/features/room/cut_reveal/reveal_sequence_cubit.dart';
import 'package:quiz_night_flutter/features/room/host/host_cut.dart';
import 'package:quiz_night_flutter/features/room/host/host_lobby.dart';
import 'package:quiz_night_flutter/features/room/host/host_podium.dart';
import 'package:quiz_night_flutter/features/room/phone/phone_cut.dart';
import 'package:quiz_night_flutter/features/room/phone/phone_placement.dart';
import 'package:quiz_night_flutter/features/room/phone/phone_waiting.dart';
import 'package:quiz_night_flutter/features/room/room_cubit.dart';
import 'package:quiz_night_flutter/features/room/teams/team_board.dart';

import '../fakes/fakes.dart';
import 'harness.dart';

const f = PlayerStatus.finalist;
const out = PlayerStatus.eliminated;

/// The longest names allowed, the worst case on a small phone.
const kings = 'Government College Ibada';
const queens = 'Queens College';
const longName = 'Olúwaṣẹ́gun-the-Great';

void main() {
  setUpAll(registerFallbacks);

  late MockRoomCubit cubit;

  setUp(() {
    cubit = MockRoomCubit();
    when(() => cubit.state).thenReturn(const RoomViewState(seat: hostSeat));
  });

  RoomState room(
    RoomStatus status, {
    PlayerStatus left = PlayerStatus.active,
  }) => roomState(
    status: status,
    round: 1,
    players: [
      player(1, longName, team: kings, status: left, score: 900),
      player(2, 'Bo', team: queens, status: left, score: 800),
      player(3, 'Cy', team: queens, status: out, eliminatedInRound: 1),
    ],
    lastElimination: cut(out: [3], survivors: 2, finalists: left == f),
  ).copyWith(teams: [kings, queens, 'Nobody Yet']);

  group('Given the join form', () {
    late MockLobbyRepository lobby;

    Future<void> pumpJoin(WidgetTester t, {required List<String> teams}) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      lobby = MockLobbyRepository();
      final seats = MockSeatRepository();
      when(() => seats.load()).thenAnswer((_) async => null);
      when(
        () => lobby.joinRoom(any(), any(), team: any(named: 'team')),
      ).thenAnswer((_) async => throw AppFailure.connection);
      when(() => lobby.joinRoom(any(), any())).thenAnswer(
        (_) async => throw AppFailure(
          'Pick your team to join',
          kind: FailureKind.teamRequired,
          teams: teams,
        ),
      );
      await t.pumpWidget(
        QuizNightApp(
          lobby: lobby,
          game: MockGameRepository(),
          seats: seats,
          initialLocation: '/join?code=4821',
        ),
      );
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('join.nickname')), 'Ada');
      await t.ensureVisible(find.byKey(const Key('join.submit')));
      await t.tap(find.byKey(const Key('join.submit')));
      await t.pumpAndSettle();
    }

    testWidgets('when the room has teams then one tap on a team joins for '
        'it', (t) async {
      await pumpJoin(t, teams: [kings, queens]);
      expect(find.text('PICK YOUR TEAM'), findsOneWidget);
      expect(find.byKey(const Key('join.submit')), findsNothing);
      expect(find.byKey(const Key('toast.error')), findsNothing);

      final pick = find.byKey(const Key('join.team.$queens'));
      expect(pick.hitTestable(), findsOneWidget);
      await t.tap(pick);
      await t.pumpAndSettle();
      verify(() => lobby.joinRoom('4821', 'Ada', team: queens)).called(1);
    });

    testWidgets('when there are eight long names on a small phone then '
        'nothing overflows', (t) async {
      await pumpJoin(
        t,
        teams: [for (var i = 1; i <= 8; i++) 'Government College No $i'],
      );
      expect(t.takeException(), isNull);
    });
  });

  group('Given the big screen', () {
    testWidgets('when in the lobby then players are grouped by team, empty '
        'ones too', (t) async {
      await pumpHost(
        t,
        HostLobby(
          room: room(RoomStatus.lobby),
          appUrl: Uri.parse('https://example.com/'),
        ),
        cubit: cubit,
      );
      await t.pump(const Duration(seconds: 1));
      expect(find.text('$kings · 1'), findsOneWidget);
      expect(find.text('$queens · 2'), findsOneWidget);
      expect(find.text('Nobody Yet · 0'), findsOneWidget);
    });

    testWidgets('when the cut plays then the team table waits for the last '
        'name', (t) async {
      await pumpHost(
        t,
        HostCut(
          room: room(RoomStatus.elimination),
          createSequence: fastSequence,
        ),
        cubit: cubit,
      );
      expect(find.byKey(const Key('team.$kings')), findsNothing);
      await t.tap(find.text('Skip'));
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('team.$kings')), findsOneWidget);
      expect(find.byKey(const Key('team.Nobody Yet')), findsNothing);
    });

    testWidgets('when the game is over then the top team is named', (t) async {
      await pumpHost(
        t,
        HostPodium(room: room(RoomStatus.finished, left: f)),
        cubit: cubit,
      );
      await t.pump(const Duration(seconds: 4));
      expect(find.text('TOP TEAM: ${kings.toUpperCase()}'), findsOneWidget);
    });

    testWidgets('when the room has no teams then there is no table', (t) async {
      await pumpHost(
        t,
        TeamBoard(room: room(RoomStatus.reveal).copyWith(teams: null)),
        cubit: cubit,
      );
      expect(find.textContaining('avg'), findsNothing);
    });
  });

  group('Given a small phone', () {
    Future<void> pump(WidgetTester t, Widget child) => pumpScreen(
      t,
      child,
      cubit: cubit,
      size: const Size(360, 560),
    );

    testWidgets('when waiting then it says who they play for', (t) async {
      final r = room(RoomStatus.lobby);
      await pump(t, PhoneWaiting(room: r, me: r.players.first));
      expect(find.text('Playing for $kings'), findsOneWidget);
    });

    for (final (what, id) in [('survived', 1), ('went out', 3)]) {
      testWidgets('when they $what then their team\'s place shows and nothing '
          'overflows', (t) async {
        final r = room(RoomStatus.elimination);
        await pump(
          t,
          PhoneCut(
            room: r.copyWith(
              players: [
                for (final p in r.players)
                  p.copyWith(
                    exitLine:
                        '$longName goes home still thinking about the Ogun '
                        'river, the capital of Kenya and the Mona Lisa.',
                  ),
              ],
            ),
            me: r.players[id - 1],
            createSequence: (n) => RevealSequenceCubit(total: n)..skip(),
          ),
        );
        await t.pump(const Duration(seconds: 2));
        expect(find.byKey(const Key('team.line')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('when the game is over then their team\'s place shows', (
      t,
    ) async {
      final r = room(RoomStatus.finished, left: f);
      await pump(t, PhonePlacement(room: r, me: r.players.last));
      expect(
        find.text('$queens: 1 in the final · 2nd of 3 teams'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  });
}
