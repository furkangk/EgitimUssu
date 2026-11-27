import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/payment_contracts.dart';

class PaymentDeclarationsState {
  const PaymentDeclarationsState({
    this.loading = false,
    this.saving = false,
    this.items = const [],
    this.records = const {},
    this.error,
  });
  final bool loading, saving;
  final List<PaymentDeclaration> items;
  final Map<String, PaymentRecord> records;
  final String? error;
}

class PaymentDeclarationsCubit extends Cubit<PaymentDeclarationsState> {
  PaymentDeclarationsCubit(this.repo) : super(const PaymentDeclarationsState());
  final PaymentRepository repo;
  int _generation = 0;
  String? _teacher;
  Future<void> load(String teacher) async {
    if (isClosed) return;
    final generation = ++_generation;
    final same = _teacher == teacher;
    _teacher = teacher;
    emit(PaymentDeclarationsState(loading: true, saving: same && state.saving));
    try {
      final items = await repo.listTeacherDeclarations(teacher);
      final records = await repo.listTeacherRecords(teacher);
      if (!isClosed && generation == _generation) {
        emit(
          PaymentDeclarationsState(
            items: items,
            records: {for (final r in records) r.id: r},
            saving: state.saving,
          ),
        );
      }
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(PaymentDeclarationsState(error: e.message, saving: state.saving));
      }
    }
  }

  Future<bool> resolve(
    String teacher,
    String id, {
    required bool confirm,
  }) async {
    if (isClosed || state.saving || teacher != _teacher) return false;
    emit(
      PaymentDeclarationsState(
        items: state.items,
        records: state.records,
        saving: true,
      ),
    );
    try {
      if (confirm) {
        await repo.confirmDeclaration(id);
      } else {
        await repo.rejectDeclaration(id);
      }
      if (isClosed || teacher != _teacher) return false;
      await load(teacher);
      if (isClosed || teacher != _teacher) return false;
      emit(
        PaymentDeclarationsState(
          items: state.items,
          records: state.records,
          error: state.error,
        ),
      );
      return state.error == null;
    } on ApiException catch (e) {
      if (isClosed || teacher != _teacher) return false;
      if (e.isConflict) await load(teacher);
      if (!isClosed && teacher == _teacher) {
        emit(
          PaymentDeclarationsState(
            items: state.items,
            records: state.records,
            error: e.message,
          ),
        );
      }
      return false;
    }
  }
}
