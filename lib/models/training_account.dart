class TrainingAccount {
  TrainingAccount._(this.id);

  final String id;

  static TrainingAccount? _current;

  static TrainingAccount? get current => _current;

  static TrainingAccount begin(String accountId) {
    final account = TrainingAccount._(accountId);
    _current = account;
    return account;
  }

  static TrainingAccount requireCurrent() {
    final account = _current;
    if (account == null) {
      throw StateError('Sign in before accessing training records.');
    }
    return account;
  }

  static void end() {
    _current = null;
  }

  bool get isCurrent => identical(_current, this);
}