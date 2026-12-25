import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quiz_night_client/quiz_night_client.dart';
import 'package:quiz_night_flutter/data/app_failure.dart';
import 'package:quiz_night_flutter/features/host_setup/host_setup_cubit.dart';
import 'package:quiz_night_flutter/features/host_setup/team_sets.dart';

import '../fakes/fakes.dart';

void main() {
  setUpAll(registerFallbacks);

  late MockLobbyRepository lobby;
  late MockSeatRepository seats;

  setUp(() {
    lobby = MockLobbyRepository();
    seats = MockSeatRepository();
    when(() => seats.save(any())).thenAnswer((_) async {});
  });

  group('Given host settings', () {
    blocTest<HostSetupCubit, HostSetupState>(
      'when values go out of range then they are clamped',
      build: () => HostSetupCubit(lobby, seats),
      act: (c) => c
        ..setFinalists(99)
        ..setQuestionsPerRound(0)
        ..setSecondsPerQuestion(5),
      verify: (c) {
        expect(c.state.finalists, HostSetupLimits.finalists.max);
        expect(
          c.state.questionsPerRound,
          HostSetupLimits.questionsPerRound.min,
        );
        expect(c.state.secondsPerQuestion, HostSetupLimits.seconds.min);
      },
    );

    blocTest<HostSetupCubit, HostSetupState>(
      'when creating then sends the chosen config and saves the host seat',
      setUp: () =>
          when(() => lobby.createRoom(any())).thenAnswer((_) async => hostSeat),
      build: () => HostSetupCubit(lobby, seats),
      act: (c) async {
        c
          ..setRule(EliminationRule.autoScaled)
          ..setFinalists(4)
          ..setRoundsBeforeFinal(2);
        await c.create();
      },
      verify: (c) {
        final config =
            verify(() => lobby.createRoom(captureAny())).captured.single
                as RoomConfig;
        expect(config.eliminationRule, EliminationRule.autoScaled);
        expect(config.finalistTarget, 4);
        expect(config.roundsBeforeFinal, 2);
        verify(() => seats.save(hostSeat)).called(1);
        expect(c.state.seat, hostSeat);
        expect(c.state.submitting, isFalse);
      },
    );

    blocTest<HostSetupCubit, HostSetupState>(
      'when the server is unreachable then shows an error and keeps settings',
      setUp: () =>
          when(() => lobby.createRoom(any())).thenThrow(AppFailure.connection),
      build: () => HostSetupCubit(lobby, seats),
      act: (c) async {
        c.setFinalists(4);
        await c.create();
      },
      verify: (c) {
        expect(c.state.error, AppFailure.connection.message);
        expect(c.state.finalists, 4);
        expect(c.state.seat, isNull);
      },
    );

    blocTest<HostSetupCubit, HostSetupState>(
      'when questions are hidden from phones then the config says so',
      setUp: () =>
          when(() => lobby.createRoom(any())).thenAnswer((_) async => hostSeat),
      build: () => HostSetupCubit(lobby, seats),
      act: (c) async {
        c.setShowQuestionOnPhones(false);
        await c.create();
      },
      verify: (c) {
        final config =
            verify(() => lobby.createRoom(captureAny())).captured.single
                as RoomConfig;
        expect(config.showQuestionOnPhones, isFalse);
        expect(
          c.summary.map((i) => i.title),
          contains('Question on the big screen only'),
        );
      },
    );

    test('when summarising the defaults then each choice is explained', () {
      final c = HostSetupCubit(lobby, seats);
      expect(c.summary.map((i) => i.title), [
        'Everyone in the room',
        'Bottom 30%',
        '5 questions a round, 20s each',
        'Top 3 go to the buzzer final',
        'Question on phones',
        'Latecomers welcome',
        'Knocked out? Keep playing',
      ]);
      c.close();
    });

    test('when auto-scaled is picked then the summary names the target', () {
      final c = HostSetupCubit(lobby, seats)
        ..setRule(EliminationRule.autoScaled)
        ..setFinalists(4);
      expect(c.summary[1].detail, contains('4 finalists in 3 rounds'));
      expect(c.summary[3].title, 'Top 4 go to the buzzer final');
      c.close();
    });

    test('when remote is picked then phones always get the question and the '
        'summary says how it works', () {
      final c = HostSetupCubit(lobby, seats)
        ..setShowQuestionOnPhones(false)
        ..setRemote(true);
      final config = c.state.toConfig();
      expect(config.remote, isTrue);
      expect(config.showQuestionOnPhones, isTrue);
      expect(c.summary.first.title, 'Remote game');
      // The phones switch is moot remotely, so it leaves the summary.
      expect(
        c.summary.map((i) => i.title),
        isNot(contains('Question on the big screen only')),
      );
      c.close();
    });

    test('when teams are on then names are dealt from one set, and solo '
        'sends none', () {
      final c = HostSetupCubit(lobby, seats, random: Random(1));
      expect(c.state.toConfig().teams, isNull);
      c.setTeamMode(true);
      final teams = c.state.toConfig().teams!;
      expect(teams, hasLength(3));
      expect(
        TeamSets.all.where((set) => teams.every(set.contains)),
        hasLength(1),
      );
      expect(c.summary[1].title, '3 teams');
      expect(c.summary[1].detail, contains(teams.join(', ')));
      c.setTeamMode(false);
      expect(c.state.toConfig().teams, isNull);
      c.close();
    });

    test('when the team count changes then the names already shown stay', () {
      final c = HostSetupCubit(lobby, seats, random: Random(1))
        ..setTeamMode(true);
      final three = c.state.teams;
      c.setTeamCount(99);
      expect(c.state.teams, hasLength(8));
      expect(c.state.teams.take(3), three);
      c.setTeamCount(1);
      expect(c.state.teams, three.take(2));
      c.close();
    });

    test(
      'when names are shuffled then a different set is dealt every time',
      () {
        final c = HostSetupCubit(lobby, seats, random: Random(1))
          ..setTeamMode(true);
        for (var i = 0; i < 30; i++) {
          final before = c.state.teamNames;
          c.shuffleTeams();
          expect(c.state.teamNames.any(before.contains), isFalse);
        }
        c.close();
      },
    );

    test('when any set is dealt then the server accepts its names', () {
      final names = TeamSets.all.expand((set) => set).toList();
      expect(names.toSet(), hasLength(names.length));
      for (final set in TeamSets.all) {
        expect(set, hasLength(HostSetupLimits.teams.max));
        // The server's limit, TeamNames.maxLength.
        expect(set.every((name) => name.length <= 24), isTrue);
      }
    });
  });
}
