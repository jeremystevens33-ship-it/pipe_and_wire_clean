/// Single-phase motor allowance helper, not a motor breaker or overload sizing
/// calculation. Current must be selected under the applicable 430/440 rule.
class DwellingMotorAllowance {
  DwellingMotorAllowance({required this.amps, required this.volts}) {
    if (!amps.isFinite ||
        amps <= 0 ||
        !volts.isFinite ||
        volts <= 0 ||
        !baseVa.isFinite ||
        !totalVa.isFinite) {
      throw ArgumentError('Enter valid motor current and voltage.');
    }
  }
  final double amps, volts;
  double get baseVa => amps * volts;
  double get additionalVa => baseVa * .25;
  double get totalVa => baseVa + additionalVa;
}
