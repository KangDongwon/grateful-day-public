class AccountHealthSummary {
  const AccountHealthSummary({
    required this.statusLabel,
    required this.streakBalance,
    required this.recent7DaysWritten,
  });

  final String statusLabel;
  final int streakBalance;
  final List<bool> recent7DaysWritten;
}
