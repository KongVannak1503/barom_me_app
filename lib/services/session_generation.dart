/// Counts logins and logouts. A request started before a session change
/// compares [current] with the value it saw at the start and drops its answer
/// when they differ, so one user's data never lands in the next user's session.
class SessionGeneration {
  SessionGeneration._();

  static int _value = 0;

  /// The current session's number.
  static int get current => _value;

  /// Called by `setSession` on every login and logout.
  static void bump() => _value++;
}
