import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/core/platform/haptics.dart';
import 'package:quiz_night_flutter/core/platform/screen_wake_lock.dart';
import 'package:quiz_night_flutter/core/platform/sounds.dart';
import 'package:quiz_night_flutter/data/seat.dart';
import 'package:quiz_night_flutter/features/room/cut_reveal/reveal_sequence_cubit.dart';
import 'package:quiz_night_flutter/features/room/host/host_cut.dart';
import 'package:quiz_night_flutter/features/room/host/host_second_chance.dart';
import 'package:quiz_night_flutter/features/room/phone/phone_question.dart';
import 'package:quiz_night_flutter/features/room/phone/phone_second_chance.dart';
import 'package:quiz_night_flutter/features/room/room_cubit.dart';
import 'package:quiz_night_flutter/features/room/room_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../fakes/fakes.dart';
import 'harness.dart';

class _MockWakeLock extends Mock implements ScreenWakeLock {}

const f = PlayerStatus.finalist;
const out = PlayerStatus.eliminated;
const longName = 'Olúwaṣẹ́gun-the-Great';

void main() {
  setUpAll(registerFallbacks);

  late MockRoomCubit cubit;
  final later = DateTime.now().toUtc().add(const Duration(minutes: 5));

  setUp(() {
    cubit = MockRoomCubit();
    when(() => cubit.state).thenReturn(const RoomViewState(seat: hostSeat));
    for (final action in [cubit.startSecondChance, cubit.nextQuestion]) {
      when(action).thenAnswer((_) async {});
    }
    when(() => cubit.backFinalist(any())).thenAnswer((_) async {});
  });

  final ada = player(1, 'Ada', status: f);
  final bo = player(2, 'Bo', status: out, eliminatedInRound: 1);
  final cy = player(3, 'Cy', status: out, eliminatedInRound: 1);

  RoomState asking() => roomState(
    status: RoomStatus.question,
    round: 1,
    players: [ada, bo, cy],
    question: question().copyWith(isSecondChance: true),
    questionEndsAt: later,
  );

  /// Revealed; Bo is back when [won].
  RoomState revealed({bool won = true}) => roomState(
    status: RoomStatus.reveal,
    round: 1,
    players: [
      ada,
      won ? player(2, 'Bo', status: f) : bo,
      cy,
    ],
    question: question(revealed: true).copyWith(isSecondChance: true),
  ).copyWith(secondChanceWinnerId: won ? 2 : null);

  group('Given the finalists on the projector', () {
    Future<void> pumpCut(WidgetTester t, {required bool available}) => pumpHost(
      t,
      HostCut(
        room: roomState(
          status: RoomStatus.elimination,
          round: 1,
          players: [ada, bo, cy],
          lastElimination: cut(out: [3, 2], survivors: 1, finalists: true),
        ).copyWith(secondChanceAvailable: available),
        createSequence: (n) => RevealSequenceCubit(total: n)..skip(),
      ),
      cubit: cubit,
    );

    testWidgets('when a Second Chance is possible then the host can run it or '
        'skip to the final', (t) async {
      await pumpCut(t, available: true);
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.byKey(const Key('host.secondChance')));
      verify(() => cubit.startSecondChance()).called(1);
      await t.tap(find.text('Skip to the final'));
      verify(() => cubit.nextQuestion()).called(1);
    });

    testWidgets('when it is not then the final is the only step', (t) async {
      await pumpCut(t, available: false);
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('host.secondChance')), findsNothing);
      expect(find.text('START THE FINAL'), findsOneWidget);
    });
  });

  group('Given the reveal on the projector', () {
    testWidgets('when someone won then their name shows with a fanfare, and '
        'the final is next', (t) async {
      final sounds = RecordingSounds();
      await pumpHost(
        t,
        HostSecondChance(room: revealed()),
        cubit: cubit,
        sounds: sounds,
      );
      await t.pump(const Duration(seconds: 1));
      expect(find.text('BO IS BACK!'), findsOneWidget);
      expect(find.text('Answer: Paris'), findsOneWidget);
      expect(find.textContaining('now has 2 players'), findsOneWidget);
      expect(sounds.played, [SoundCue.fanfare]);
      await t.tap(find.text('START THE FINAL'));
      verify(() => cubit.nextQuestion()).called(1);
    });

    testWidgets('when nobody was right then it says so, quietly', (t) async {
      final sounds = RecordingSounds();
      await pumpHost(
        t,
        HostSecondChance(room: revealed(won: false)),
        cubit: cubit,
        sounds: sounds,
      );
      expect(find.text('NOBODY MADE IT BACK'), findsOneWidget);
      expect(sounds.played, isEmpty);
    });
  });

  group('Given a phone', () {
    /// The real room screen, so the right view is picked for each player.
    Future<RecordingHaptics> pumpRoom(
      WidgetTester t,
      RoomState room,
      int playerId, {
      Size size = const Size(360, 780),
    }) async {
      // A fresh screen each time, so a changed state is picked up.
      await t.pumpWidget(const SizedBox());
      final haptics = RecordingHaptics();
      final wakeLock = _MockWakeLock();
      when(wakeLock.keepOn).thenAnswer((_) async {});
      when(wakeLock.release).thenAnswer((_) async {});
      when(() => cubit.state).thenReturn(
        RoomViewState(
          seat: Seat(
            role: SeatRole.player,
            code: 'ABCD',
            token: 't$playerId',
            playerId: playerId,
          ),
          room: room,
          connection: ConnectionStatus.connected,
        ),
      );
      await pumpScreen(
        t,
        RepositoryProvider<ScreenWakeLock>.value(
          value: wakeLock,
          child: const RoomScreen(),
        ),
        cubit: cubit,
        haptics: haptics,
        size: size,
      );
      await t.pump(const Duration(seconds: 1));
      return haptics;
    }

    testWidgets('when knocked out then they get the question to '
        'answer', (t) async {
      await pumpRoom(t, asking(), 2);
      expect(find.byType(PhoneQuestion), findsOneWidget);
      expect(
        find.text('Fastest right answer joins the final!'),
        findsOneWidget,
      );
    });

    testWidgets('when a finalist then they watch, with no buttons', (t) async {
      await pumpRoom(t, asking(), 1);
      expect(find.byKey(const Key('secondChance.watch')), findsOneWidget);
      expect(find.textContaining('Your place is safe'), findsOneWidget);
      expect(find.text('0/2 answered'), findsOneWidget);
      expect(find.byKey(const Key('answer.0')), findsNothing);
    });

    testWidgets('when they won then they are back, with a '
        'celebration', (t) async {
      final haptics = await pumpRoom(t, revealed(), 2);
      expect(find.text("YOU'RE BACK\nIN THE FINAL"), findsOneWidget);
      expect(haptics.played, [HapticToken.celebrate]);
      expect(find.byKey(const Key('back.1')), findsNothing);
    });

    testWidgets('when someone else won then they can back any finalist, the '
        'new one too', (t) async {
      await pumpRoom(t, revealed(), 3);
      expect(find.text('BO IS BACK!'), findsOneWidget);
      expect(find.text('The answer was Paris.'), findsOneWidget);
      await t.tap(find.byKey(const Key('back.2')));
      verify(() => cubit.backFinalist(2)).called(1);
    });

    testWidgets('when names are long and the phone is small then nothing '
        'overflows', (t) async {
      final many = [
        for (var i = 1; i <= 7; i++) player(i, '$longName $i', status: f),
        player(9, longName, status: out, eliminatedInRound: 1),
      ];
      const small = Size(360, 640);
      await pumpRoom(t, asking().copyWith(players: many), 1, size: small);
      expect(t.takeException(), isNull);
      await pumpRoom(t, asking().copyWith(players: many), 9, size: small);
      expect(t.takeException(), isNull);
      await pumpRoom(t, revealed().copyWith(players: many), 9, size: small);
      expect(t.takeException(), isNull);
      expect(find.byType(PhoneSecondChanceResult), findsOneWidget);
    });
  });
}
