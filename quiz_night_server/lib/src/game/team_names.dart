import '../generated/protocol.dart';
import 'nickname.dart';

/// The host's team names: on the big screen, so checked like nicknames.
abstract final class TeamNames {
  static const min = 2;
  static const max = 8;
  static const maxLength = 24;

  /// The names to store, cleaned, or null for a room without teams.
  static List<String>? validate(List<String>? raw) {
    if (raw == null || raw.isEmpty) return null;
    final names = raw.map(Nickname.clean).where((n) => n.isNotEmpty).toList();
    void check(bool ok, String message) {
      if (!ok) {
        throw QuizException(
          code: QuizErrorCode.invalidInput,
          message: message,
        );
      }
    }

    check(
      names.length >= min && names.length <= max,
      'Add $min to $max teams',
    );
    check(
      names.every((n) => n.length <= maxLength),
      'Team names can have up to $maxLength characters',
    );
    check(
      names.map((n) => n.toLowerCase()).toSet().length == names.length,
      'Two teams have the same name',
    );
    check(
      !names.any(Nickname.isOffensive),
      'Pick a different team name: it shows on the big screen.',
    );
    return names;
  }
}
