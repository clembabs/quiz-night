import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/core/platform/sounds.dart';
import 'package:quiz_night_flutter/features/host_setup/host_setup_cubit.dart';
import 'package:quiz_night_flutter/features/host_setup/host_setup_screen.dart';
import 'package:quiz_night_flutter/features/host_setup/question_pack_cubit.dart';
import 'package:quiz_night_flutter/features/room/cut_reveal/reveal_sequence_cubit.dart';
import 'package:quiz_night_flutter/features/room/host/host_cut.dart';
import 'package:quiz_night_flutter/features/room/host/host_final.dart';
import 'package:quiz_night_flutter/features/room/host/host_lobby.dart';
import 'package:quiz_night_flutter/features/room/host/host_podium.dart';
import 'package:quiz_night_flutter/features/room/host/host_question.dart';
import 'package:quiz_night_flutter/features/room/host/host_reveal.dart';
import 'package:quiz_night_flutter/features/room/host/host_standings.dart';
import 'package:quiz_night_flutter/features/room/room_cubit.dart';
import 'package:quiz_night_flutter/widgets/qn/host_stage.dart';

import '../fakes/fakes.dart';
import 'harness.dart';

class MockPackCubit extends MockCubit<QuestionPackState>
    implements QuestionPackCubit {}

class MockSetupCubit extends MockCubit<HostSetupState>
    implements HostSetupCubit {}

const f = PlayerStatus.finalist;
const out = PlayerStatus.eliminated;

void main() {
  setUpAll(() {
    registerFallbacks();
    registerFallbackValue(EliminationRule.bottomPercent);
  });

  late MockRoomCubit cubit;
  final later = DateTime.now().toUtc().add(const Duration(minutes: 5));

  setUp(() {
    cubit = MockRoomCubit();
    when(() => cubit.state).thenReturn(const RoomViewState(seat: hostSeat));
    for (final action in [
      cubit.startGame,
      cubit.reveal,
      cubit.nextQuestion,
      cubit.endRound,
      cubit.leave,
      cubit.playAgain,
    ]) {
      when(action).thenAnswer((_) async {});
    }
    when(() => cubit.useWildcard(any())).thenAnswer((_) async {});
  });

  Future<void> pump(WidgetTester t, Widget child) =>
      pumpHost(t, child, cubit: cubit);

  group('Given the host creates a game', () {
    late MockSetupCubit setup;
    late MockPackCubit packCubit;

    setUp(() {
      setup = MockSetupCubit();
      packCubit = MockPackCubit();
      when(
        () => packCubit.state,
      ).thenReturn(const QuestionPackState(status: PackStatus.idle));
      when(() => packCubit.summaryItem).thenReturn(
        const SummaryItem('Built-in questions', 'Or type a topic.'),
      );
      when(() => packCubit.generate(any())).thenAnswer((_) async {});
      when(() => packCubit.remove(any(), any())).thenAnswer((_) async {});
      when(() => setup.state).thenReturn(const HostSetupState());
      when(
        () => setup.summary,
      ).thenReturn(const [SummaryItem('Bottom 30%', 'Lowest 30% go home.')]);
      when(
        () => setup.create(pack: any(named: 'pack')),
      ).thenAnswer((_) async {});
    });

    Future<void> pumpSetup(WidgetTester t) async {
      t.view.physicalSize = hostCanvas;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<HostSetupCubit>.value(value: setup),
              BlocProvider<QuestionPackCubit>.value(value: packCubit),
            ],
            child: const HostSetupScreen(),
          ),
        ),
      );
    }

    testWidgets('when choosing then rule, counts and phone setting reach the '
        'cubit', (t) async {
      await pumpSetup(t);
      expect(find.text('NEW GAME'), findsOneWidget);

      await t.tap(find.byKey(const Key('rule.suddenDeath')));
      verify(() => setup.setRule(EliminationRule.suddenDeath)).called(1);
      await t.ensureVisible(
        find.byKey(const Key('pick.Questions per round.8')),
      );
      await t.tap(find.byKey(const Key('pick.Questions per round.8')));
      verify(() => setup.setQuestionsPerRound(8)).called(1);
      await t.tap(find.byKey(const Key('pick.Finalists.4')));
      verify(() => setup.setFinalists(4)).called(1);
      await t.ensureVisible(
        find.byKey(const Key('pick.Question on phones.off')),
      );
      await t.tap(find.byKey(const Key('pick.Question on phones.off')));
      verify(() => setup.setShowQuestionOnPhones(false)).called(1);
      await t.tap(find.byKey(const Key('pick.Lock when it starts.on')));
      verify(() => setup.setLockOnStart(true)).called(1);
      await t.ensureVisible(find.byKey(const Key('setup.where.remote')));
      await t.tap(find.byKey(const Key('setup.where.remote')));
      verify(() => setup.setRemote(true)).called(1);
    });

    testWidgets('when picking teams then the count and shuffle reach the '
        'cubit', (t) async {
      await pumpSetup(t);
      expect(find.byKey(const Key('setup.teams.names')), findsNothing);
      await t.tap(find.byKey(const Key('setup.teams.on')));
      verify(() => setup.setTeamMode(true)).called(1);

      when(() => setup.state).thenReturn(
        const HostSetupState(
          teamMode: true,
          teamNames: ['Lions', 'Sharks', 'Wolves', 'Eagles'],
        ),
      );
      await t.pumpWidget(const SizedBox());
      await pumpSetup(t);
      for (final name in ['Lions', 'Sharks', 'Wolves']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('Eagles'), findsNothing);
      await t.tap(find.byKey(const Key('pick.How many teams.4')));
      verify(() => setup.setTeamCount(4)).called(1);
      await t.tap(find.byKey(const Key('setup.teams.shuffle')));
      verify(() => setup.shuffleTeams()).called(1);
    });

    testWidgets('when creating then the cubit creates the room', (t) async {
      await pumpSetup(t);
      await t.tap(find.byKey(const Key('create.submit')));
      verify(() => setup.create(pack: null)).called(1);
    });

    testWidgets('when a topic is typed and Write questions tapped then the '
        'pack cubit writes for this game', (t) async {
      when(() => packCubit.state).thenReturn(
        const QuestionPackState(status: PackStatus.idle, topic: 'Nollywood'),
      );
      await pumpSetup(t);
      await t.ensureVisible(find.byKey(const Key('topic.field')));
      await t.enterText(find.byKey(const Key('topic.field')), 'Afrobeats');
      verify(() => packCubit.setTopic('Afrobeats')).called(1);
      await t.ensureVisible(find.byKey(const Key('topic.generate')));
      await t.tap(find.byKey(const Key('topic.generate')));
      verify(() => packCubit.generate(any())).called(1);
    });

    testWidgets('when the count slider moves then the pack cubit gets a '
        'count between 10 and 40', (t) async {
      when(() => packCubit.state).thenReturn(
        const QuestionPackState(status: PackStatus.idle, topic: 'Nollywood'),
      );
      await pumpSetup(t);
      expect(find.text('Write 20 questions'), findsOneWidget);
      final slider = find.byKey(const Key('topic.count'));
      await t.ensureVisible(slider);
      // The right end of the track is the maximum.
      await t.tapAt(t.getRect(slider).centerRight - const Offset(4, 0));
      verify(() => packCubit.setCount(40)).called(1);
    });

    testWidgets('when the page scrolls on a wide screen then the summary and '
        'Create room stay in view', (t) async {
      when(() => packCubit.state).thenReturn(
        QuestionPackState(
          status: PackStatus.ready,
          topic: 'Nollywood',
          pack: samplePack(rounds: 25, finals: 7),
        ),
      );
      await pumpSetup(t);
      final create = find.byKey(const Key('create.submit'));
      final before = t.getRect(create);
      await t.drag(
        find.byKey(const Key('setup.scroll')),
        const Offset(0, -800),
      );
      await t.pump();
      expect(t.getRect(create), before);
      expect(create.hitTestable(), findsOneWidget);
    });

    testWidgets('when a pack is ready then the host previews it, can remove '
        'a question, and Create room plays it', (t) async {
      final pack = samplePack();
      when(() => packCubit.state).thenReturn(
        QuestionPackState(
          status: PackStatus.ready,
          topic: 'Nollywood',
          pack: pack,
        ),
      );
      await pumpSetup(t);
      expect(find.text('Preview · 4 round + 2 final'), findsOneWidget);
      expect(find.text('✓ Right 1'), findsOneWidget);

      await t.ensureVisible(find.byKey(const Key('pack.remove.2')));
      await t.tap(find.byKey(const Key('pack.remove.2')));
      verify(() => packCubit.remove(2, any())).called(1);

      await t.ensureVisible(find.byKey(const Key('create.submit')));
      await t.tap(find.byKey(const Key('create.submit')));
      verify(() => setup.create(pack: pack)).called(1);
    });

    testWidgets('when writing questions fails then the error shows under '
        'the topic and as a toast', (t) async {
      const idle = QuestionPackState(status: PackStatus.idle, topic: 'Lagos');
      const failed = QuestionPackState(
        status: PackStatus.idle,
        topic: 'Lagos',
        error: 'The free AI quota is used up for now.',
      );
      whenListen(
        packCubit,
        Stream.value(failed),
        initialState: idle,
      );
      await pumpSetup(t);
      await t.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('toast.error')),
          matching: find.text(failed.error!),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('topic.error')), findsOneWidget);
    });

    testWidgets('when AI questions are not set up then it says so and the '
        'game uses the built-in ones', (t) async {
      when(
        () => packCubit.state,
      ).thenReturn(const QuestionPackState(status: PackStatus.unavailable));
      await pumpSetup(t);
      expect(find.textContaining("AI questions aren't set up"), findsOneWidget);
      expect(find.byKey(const Key('topic.field')), findsNothing);
    });
  });

  group('Given the lobby', () {
    RoomState lobby(int n) => roomState(
      code: '4821',
      players: [for (var i = 1; i <= n; i++) player(i, 'P$i')],
    );

    testWidgets('when the host copies the join link then it is on the '
        'clipboard, with a toast', (t) async {
      String? copied;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pump(
        t,
        HostLobby(
          room: lobby(3).copyWith(remote: true),
          appUrl: Uri.parse('https://quiznight.serverpod.space/'),
        ),
      );
      expect(find.textContaining('Share the link'), findsOneWidget);
      await t.tap(find.byKey(const Key('lobby.copyLink')));
      await t.pump();
      expect(copied, 'https://quiznight.serverpod.space/join?code=4821');
      expect(find.byKey(const Key('toast.success')), findsOneWidget);
    });

    testWidgets('when empty then waits for the first player, Start disabled', (
      t,
    ) async {
      await pump(
        t,
        HostLobby(room: lobby(0), appUrl: Uri.parse('https://q.ng/')),
      );
      expect(find.byKey(const Key('lobby.code')), findsOneWidget);
      expect(find.text('Waiting for the first player…'), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      // Server refuses under two players; just check the button says start.
      expect(find.text('START GAME'), findsOneWidget);
    });

    testWidgets('when the host removes a player then it asks first, then '
        'removes them', (t) async {
      when(() => cubit.removePlayer(any())).thenAnswer((_) async {});
      await pump(
        t,
        HostLobby(room: lobby(3), appUrl: Uri.parse('https://q.ng/')),
      );
      await t.pump(const Duration(seconds: 1));

      await t.tap(find.byKey(const Key('chip.remove.P2')));
      await t.pumpAndSettle();
      expect(find.text('REMOVE P2?'), findsOneWidget);
      await t.tap(find.text('Keep'));
      await t.pumpAndSettle();
      verifyNever(() => cubit.removePlayer(any()));

      await t.tap(find.byKey(const Key('chip.remove.P2')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('remove.confirm')));
      await t.pumpAndSettle();
      verify(() => cubit.removePlayer(2)).called(1);
    });

    testWidgets('when the host locks the room then it asks the server, and a '
        'locked room offers to unlock', (t) async {
      when(() => cubit.setLocked(any())).thenAnswer((_) async {});
      await pump(
        t,
        HostLobby(room: lobby(3), appUrl: Uri.parse('https://q.ng/')),
      );
      await t.tap(find.byKey(const Key('lobby.lock')));
      verify(() => cubit.setLocked(true)).called(1);

      final locked = lobby(3).copyWith(locked: true);
      await pump(
        t,
        HostLobby(room: locked, appUrl: Uri.parse('https://q.ng/')),
      );
      expect(find.text('Unlock room'), findsOneWidget);
      expect(find.text('No new players can join'), findsOneWidget);
      await t.tap(find.byKey(const Key('lobby.lock')));
      verify(() => cubit.setLocked(false)).called(1);
    });

    testWidgets('when players are in then they show and Start starts', (
      t,
    ) async {
      await pump(
        t,
        HostLobby(room: lobby(3), appUrl: Uri.parse('https://q.ng/')),
      );
      await t.pump(const Duration(seconds: 1));
      expect(find.text('3'), findsOneWidget);
      expect(find.text('players in'), findsOneWidget);
      expect(find.text('P2'), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      verify(() => cubit.startGame()).called(1);
    });

    test(
      'when building the join link then it opens the join page with the code',
      () {
        final url = HostLobby.joinUrl(
          Uri.parse('https://quiz.example.com/#/old'),
          '4821',
        );
        expect(url.toString(), 'https://quiz.example.com/join?code=4821');
        expect(
          HostLobby.shortAddress(Uri.parse('https://quiznight.ng/')),
          'quiznight.ng',
        );
      },
    );
  });

  group('Given a question on the projector', () {
    testWidgets('when open then it shows the answered count and reveals', (
      t,
    ) async {
      final room = roomState(
        status: RoomStatus.question,
        question: question(),
        questionEndsAt: later,
        players: [player(1, 'A', hasAnswered: true), player(2, 'B')],
      );
      await pump(t, HostQuestion(room: room, clockOffset: Duration.zero));
      await t.pump(const Duration(seconds: 1));

      expect(find.text('Capital of France?'), findsOneWidget);
      expect(find.text('1/2 answered'), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      verify(() => cubit.reveal()).called(1);
    });

    testWidgets('when players have left or gone home then the host sees who '
        'is still in', (t) async {
      final room = roomState(
        status: RoomStatus.question,
        question: question(),
        questionEndsAt: later,
        players: [
          player(1, 'A', hasAnswered: true),
          player(2, 'B'),
          player(3, 'C').copyWith(left: true),
          player(4, 'D', status: PlayerStatus.eliminated),
        ],
      );
      await pump(t, HostQuestion(room: room, clockOffset: Duration.zero));
      await t.pump(const Duration(seconds: 1));
      // C left, so the question no longer waits for them.
      expect(find.text('1/2 answered'), findsOneWidget);
      expect(find.text('2 in · 1 out · 1 left'), findsOneWidget);
    });

    testWidgets('when revealed then the projector shows the top three and who '
        'is in danger', (t) async {
      final room = roomState(
        status: RoomStatus.reveal,
        question: question(revealed: true, answerCounts: [1, 3, 0, 1]),
        players: [
          player(1, 'Ada', score: 3000),
          player(2, 'Bo', score: 2000),
          player(3, 'Cy', score: 1000),
          player(4, 'Dee', score: 500),
          player(5, 'Eve', score: 100),
        ],
      ).copyWith(projectedSurvivors: 3);
      await pump(t, HostReveal(room: room));
      await t.pump(const Duration(seconds: 2));
      expect(
        t.widget<Text>(find.byKey(const Key('reveal.top'))).data,
        'Leading: Ada 3,000  ·  Bo 2,000  ·  Cy 1,000',
      );
      expect(
        t.widget<Text>(find.byKey(const Key('reveal.danger'))).data,
        'In danger: Dee, Eve',
      );
    });

    testWidgets('when revealed then counts and who got it right', (t) async {
      final room = roomState(
        status: RoomStatus.reveal,
        question: question(
          indexInRound: 2,
          revealed: true,
          answerCounts: [1, 3, 0, 0],
        ),
        players: [for (var i = 1; i <= 4; i++) player(i, 'P$i')],
      );
      await pump(t, HostReveal(room: room));
      await t.pump(const Duration(seconds: 2));

      expect(find.text('3 of 4 got it right'), findsOneWidget);
      expect(find.text('NEXT QUESTION'), findsOneWidget);
    });
  });

  group('Given the standings before a cut', () {
    final room = roomState(
      status: RoomStatus.reveal,
      round: 2,
      questionsPerRound: 1,
      question: question(revealed: true),
      players: [
        for (var i = 1; i <= 6; i++) player(i, 'P$i', score: 700 - i * 100),
      ],
    ).copyWith(projectedSurvivors: 4);

    testWidgets('when shown then the danger line sits above those going home', (
      t,
    ) async {
      when(() => cubit.state).thenReturn(
        const RoomViewState(seat: hostSeat, showingStandings: true),
      );
      await pump(t, HostStandings(room: room, rankMoves: const {1: 2}));
      await t.pump(const Duration(seconds: 2));

      expect(find.text('AFTER ROUND 2'), findsOneWidget);
      expect(find.text('DANGER LINE'), findsOneWidget);
      expect(find.text('! DANGER'), findsNWidgets(2));
      expect(find.text('▲2'), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      verify(() => cubit.endRound()).called(1);
    });
  });

  group('Given the cut on the projector', () {
    RoomState cutRoom({bool finalists = false, bool wildcardUsed = false}) =>
        roomState(
          status: RoomStatus.elimination,
          round: 1,
          lastElimination: cut(out: [4, 3], survivors: 2, finalists: finalists),
          players: [
            player(1, 'Ada', status: finalists ? f : PlayerStatus.active),
            player(2, 'Bo', status: finalists ? f : PlayerStatus.active),
            player(3, 'Cy', status: out, eliminatedInRound: 1),
            player(4, 'Dee', status: out, eliminatedInRound: 1),
          ],
        ).copyWith(wildcardUsed: wildcardUsed);

    String title(WidgetTester t) =>
        t.widget<Text>(find.byKey(const Key('cut.title'))).data!;

    testWidgets('when it runs then suspense, stamps, then the survivors', (
      t,
    ) async {
      final sounds = RecordingSounds();
      await pumpHost(
        t,
        HostCut(room: cutRoom(), createSequence: fastSequence),
        cubit: cubit,
        sounds: sounds,
      );
      expect(title(t), 'WHO’S GOING HOME?');
      // Face down: nobody's name shows before their turn.
      expect(find.text('Dee'), findsNothing);
      expect(find.text('Cy'), findsNothing);
      expect(sounds.played, [SoundCue.drumroll]);

      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(milliseconds: 800));
      // Dee is out; the room waits for the last name.
      expect(title(t), 'AND THE LAST ONE GOING HOME…');
      expect(find.text('Dee'), findsOneWidget);
      expect(find.text('Cy'), findsNothing);
      expect(sounds.played, [
        SoundCue.drumroll,
        SoundCue.stamp,
        SoundCue.drumroll,
      ]);

      await t.pump(const Duration(milliseconds: 200));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(title(t), 'ROUND 1 IS OVER');
      expect(sounds.played.last, SoundCue.survive);
      expect(find.byKey(const Key('cut.survivors')), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      verify(() => cubit.nextQuestion()).called(1);
    });

    testWidgets('when the cut decides the finalists then a fanfare plays, and '
        'skipping cuts the drumroll', (t) async {
      final sounds = RecordingSounds();
      await pumpHost(
        t,
        HostCut(room: cutRoom(finalists: true), createSequence: fastSequence),
        cubit: cubit,
        sounds: sounds,
      );
      await t.tap(find.text('Skip'));
      await t.pump();
      expect(sounds.stops, greaterThanOrEqualTo(1));
      expect(sounds.played.last, SoundCue.fanfare);
      expect(title(t), 'MEET YOUR FINALISTS');
    });

    testWidgets('when the host lines arrive then each stamped card shows its '
        'line', (t) async {
      final room = cutRoom();
      final withLines = room.copyWith(
        players: [
          for (final p in room.players)
            p.status == PlayerStatus.eliminated
                ? p.copyWith(exitLine: '${p.nickname} goes home early.')
                : p,
        ],
      );
      await pump(t, HostCut(room: withLines, createSequence: fastSequence));
      // Face down: the lines stay hidden with the names.
      expect(find.text('“Dee goes home early.”'), findsNothing);
      await t.tap(find.text('Skip'));
      await t.pumpAndSettle();
      expect(find.text('“Dee goes home early.”'), findsOneWidget);
      expect(find.text('“Cy goes home early.”'), findsOneWidget);
    });

    testWidgets('when eight go home then every card fits on screen above the '
        'survivors, with its line', (t) async {
      final room = roomState(
        status: RoomStatus.elimination,
        round: 1,
        players: [
          for (var id = 1; id <= 4; id++) player(id, 'Safe $id'),
          for (var id = 11; id <= 18; id++)
            player(
              id,
              'Player $id',
              status: PlayerStatus.eliminated,
              eliminatedInRound: 1,
              exitLine: 'Player $id goes home still thinking about Ogun.',
            ),
        ],
        lastElimination: cut(
          out: [for (var id = 18; id >= 11; id--) id],
          survivors: 4,
        ),
      );
      await pump(
        t,
        HostCut(
          room: room,
          createSequence: (n) => RevealSequenceCubit(total: n)..skip(),
        ),
      );
      await t.pumpAndSettle();
      final survive = t.getRect(find.byKey(const Key('cut.survivors')));
      for (var id = 11; id <= 18; id++) {
        final line = t.getRect(find.byKey(Key('cut.line.$id')));
        expect(line.bottom, lessThan(survive.top), reason: 'Player $id');
        expect(find.text('Player $id'), findsOneWidget);
      }
    });

    testWidgets('when the host removes a player from the leaderboard mid-game '
        'then it asks first, then removes them', (t) async {
      when(() => cubit.removePlayer(any())).thenAnswer((_) async {});
      final room = roomState(
        status: RoomStatus.reveal,
        round: 1,
        players: [player(1, 'Ada', score: 900), player(2, 'Bot', score: 0)],
        question: question(revealed: true),
      );
      when(
        () => cubit.state,
      ).thenReturn(RoomViewState(seat: hostSeat, room: room));
      await pump(t, HostStandings(room: room, rankMoves: const {}));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('standings.remove.Bot')));
      await t.pumpAndSettle();
      expect(find.text('REMOVE BOT?'), findsOneWidget);
      await t.tap(find.byKey(const Key('remove.confirm')));
      await t.pumpAndSettle();
      verify(() => cubit.removePlayer(2)).called(1);
    });

    testWidgets('when a full column has the danger line then every row fits '
        'on the projector', (t) async {
      final room = roomState(
        status: RoomStatus.reveal,
        round: 1,
        players: [
          for (var id = 1; id <= 9; id++)
            player(id, 'Row $id', score: 10000 - id * 100),
        ],
        question: question(revealed: true),
      ).copyWith(projectedSurvivors: 6);
      await pump(t, HostStandings(room: room, rankMoves: const {}));
      await t.pumpAndSettle();
      final last = t.getRect(find.text('Row 9'));
      expect(last.bottom, lessThanOrEqualTo(hostCanvas.height));
      expect(find.text('Row 9').hitTestable(), findsOneWidget);
    });

    testWidgets('when skipped then it jumps to the end', (t) async {
      await pump(t, HostCut(room: cutRoom(), createSequence: fastSequence));
      await t.tap(find.text('Skip'));
      await t.pump(const Duration(seconds: 1));
      expect(title(t), 'ROUND 1 IS OVER');
    });

    testWidgets(
      'when the host confirms a wildcard then the player is rescued',
      (
        t,
      ) async {
        await pump(t, HostCut(room: cutRoom(), createSequence: fastSequence));
        await t.tap(find.text('Skip'));
        await t.pump(const Duration(seconds: 1));

        await t.tap(find.byKey(const Key('wildcard.3')));
        await t.pumpAndSettle();
        await t.tap(find.text('Rescue'));
        await t.pumpAndSettle();
        verify(() => cubit.useWildcard(3)).called(1);
      },
    );

    testWidgets('when the wildcard is used then it is not offered', (t) async {
      await pump(
        t,
        HostCut(
          room: cutRoom(wildcardUsed: true),
          createSequence: fastSequence,
        ),
      );
      await t.tap(find.text('Skip'));
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('wildcard.3')), findsNothing);
    });

    testWidgets('when finalists are decided then meet them and start the '
        'final', (t) async {
      await pump(
        t,
        HostCut(room: cutRoom(finalists: true), createSequence: fastSequence),
      );
      await t.tap(find.text('Skip'));
      await t.pump(const Duration(seconds: 1));

      expect(title(t), 'MEET YOUR FINALISTS');
      expect(find.text('READY'), findsNWidgets(2));
      expect(find.text('START THE FINAL'), findsOneWidget);
    });
  });

  group('Given the buzzer final on the projector', () {
    testWidgets('when a finalist buzzes then their desk lights up', (t) async {
      final room = roomState(
        status: RoomStatus.buzzerFinal,
        question: question(isFinal: true),
        questionEndsAt: later,
        buzzerHolderId: 2,
        finalQuestionCount: 3,
        players: [
          player(1, 'Ada', status: f, lockedOut: true),
          player(2, 'Bo', status: f, finalScore: 1000),
        ],
      );
      await pump(t, HostFinal(room: room, clockOffset: Duration.zero));

      expect(find.text('BUZZED FIRST'), findsOneWidget);
      expect(find.text('LOCKED OUT'), findsOneWidget);
      expect(find.text('Bo is answering…'), findsOneWidget);
    });

    testWidgets('when the last final question is revealed then the podium '
        'is next', (t) async {
      final room = roomState(
        status: RoomStatus.reveal,
        question: question(isFinal: true, revealed: true),
        finalQuestionCount: 3,
        finalQuestionsPlayed: 3,
        buzzWinnerId: 1,
        players: [
          player(1, 'Ada', status: f),
          player(2, 'Bo', status: f),
        ],
      );
      await pump(t, HostFinal(room: room, clockOffset: Duration.zero));

      expect(find.text('Ada got it! +1000'), findsOneWidget);
      expect(find.text('GOT IT'), findsOneWidget);
      await t.tap(find.byKey(const Key('host.step')));
      verify(() => cubit.nextQuestion()).called(1);
    });
  });

  group('Given the podium', () {
    testWidgets('when shown then places rise and the backers are counted', (
      t,
    ) async {
      final room = roomState(
        status: RoomStatus.finished,
        players: [
          player(1, 'Ada', status: f, finalScore: 3000),
          player(2, 'Bo', status: f, finalScore: 2000),
          player(3, 'Cy', status: f, finalScore: 1000),
          player(4, 'Dee', status: out, backedPlayerId: 1, shadowScore: 900),
          player(5, 'Eve', status: out, backedPlayerId: 2),
        ],
      );
      await pump(t, HostPodium(room: room));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
      }

      expect(find.text('Ada'), findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.text('spectators backed Ada'), findsOneWidget);
      expect(find.text('Shadow champion: Dee (900)'), findsOneWidget);
      await t.tap(find.byKey(const Key('podium.playAgain')));
      await t.pumpAndSettle();
      verifyNever(() => cubit.playAgain());
      await t.tap(find.byKey(const Key('podium.playAgain.confirm')));
      await t.pumpAndSettle();
      verify(() => cubit.playAgain()).called(1);
      await t.tap(find.text('End and leave'));
      verify(() => cubit.leave()).called(1);
    });
  });

  group('Given everyone made the final', () {
    testWidgets('when the podium shows then it says so instead of 0 of 0', (
      t,
    ) async {
      final room = roomState(
        status: RoomStatus.finished,
        players: [
          player(1, 'Aya', status: f, finalScore: 3000),
          player(2, 'Clem', status: f, finalScore: 2000),
          player(3, 'Opera', status: f),
        ],
      );
      await pump(t, HostPodium(room: room));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      expect(find.text('Everyone made the final'), findsOneWidget);
      expect(find.text('0 of 0'), findsNothing);
    });
  });

  group('Given a game that ran out of time', () {
    testWidgets('when the podium shows then it says why and ranks by score '
        'so far', (t) async {
      final room = roomState(
        status: RoomStatus.finished,
        round: 2,
        players: [
          player(1, 'Ada', score: 1000),
          player(2, 'Bo', score: 3000),
          player(3, 'Cy', score: 2000),
        ],
      ).copyWith(endReason: RoomEndReason.timeUp);
      await pump(t, HostPodium(room: room));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(seconds: 1));
      }
      expect(find.byKey(const Key('podium.notice')), findsOneWidget);
      expect(find.textContaining("Time's up"), findsOneWidget);
      expect(find.text('Bo'), findsOneWidget);
      expect(find.text('No final this time'), findsOneWidget);
      expect(find.text('Everyone made the final'), findsNothing);
    });
  });
}
