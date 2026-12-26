import 'package:equatable/equatable.dart';

import '../../../data/models/app_state.dart';

sealed class AttendanceEvent extends Equatable {
  const AttendanceEvent();
  @override
  List<Object?> get props => const [];
}

/// Repository emitted a new state (internal).
class AttAppChanged extends AttendanceEvent {
  const AttAppChanged(this.app);
  final AppState app;
  @override
  List<Object?> get props => [app];
}

/// Deep link / "Open this day" / "Open full attendance": jump to a day.
class AttSeeded extends AttendanceEvent {
  const AttSeeded({this.date, this.siteId, this.calendar = false});
  final String? date;
  final String? siteId;
  final bool calendar;
  @override
  List<Object?> get props => [date, siteId, calendar];
}

class AttViewChanged extends AttendanceEvent {
  const AttViewChanged(this.view);
  final String view; // 'day' | 'cal' | 'hist'
  @override
  List<Object?> get props => [view];
}

class AttDateChanged extends AttendanceEvent {
  const AttDateChanged(this.date);
  final String date;
  @override
  List<Object?> get props => [date];
}

class AttDateStepped extends AttendanceEvent {
  const AttDateStepped(this.delta);
  final int delta;
  @override
  List<Object?> get props => [delta];
}

class AttTopSiteChanged extends AttendanceEvent {
  const AttTopSiteChanged(this.siteId);
  final String siteId;
  @override
  List<Object?> get props => [siteId];
}

class AttQueryChanged extends AttendanceEvent {
  const AttQueryChanged(this.q);
  final String q;
  @override
  List<Object?> get props => [q];
}

class AttShowChanged extends AttendanceEvent {
  const AttShowChanged(this.show);
  final String show;
  @override
  List<Object?> get props => [show];
}

/// 'none' stands for "No site" (web filter id).
class AttSiteFilterChanged extends AttendanceEvent {
  const AttSiteFilterChanged(this.siteIds);
  final List<String> siteIds;
  @override
  List<Object?> get props => [siteIds];
}

class AttFiltersCleared extends AttendanceEvent {
  const AttFiltersCleared();
}

// ---- card actions (keyed by employee + date so the add sheet can reuse them) ----

class AttPresentTapped extends AttendanceEvent {
  const AttPresentTapped(this.empId, this.date, this.topSite);
  final String empId;
  final String date;
  final String topSite;
  @override
  List<Object?> get props => [empId, date, topSite];
}

class AttAbsentTapped extends AttendanceEvent {
  const AttAbsentTapped(this.empId, this.date, this.topSite);
  final String empId;
  final String date;
  final String topSite;
  @override
  List<Object?> get props => [empId, date, topSite];
}

class AttConfirmAccepted extends AttendanceEvent {
  const AttConfirmAccepted();
}

class AttConfirmDismissed extends AttendanceEvent {
  const AttConfirmDismissed();
}

class AttCardSiteChanged extends AttendanceEvent {
  const AttCardSiteChanged(this.empId, this.date, this.topSite, this.siteId);
  final String empId;
  final String date;
  final String topSite;
  final String siteId;
  @override
  List<Object?> get props => [empId, date, topSite, siteId];
}

class AttExpandToggled extends AttendanceEvent {
  const AttExpandToggled(this.recId);
  final String recId;
  @override
  List<Object?> get props => [recId];
}

class AttAllowanceToggled extends AttendanceEvent {
  const AttAllowanceToggled(this.recId, this.allowanceId);
  final String recId;
  final String allowanceId;
  @override
  List<Object?> get props => [recId, allowanceId];
}

class AttAllowanceAmountCommitted extends AttendanceEvent {
  const AttAllowanceAmountCommitted(this.recId, this.allowanceId, this.text);
  final String recId;
  final String allowanceId;
  final String text;
  @override
  List<Object?> get props => [recId, allowanceId, text];
}

class AttOtModeChanged extends AttendanceEvent {
  const AttOtModeChanged(this.recId, this.mode);
  final String recId;
  final String mode; // 'amount' | 'hours'
  @override
  List<Object?> get props => [recId, mode];
}

class AttOtCommitted extends AttendanceEvent {
  const AttOtCommitted(this.recId, this.text);
  final String recId;
  final String text;
  @override
  List<Object?> get props => [recId, text];
}

class AttExtraFormOpened extends AttendanceEvent {
  const AttExtraFormOpened(this.recId);
  final String recId;
  @override
  List<Object?> get props => [recId];
}

class AttExtraFormClosed extends AttendanceEvent {
  const AttExtraFormClosed(this.recId);
  final String recId;
  @override
  List<Object?> get props => [recId];
}

class AttExtraLabelChanged extends AttendanceEvent {
  const AttExtraLabelChanged(this.recId, this.label);
  final String recId;
  final String label;
  @override
  List<Object?> get props => [recId, label];
}

class AttExtraSubmitted extends AttendanceEvent {
  const AttExtraSubmitted(this.recId, this.amountText);
  final String recId;
  final String amountText;
  @override
  List<Object?> get props => [recId, amountText];
}

class AttExtraAmountCommitted extends AttendanceEvent {
  const AttExtraAmountCommitted(this.recId, this.index, this.text);
  final String recId;
  final int index;
  final String text;
  @override
  List<Object?> get props => [recId, index, text];
}

class AttExtraRemoved extends AttendanceEvent {
  const AttExtraRemoved(this.recId, this.index);
  final String recId;
  final int index;
  @override
  List<Object?> get props => [recId, index];
}

// ---- history (paid attendance) ----

class AttHistQueryChanged extends AttendanceEvent {
  const AttHistQueryChanged(this.q);
  final String q;
  @override
  List<Object?> get props => [q];
}

class AttHistMoreShown extends AttendanceEvent {
  const AttHistMoreShown();
}

// ---- calendar ----

class AttCalStepped extends AttendanceEvent {
  const AttCalStepped(this.delta);
  final int delta;
  @override
  List<Object?> get props => [delta];
}

class AttCalToday extends AttendanceEvent {
  const AttCalToday();
}

class AttCalSitesChanged extends AttendanceEvent {
  const AttCalSitesChanged(this.siteIds);
  final List<String> siteIds;
  @override
  List<Object?> get props => [siteIds];
}

class AttCalStaffChanged extends AttendanceEvent {
  const AttCalStaffChanged(this.empIds);
  final List<String> empIds;
  @override
  List<Object?> get props => [empIds];
}

class AttCalFiltersCleared extends AttendanceEvent {
  const AttCalFiltersCleared();
}

class AttCalInactiveToggled extends AttendanceEvent {
  const AttCalInactiveToggled();
}
