import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ParentClaimState {
  const ParentClaimState({this.saving = false, this.error});

  final bool saving;
  final String? error;
}

/// Tam sayfa "Çocuk ekle" (`/parent/children/add`, Çocuklarım ÇK1) için davet
/// kodu talebi. Liste sayfasının tam yüklemesini tetiklemez; liste `await push`
/// sonrasında kendini yeniler.
class ParentClaimCubit extends Cubit<ParentClaimState> {
  ParentClaimCubit(this._repository) : super(const ParentClaimState());

  final ParentRepository _repository;

  /// Kodu `trim().toUpperCase()` ile gönderir. Kaydederken gelen ikinci
  /// çağrı istek atmadan `false` döner.
  Future<bool> claim(String code) async {
    if (isClosed || state.saving) return false;
    emit(const ParentClaimState(saving: true));
    try {
      await _repository.claimInvite(code.trim().toUpperCase());
      if (!isClosed) emit(const ParentClaimState());
      return true;
    } on ApiException catch (error) {
      if (!isClosed) emit(ParentClaimState(error: error.message));
      return false;
    }
  }
}
