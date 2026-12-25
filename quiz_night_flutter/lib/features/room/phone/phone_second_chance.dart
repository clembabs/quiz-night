import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quiz_night_client/quiz_night_client.dart';

import '../../../core/platform/haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../widgets/layout/app_scroll.dart';
import '../../../widgets/qn/celebrations.dart';
import '../../../widgets/qn/loaders.dart';
import '../final/final_logic.dart';
import '../host/host_second_chance.dart' show revealedAnswer;
import '../round_logic.dart';
import 'phone_cut.dart' show BackOptions;

/// Finalists and late joiners while the knocked-out players answer.
class PhoneSecondChanceWatch extends StatelessWidget {
  final RoomState room;
  final PlayerView? me;

  const PhoneSecondChanceWatch({
    super.key,
    required this.room,
    required this.me,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: AppScroll(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'SECOND CHANCE',
            textAlign: TextAlign.center,
            style: AppTextStyles.displayL.copyWith(color: AppColors.gold),
          ),
          const SizedBox(height: 16),
          Text(
            me?.status == PlayerStatus.finalist
                ? 'Your place is safe. The players who went home are '
                      'answering, and the fastest right one joins your final.'
                : 'The players who went home are answering. The fastest right '
                      'one joins the final.',
            key: const Key('secondChance.watch'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySoft,
          ),
          const SizedBox(height: 24),
          Text(
            room.question?.text ?? '',
            textAlign: TextAlign.center,
            style: AppTextStyles.title.copyWith(fontSize: 19),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PulsingDots(),
              const SizedBox(width: 10),
              Text(
                '${answeredCount(room)}/${expectedAnswers(room)} answered',
                style: AppTextStyles.body.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// The reveal on a phone: you're back, or who is, and then who to back.
class PhoneSecondChanceResult extends StatefulWidget {
  final RoomState room;
  final PlayerView? me;
  final int? myBackedId;

  const PhoneSecondChanceResult({
    super.key,
    required this.room,
    required this.me,
    this.myBackedId,
  });

  @override
  State<PhoneSecondChanceResult> createState() =>
      _PhoneSecondChanceResultState();
}

/// Stateful only to play the haptic once.
class _PhoneSecondChanceResultState extends State<PhoneSecondChanceResult> {
  bool get _won =>
      widget.me != null && widget.me!.id == widget.room.secondChanceWinnerId;

  @override
  void initState() {
    super.initState();
    context.read<Haptics>().play(
      _won ? HapticToken.celebrate : HapticToken.light,
    );
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final winner = nicknameOf(room, room.secondChanceWinnerId);
    final canBack = widget.me?.status == PlayerStatus.eliminated;
    final title = _won
        ? "YOU'RE BACK\nIN THE FINAL"
        : winner == null
        ? 'NOBODY MADE IT BACK'
        : '${winner.toUpperCase()} IS BACK!';
    final detail = _won
        ? 'Fastest right answer! Next is the buzzer final: tap BUZZ first to '
              'answer.'
        : 'The answer was ${revealedAnswer(room)}.';
    return ColoredBox(
      color: _won ? AppColors.green : Colors.transparent,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_won) const ShapeBurst(),
          AppScroll(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  key: const Key('secondChance.title'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.displayL.copyWith(
                    fontSize: _won ? 46 : 34,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
                if (canBack) ...[
                  const SizedBox(height: 28),
                  Text(
                    'Who will win? Back a finalist before the final starts.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySoft.copyWith(fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                  BackOptions(room: room, backedId: widget.myBackedId),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
