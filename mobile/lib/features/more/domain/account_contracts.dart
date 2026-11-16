class AccountInfo {
  const AccountInfo({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.roles,
    required this.status,
    required this.emailConfirmed,
    this.createdOnUtc,
  });
  final String userId, fullName, email, status;
  final List<String> roles;
  final bool emailConfirmed;
  final DateTime? createdOnUtc;
}

class AccountDeletion {
  const AccountDeletion({
    this.pending = false,
    this.requestedOnUtc,
    this.scheduledForUtc,
  });
  final bool pending;
  final DateTime? requestedOnUtc, scheduledForUtc;
}

abstract interface class AccountRepository {
  Future<AccountInfo> getAccount();
  Future<AccountDeletion> getDeletion();
  Future<AccountDeletion> requestDeletion();
  Future<void> cancelDeletion();
}
