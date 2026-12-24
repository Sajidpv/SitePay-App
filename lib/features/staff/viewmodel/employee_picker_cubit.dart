import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/repositories/sitepay_repository.dart';

class PickItem extends Equatable {
  const PickItem(this.id, this.label, this.sub);
  final String id;
  final String label;
  final String sub;
  @override
  List<Object?> get props => [id, label, sub];
}

class EmployeePickerState extends Equatable {
  const EmployeePickerState({required this.all, this.q = ''});
  final List<PickItem> all;
  final String q;

  List<PickItem> get shown {
    final s = q.trim().toLowerCase();
    return s.isEmpty ? all : all.where((x) => x.label.toLowerCase().contains(s)).toList();
  }

  @override
  List<Object?> get props => [all, q];
}

/// Searchable employee list of the "Report" button (active first, then by name).
class EmployeePickerCubit extends Cubit<EmployeePickerState> {
  EmployeePickerCubit(SitePayRepository repo) : super(EmployeePickerState(all: _items(repo)));

  static List<PickItem> _items(SitePayRepository repo) {
    final list = [...repo.state.employees]
      ..sort((a, b) {
        final c = (b.active ? 1 : 0) - (a.active ? 1 : 0);
        return c != 0 ? c : jsLocaleCompare(a.name, b.name);
      });
    return [
      for (final e in list) PickItem(e.id, e.name, [e.role, if (!e.active) t('Inactive')].where((s) => s.isNotEmpty).join(' · ')),
    ];
  }

  void setQuery(String q) => emit(EmployeePickerState(all: state.all, q: q));
}
