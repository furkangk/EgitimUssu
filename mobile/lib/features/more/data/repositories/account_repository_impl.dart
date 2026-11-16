import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import '../../domain/account_contracts.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this.api);
  final ApiClient api;
  AccountDeletion _deletion(Map<String, dynamic> j) => AccountDeletion(
    pending: j['pending'] == true,
    requestedOnUtc: DateTime.tryParse(j['requestedOnUtc']?.toString() ?? ''),
    scheduledForUtc: DateTime.tryParse(j['scheduledForUtc']?.toString() ?? ''),
  );
  @override
  Future<AccountInfo> getAccount() async {
    final j = await api.get('/api/identity/me');
    return AccountInfo(
      userId: j['userId'] as String,
      fullName: j['fullName'] as String,
      email: j['email'] as String,
      roles: (j['roles'] as List).cast<String>(),
      status: j['status'] as String,
      emailConfirmed: j['isEmailConfirmed'] == true,
      createdOnUtc: DateTime.tryParse(j['createdOnUtc']?.toString() ?? ''),
    );
  }

  @override
  Future<AccountDeletion> getDeletion() async =>
      _deletion(await api.get('/api/identity/account/deletion-request'));
  @override
  Future<AccountDeletion> requestDeletion() async => _deletion(
    await api.post('/api/identity/account/deletion-request', idempotent: true),
  );
  @override
  Future<void> cancelDeletion() async {
    await api.delete(
      '/api/identity/account/deletion-request',
      idempotent: true,
    );
  }
}
