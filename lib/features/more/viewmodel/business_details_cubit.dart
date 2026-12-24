import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/models/business_details.dart';
import '../../../data/repositories/sitepay_repository.dart';

/// Draft of the "Business details" form (letterhead of PDF documents).
class BusinessDetailsCubit extends Cubit<BusinessDetails> {
  BusinessDetailsCubit(this._repo) : super(_repo.businessDetails());
  final SitePayRepository _repo;

  void setName(String v) => emit(state.copyWith(name: v));
  void setPhone(String v) => emit(state.copyWith(phone: v));
  void setAddress(String v) => emit(state.copyWith(address: v));
  void setRegistration(String v) => emit(state.copyWith(registration: v));

  /// Stored trimmed; an all-empty form removes the setting.
  void save() => _repo.saveBusinessDetails(BusinessDetails.fromJson(state.toJson()));

  void clear() => emit(BusinessDetails.empty);
}
