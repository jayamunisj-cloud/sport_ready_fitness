class TrainingAccount {
  TrainingAccount._(this.id);

  final String id;

  // Hold the active training account in memory
  static TrainingAccount? _current;

  static TrainingAccount? get current => _current;

  // Start a new session for the sign-in account
  static TrainingAccount begin(String accountId) {
    final account = TrainingAccount._(accountId);
    _current = account;
    return account;
  }

  // Require an active account before accessing training records
  static TrainingAccount requireCurrent() {
    final account = _current;
    if (account == null) {
      throw StateError('Sign in before accessing training records.');
    }
    return account;
  }

  // Clear the active session on sign-out
  static void end() {
    _current = null;
  }

  // Check whether this exact session is still active
  bool get isCurrent => identical(_current, this);
}