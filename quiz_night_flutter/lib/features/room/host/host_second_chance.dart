import 'package:flutter/material.dart';
import 'package:quiz_night_client/quiz_night_client.dart';

import '../../../core/platform/sounds.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/brand/initial_badge.dart';
import '../../../widgets/qn/celebrations.dart';
import '../../../widgets/qn/host_stage.dart';
import '../final/final_logic.dart';
import '../round/host_step_button.dart';

/// The right answer to the question on screen, once revealed.
String revealedAnswer(RoomState room) {
  final q = room.question;
  final i = q?.correctIndex;
  return q == null || i == null || i >= q.options.length ? '' : q.options[i];
}

/// The Second Chance reveal: who won their way back into the final, if anyone.
class HostSecondChance extends StatefulWidget {
  final RoomState room;

  const HostSecondChance({super.key, required this.room});

  @override
  State<HostSecondChance> createState() => _HostSecondChanceState();
}

/// Stateful only to play the sound once.
class _HostSecondChanceState extends State<HostSecondChance> {
  @override
  void initState() {
    super.initState();
    if (widget.room.secondChanceWinnerId != null) {
      Sounds.of(context).play(SoundCue.fanfare);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final winner = nicknameOf(room, room.secondChanceWinnerId);
    final portrait = HostLayout.isPortrait(context);
    final big = AppTextStyles.displayXl.copyWith(fontSize: portrait ? 80 : 120);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.room.question?.text ?? '',
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: AppProjectorText.bodySoft,
        ),
        const SizedBox(height: 12),
        Text(
          'Answer: ${revealedAnswer(room)}',
          key: const Key('secondChance.answer'),
          textAlign: TextAlign.center,
          style: AppProjectorText.title.copyWith(
            fontSize: portrait ? 44 : 56,
            color: AppColors.mint,
          ),
        ),
        const SizedBox(height: 32),
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (winner != null) const ShapeBurst(),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: winner == null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('NOBODY MADE IT BACK', style: big),
                          const SizedBox(height: 16),
                          Text(
                            'The finalists stay as they are.',
                            style: AppProjectorText.bodySoft,
                          ),
                        ],
                      )
                    : TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.6, end: 1),
                        duration: const Duration(milliseconds: 600),
                        curve: AppCurves.stamp,
                        builder: (context, s, child) =>
                            Transform.scale(scale: s, child: child),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InitialBadge(nickname: winner, size: 200),
                            const SizedBox(height: 28),
                            Text(
                              '${winner.toUpperCase()} IS BACK!',
                              key: const Key('secondChance.winner'),
                              style: big.copyWith(color: AppColors.gold),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Fastest right answer. The final now has '
                              '${finalistsByJoin(room).length} players.',
                              style: AppProjectorText.bodySoft,
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerRight,
          child: HostStepButton(room: room),
        ),
      ],
    );
  }
}
