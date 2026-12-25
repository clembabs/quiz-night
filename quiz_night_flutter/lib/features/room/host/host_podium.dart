import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quiz_night_client/quiz_night_client.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/qn/celebrations.dart';
import '../../../widgets/qn/host_stage.dart';
import '../../../widgets/qn/player_chip.dart';
import '../../../widgets/qn/standings_row.dart';
import '../final/final_logic.dart';
import '../room_cubit.dart';
import '../teams/team_logic.dart';
import '../../../widgets/layout/app_scroll.dart';

/// The projector podium: blocks rise 3rd → 2nd → 1st, then the backers.
class HostPodium extends StatelessWidget {
  final RoomState room;

  const HostPodium({super.key, required this.room});

  /// Height the podium is laid out at before scaling.
  static const _podiumHeight = 560.0;

  /// Display order left to right (2nd, 1st, 3rd), heights and rise delays.
  static const _slots = [
    (place: 2, height: 230.0, delay: Duration(milliseconds: 900)),
    (place: 1, height: 320.0, delay: Duration(milliseconds: 1700)),
    (place: 3, height: 170.0, delay: Duration(milliseconds: 200)),
  ];

  @override
  Widget build(BuildContext context) {
    final standings = finalStandings(room);
    final winner = standings.firstOrNull;
    final backers = winner == null
        ? <PlayerView>[]
        : backersOf(room, winner.id);
    final spectators = room.players
        .where((p) => p.status == PlayerStatus.eliminated)
        .length;
    final shadow = shadowChampion(room);
    // Stopped (time up, or idle) before anyone reached the final.
    final noFinal =
        endedEarly(room) &&
        !room.players.any((p) => p.status == PlayerStatus.finalist);
    final portrait = HostLayout.isPortrait(context);
    final split = HostSplit(
      firstFlex: 15,
      secondFlex: 10,
      // The tallest stack needs about [_podiumHeight]; less room scales down.
      first: LayoutBuilder(
        builder: (context, c) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: c.maxWidth,
            height: c.maxHeight < _podiumHeight ? _podiumHeight : c.maxHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final s in _slots)
                  if (s.place <= standings.length) ...[
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: PodiumBlock(
                          place: s.place,
                          nickname: standings[s.place - 1].nickname,
                          score: formatScore(
                            podiumScore(standings[s.place - 1]),
                          ),
                          height: s.height,
                          delay: s.delay,
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          ),
        ),
      ),
      second: _FadeInLate(
        child: Container(
          padding: EdgeInsets.all(portrait ? 36 : 40),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: portrait ? MainAxisSize.min : MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'WHO BACKED THE WINNER',
                style: AppProjectorText.label.copyWith(letterSpacing: 2.8),
              ),
              const SizedBox(height: 20),
              Text(
                noFinal
                    ? 'No final this time'
                    : spectators == 0
                    ? 'Everyone made the final'
                    : '${backers.length} of $spectators',
                key: const Key('podium.backers'),
                style: AppTextStyles.displayXl.copyWith(
                  fontSize: noFinal || spectators == 0 ? 56 : 72,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                noFinal
                    ? 'The game stopped before the final, so there were no '
                          'finalists to back.'
                    : spectators == 0
                    ? 'Nobody was knocked out, so there was no one left '
                          'to back a finalist.'
                    : winner == null
                    ? 'No winner'
                    : '${spectators == 1 ? 'spectator' : 'spectators'} '
                          'backed ${winner.nickname}',
                style: AppProjectorText.bodySoft,
              ),
              const SizedBox(height: 20),
              Flexible(
                fit: portrait ? FlexFit.loose : FlexFit.tight,
                child: AppScroll(
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final b in backers)
                        PlayerChip(nickname: b.nickname, height: 64),
                    ],
                  ),
                ),
              ),
              if (shadow != null) ...[
                Text(
                  'Shadow champion: ${shadow.nickname} '
                  '(${formatScore(shadow.shadowScore)})',
                  style: AppProjectorText.caption.copyWith(fontSize: 28),
                ),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
    // Ended early: say why, so nobody wonders where the final went.
    final notice = endNoticeFor(room);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notice != null) ...[
          Text(
            notice,
            key: const Key('podium.notice'),
            style: AppProjectorText.bodySoft.copyWith(
              color: AppColors.goldLight,
            ),
          ),
          const SizedBox(height: 24),
        ],
        Expanded(child: split),
        const SizedBox(height: 24),
        if (topTeamLine(room) case final line?)
          if (portrait) ...[
            _TopTeam(line: line),
            const SizedBox(height: 12),
            const _PodiumActions(),
          ] else
            // Beside the buttons, so the podium keeps its height.
            Row(
              children: [
                Expanded(child: _TopTeam(line: line)),
                const SizedBox(width: 32),
                const _PodiumActions(),
              ],
            )
        else
          const _PodiumActions(),
      ],
    );
  }
}

/// The winning team, once the podium has risen.
class _TopTeam extends StatelessWidget {
  final ({String title, String detail}) line;

  const _TopTeam({required this.line});

  @override
  Widget build(BuildContext context) => _FadeInLate(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            line.title.toUpperCase(),
            key: const Key('podium.topTeam'),
            maxLines: 1,
            style: AppProjectorText.title.copyWith(
              fontSize: 44,
              color: AppColors.gold,
            ),
          ),
        ),
        Text(
          line.detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppProjectorText.bodySoft.copyWith(fontSize: 28),
        ),
      ],
    ),
  );
}

/// Another game with everyone still here, or the end of the night.
class _PodiumActions extends StatelessWidget {
  const _PodiumActions();

  /// Asks first: a double click on "Show the podium" lands on Play again,
  /// which clears every score.
  Future<void> _confirmPlayAgain(BuildContext context) async {
    final cubit = context.read<RoomCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('PLAY AGAIN?'),
        content: const Text(
          'Everyone goes back to the lobby and the scores are cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            key: const Key('podium.playAgain.confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Play again'),
          ),
        ],
      ),
    );
    if (ok == true) await cubit.playAgain();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RoomCubit>();
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 24,
      runSpacing: 16,
      children: [
        HostTextButton(label: 'End and leave', onPressed: cubit.leave),
        HostButton(
          label: 'Play again',
          buttonKey: const Key('podium.playAgain'),
          height: 88,
          onPressed: () => _confirmPlayAgain(context),
        ),
      ],
    );
  }
}

/// The backers panel appears after the podium has risen.
class _FadeInLate extends StatelessWidget {
  final Widget child;

  const _FadeInLate({required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 3100),
      builder: (context, t, child) =>
          Opacity(opacity: ((t - 0.84) / 0.16).clamp(0.0, 1.0), child: child),
      child: child,
    );
  }
}
