import 'dart:math';

/// Helpers for showing a number of games as a share of the 52! possible deals.
///
/// 52! = 80,658,175,170,943,878,571,660,636,856,403,766,975,289,505,440,883,277,824,000,000,000,000
/// which is far too big for a double to divide by directly, so the math is
/// done with base-10 logarithms.
class Deals52 {
  /// log10(52!) = 67.9066...
  static final double log10Of52Factorial = _log10Factorial(52);

  static const double _secondsPerYear = 365.25 * 24 * 60 * 60;
  static const double secondsPerYear = _secondsPerYear;

  /// Age of the universe in years, for comparison.
  static const double ageOfUniverseYears = 13.8e9;

  static double _log10Factorial(int n) {
    double sum = 0;
    for (int i = 2; i <= n; i++) {
      sum += log(i) / ln10;
    }
    return sum;
  }

  /// 52! itself, like "8.07 × 10⁶⁷".
  static String totalDealsText() => _scientific(log10Of52Factorial).text;

  /// [games] / 52!, like "1.24 × 10⁻⁶⁵". "0" when no games have been played.
  static String fractionText(int games) {
    if (games <= 0) return '0';
    return _scientific(log10(games) - log10Of52Factorial).text;
  }

  /// [games] / 52! as a written-out percentage, like "0.000…000124%", and the
  /// number of zeros after the decimal point. Null when no games are played.
  static ({String percent, int zeros})? percentText(int games) {
    if (games <= 0) return null;
    final s = _scientific(log10(games) - log10Of52Factorial + 2);
    final digits = s.mantissa.replaceAll('.', '');
    final zeros = -s.exponent - 1;
    return (percent: '0.000…000$digits%', zeros: zeros);
  }

  /// Years it would take to play every deal at one game per second.
  static String yearsAtOnePerSecondText() =>
      _scientific(log10Of52Factorial - log10(_secondsPerYear)).text;

  /// Years to play every deal at [gamesPerYear] games per year in total,
  /// like "2.56 × 10⁶⁰".
  static String yearsToPlayAllText(double gamesPerYear) =>
      _scientific(log10Of52Factorial - log10(gamesPerYear)).text;

  /// How many times the age of the universe that would take.
  static String timesAgeOfUniverseText(double gamesPerYear) => _scientific(
          log10Of52Factorial - log10(gamesPerYear) - log10(ageOfUniverseYears))
      .text;

  static double log10(num x) => log(x) / ln10;

  static ({String mantissa, int exponent, String text}) _scientific(
      double log10Value) {
    int exponent = log10Value.floor();
    String mantissa = pow(10, log10Value - exponent).toStringAsFixed(2);
    if (mantissa.startsWith('10')) {
      //Rounding pushed it up to 10.00, so use 1.00 and the next power of 10
      mantissa = '1.00';
      exponent += 1;
    }
    return (
      mantissa: mantissa,
      exponent: exponent,
      text: '$mantissa × 10${_superscript(exponent)}'
    );
  }

  static String _superscript(int n) {
    const digits = '⁰¹²³⁴⁵⁶⁷⁸⁹';
    final text = n.abs().toString().split('').map((d) => digits[int.parse(d)]).join();
    return n < 0 ? '⁻$text' : text;
  }
}
