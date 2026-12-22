import 'dart:math';

import 'package:flutter/material.dart';
import 'package:quiz_night_client/quiz_night_client.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/qn/host_stage.dart';
import '../../../widgets/qn/standings_row.dart' show formatScore;
import 'team_logic.dart';

/// The big screen's team table: a tile per team, best first. Nothing in a
/// room without teams.
class TeamBoard extends StatelessWidget {
  final RoomState room;

  /// Around the board, only when there is one.
  final EdgeInsets padding;

  const TeamBoard({
    super.key,
    required this.room,
    this.padding = EdgeInsets.zero,
  });

  /// More than this and only the leaders show: players need the space.
  static const _max = 4;

  @override
  Widget build(BuildContext context) {
    final teams = teamStandings(
      room,
    ).where((t) => t.joined > 0).take(_max).toList();
    if (teams.isEmpty) return const SizedBox.shrink();
    final perRow = HostLayout.isPortrait(context) ? 2 : _max;
    final columns = min(perRow, teams.length);
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < teams.length; i += columns) ...[
            if (i > 0) const SizedBox(height: 16),
            Row(
              children: [
                for (var j = i; j < i + columns; j++) ...[
                  if (j > i) const SizedBox(width: 16),
                  Expanded(
                    child: j < teams.length
                        ? _TeamTile(room: room, team: teams[j])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TeamTile extends StatelessWidget {
  final RoomState room;
  final TeamStanding team;

  const _TeamTile({required this.room, required this.team});

  @override
  Widget build(BuildContext context) {
    final leads = team.rank == 1;
    return Container(
      key: Key('team.${team.name}'),
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: leads ? AppColors.gold : AppColors.line,
          width: 3,
        ),
      ),
      child: Row(
        children: [
          Text(
            '${team.rank}',
            style: AppTextStyles.numeric.copyWith(
              fontSize: 44,
              color: leads ? AppColors.gold : AppColors.chalk,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // School names run long: smaller beats cut off.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    team.name,
                    maxLines: 1,
                    style: AppTextStyles.chip.copyWith(
                      fontSize: 30,
                      height: 1.15,
                    ),
                  ),
                ),
                Text(
                  '${stillInLabel(room, team.stillIn)} · '
                  'avg ${formatScore(team.average)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    fontSize: 24,
                    height: 1.2,
                    color: AppColors.chalkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A phone's one line about its player's team. Nothing without teams.
class TeamLine extends StatelessWidget {
  final RoomState room;
  final PlayerView? me;

  const TeamLine({super.key, required this.room, required this.me});

  @override
  Widget build(BuildContext context) {
    final line = teamLineFor(room, me);
    if (line == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(
        line,
        key: const Key('team.line'),
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(
          fontSize: 15,
          color: AppColors.goldPale,
        ),
      ),
    );
  }
}
