import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/account_contracts.dart';

class AccountState {
  const AccountState({
    this.account,
    this.deletion,
    this.loading = false,
    this.saving = false,
    this.error,
  });
  final AccountInfo? account;
  final AccountDeletion? deletion;
  final bool loading, saving;
  final String? error;
}

class AccountCubit extends Cubit<AccountState> {
  AccountCubit(this.repository) : super(const AccountState());
  final AccountRepository repository;
  int _generation = 0;
  Future<void> load() async {
    if (isClosed || state.saving) return;
    final generation = ++_generation;
    emit(
      AccountState(
        account: state.account,
        deletion: state.deletion,
        loading: true,
      ),
    );
    try {
      final account = await repository.getAccount();
      final deletion = await repository.getDeletion();
      if (!isClosed && generation == _generation) {
        emit(AccountState(account: account, deletion: deletion));
      }
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(AccountState(error: e.message));
      }
    }
  }

  Future<bool> requestDeletion() => _write(false);
  Future<bool> cancelDeletion() => _write(true);
  Future<bool> _write(bool cancel) async {
    if (isClosed ||
        state.loading ||
        state.saving ||
        state.account == null ||
        state.deletion == null) {
      return false;
    }
    final generation = ++_generation;
    emit(
      AccountState(
        account: state.account,
        deletion: state.deletion,
        saving: true,
      ),
    );
    try {
      final AccountDeletion deletion;
      if (cancel) {
        await repository.cancelDeletion();
        deletion = await repository.getDeletion();
      } else {
        deletion = await repository.requestDeletion();
      }
      if (isClosed || generation != _generation) return false;
      emit(AccountState(account: state.account, deletion: deletion));
      return true;
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(
          AccountState(
            account: state.account,
            deletion: state.deletion,
            error: e.message,
          ),
        );
      }
      return false;
    }
  }
}
