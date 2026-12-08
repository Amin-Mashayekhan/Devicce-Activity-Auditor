/// The kinds of secret that can open the app. A passcode kind is a value of
/// this enum everywhere; no code branches on a label shown to the user.
enum PasscodeKind { pin, pattern }

enum PinProblem { tooShort, tooLong, notDigits }

abstract final class PinRules {
  static const int minLength = 4;
  static const int maxLength = 12;

  /// Null when [pin] is acceptable.
  static PinProblem? validate(String pin) {
    if (pin.length < minLength) return PinProblem.tooShort;
    if (pin.length > maxLength) return PinProblem.tooLong;
    for (final unit in pin.codeUnits) {
      if (unit < 0x30 || unit > 0x39) return PinProblem.notDigits;
    }
    return null;
  }
}

enum PatternProblem { tooShort, repeatedDot, unknownDot }

/// A lock pattern on a 3 x 3 grid: an ordered list of dots numbered 0..8, row
/// by row from the top-start corner.
abstract final class PatternRules {
  static const int gridSide = 3;
  static const int dotCount = gridSide * gridSide;
  static const int minDots = 4;

  /// Null when [dots] is acceptable.
  static PatternProblem? validate(List<int> dots) {
    if (dots.length < minDots) return PatternProblem.tooShort;
    final seen = <int>{};
    for (final dot in dots) {
      if (dot < 0 || dot >= dotCount) return PatternProblem.unknownDot;
      if (!seen.add(dot)) return PatternProblem.repeatedDot;
    }
    return null;
  }

  /// The text form of a pattern that is fed to the key derivation, for
  /// example `0-4-8-5`. The dashes keep `1-2` and `12` apart should the grid
  /// ever grow past ten dots.
  static String encode(List<int> dots) => dots.join('-');

  /// The dot that lies exactly between [from] and [to] on a straight line, or
  /// null. Drawing from one corner to the opposite one passes over the centre
  /// dot, and a pattern lock picks that dot up on the way if it is still
  /// free.
  static int? dotBetween(int from, int to) {
    final fromRow = from ~/ gridSide;
    final fromColumn = from % gridSide;
    final toRow = to ~/ gridSide;
    final toColumn = to % gridSide;
    final rowSum = fromRow + toRow;
    final columnSum = fromColumn + toColumn;
    if (rowSum.isOdd || columnSum.isOdd) return null;
    final middle = (rowSum ~/ 2) * gridSide + columnSum ~/ 2;
    return middle == from || middle == to ? null : middle;
  }
}
