import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/limits.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/js_compat.dart';
import '../../../data/models/estimate.dart';
import '../../../data/models/site.dart';
import '../../../data/repositories/sitepay_repository.dart';
import '../../../domain/estimates.dart';
import '../../../domain/inputs.dart';
import '../../sites/viewmodel/site_data.dart' show plainNum;

/// Which entry row / list: materials or contract items.
enum EstList { mat, con }

/// Header fields of the editor.
enum EstField { title, no, date, by, phone, clientName, clientPhone, notes, lump }

/// A row of a list (and the shape of the entry row). Numbers stay text, like
/// the web editor; `price` is the rate (materials) or the amount (contract).
class EstRow extends Equatable {
  const EstRow({this.key = '', this.kind = 'labour', this.name = '', this.qty = '', this.unit = 'nos', this.other = false, this.price = ''});
  final String key;

  /// Contract rows: `labour` | `work` | `other`.
  final String kind;
  final String name;
  final String qty;
  final String unit;

  /// Materials: the unit is free text ("Other…").
  final bool other;
  final String price;

  /// web `hasData`: anything typed.
  bool get hasData => jsTrim(name).isNotEmpty || jsTrim(qty).isNotEmpty || jsTrim(price).isNotEmpty;

  double? get qtyValue => numVal(qty);
  double? get priceValue => numVal(price);

  /// Amount of a material row = qty x rate; a contract row = its amount.
  double? amountFor(EstList l) => l == EstList.mat ? (qtyValue != null && priceValue != null ? r2(qtyValue! * priceValue!) : null) : priceValue;

  EstRow copyWith({String? key, String? kind, String? name, String? qty, String? unit, bool? other, String? price}) => EstRow(
    key: key ?? this.key,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    qty: qty ?? this.qty,
    unit: unit ?? this.unit,
    other: other ?? this.other,
    price: price ?? this.price,
  );

  /// The editable part (no key): "is the entry row the same as the row it edits?".
  List<Object?> sameAs(EstList l) => l == EstList.mat ? [name, qty, unit, other, price] : [kind, name, qty, price];

  @override
  List<Object?> get props => [key, kind, name, qty, unit, other, price];
}

/// Result of `entryError`: `name`, `num` or null.
enum EntryError { name, number }

class EstPending extends Equatable {
  const EstPending({required this.lists, required this.update});
  final List<EstList> lists;

  /// Every pending entry edits an existing row ("Update it?" instead of "Add it?").
  final bool update;
  @override
  List<Object?> get props => [lists, update];
}

class EstLive extends Equatable {
  const EstLive({required this.materials, required this.contract, required this.hasFixedPrice, required this.grand, required this.unpriced});
  final double materials;
  final double contract;
  final bool hasFixedPrice;
  final double grand;
  final int unpriced;
  @override
  List<Object?> get props => [materials, contract, hasFixedPrice, grand, unpriced];
}

class EstimateEditorState extends Equatable {
  const EstimateEditorState({
    required this.siteId,
    required this.siteName,
    required this.isContract,
    this.editingId,
    this.title = '',
    this.no = '',
    this.date = '',
    this.by = '',
    this.phone = '',
    this.clientName = '',
    this.clientPhone = '',
    this.notes = '',
    this.lump = '',
    this.mats = const [],
    this.cons = const [],
    this.matEntry = const EstRow(),
    this.conEntry = const EstRow(),
    this.matEditKey,
    this.conEditKey,
    this.matTried = false,
    this.conTried = false,
    this.tried = false,
    this.error,
    this.dirty = false,
    this.live = const EstLive(materials: 0, contract: 0, hasFixedPrice: false, grand: 0, unpriced: 0),
    this.focusMat = 0,
    this.focusCon = 0,
    this.pending,
    this.savedId,
    this.missing = false,
  });

  final String siteId;
  final String siteName;
  final bool isContract;

  /// The estimate being edited (null = new).
  final String? editingId;
  final String title;
  final String no;
  final String date;
  final String by;
  final String phone;
  final String clientName;
  final String clientPhone;
  final String notes;

  /// Fixed contract price text.
  final String lump;
  final List<EstRow> mats;
  final List<EstRow> cons;
  final EstRow matEntry;
  final EstRow conEntry;
  final String? matEditKey;
  final String? conEditKey;
  final bool matTried;
  final bool conTried;

  /// Save was attempted (red fields).
  final bool tried;

  /// English i18n key of the save error.
  final String? error;
  final bool dirty;
  final EstLive live;
  final int focusMat;
  final int focusCon;

  /// "You have an item not added yet" prompt.
  final EstPending? pending;

  /// Set once the estimate is saved (the page opens its view).
  final String? savedId;
  final bool missing;

  bool get isEdit => editingId != null;

  List<EstRow> rows(EstList l) => l == EstList.mat ? mats : cons;
  EstRow entry(EstList l) => l == EstList.mat ? matEntry : conEntry;
  String? editKey(EstList l) => l == EstList.mat ? matEditKey : conEditKey;
  bool triedEntry(EstList l) => l == EstList.mat ? matTried : conTried;
  int focus(EstList l) => l == EstList.mat ? focusMat : focusCon;

  /// 1-based number of the row being edited (0 = adding).
  int editNo(EstList l) {
    final k = editKey(l);
    if (k == null) return 0;
    return rows(l).indexWhere((r) => r.key == k) + 1;
  }

  /// Entry-row error, shown only after a failed Add.
  EntryError? entryError(EstList l) {
    if (!triedEntry(l)) return null;
    return entryErrorOf(l, entry(l));
  }

  bool listFull(EstList l) => editKey(l) == null && rows(l).length >= Limits.estRows;

  EstimateEditorState copyWith({
    String? title,
    String? no,
    String? date,
    String? by,
    String? phone,
    String? clientName,
    String? clientPhone,
    String? notes,
    String? lump,
    List<EstRow>? mats,
    List<EstRow>? cons,
    EstRow? matEntry,
    EstRow? conEntry,
    Object? matEditKey = _k,
    Object? conEditKey = _k,
    bool? matTried,
    bool? conTried,
    bool? tried,
    Object? error = _k,
    bool? dirty,
    EstLive? live,
    int? focusMat,
    int? focusCon,
    Object? pending = _k,
    String? savedId,
  }) => EstimateEditorState(
    siteId: siteId,
    siteName: siteName,
    isContract: isContract,
    editingId: editingId,
    title: title ?? this.title,
    no: no ?? this.no,
    date: date ?? this.date,
    by: by ?? this.by,
    phone: phone ?? this.phone,
    clientName: clientName ?? this.clientName,
    clientPhone: clientPhone ?? this.clientPhone,
    notes: notes ?? this.notes,
    lump: lump ?? this.lump,
    mats: mats ?? this.mats,
    cons: cons ?? this.cons,
    matEntry: matEntry ?? this.matEntry,
    conEntry: conEntry ?? this.conEntry,
    matEditKey: matEditKey == _k ? this.matEditKey : matEditKey as String?,
    conEditKey: conEditKey == _k ? this.conEditKey : conEditKey as String?,
    matTried: matTried ?? this.matTried,
    conTried: conTried ?? this.conTried,
    tried: tried ?? this.tried,
    error: error == _k ? this.error : error as String?,
    dirty: dirty ?? this.dirty,
    live: live ?? this.live,
    focusMat: focusMat ?? this.focusMat,
    focusCon: focusCon ?? this.focusCon,
    pending: pending == _k ? this.pending : pending as EstPending?,
    savedId: savedId ?? this.savedId,
    missing: missing,
  );

  @override
  List<Object?> get props => [
    siteId,
    siteName,
    isContract,
    editingId,
    title,
    no,
    date,
    by,
    phone,
    clientName,
    clientPhone,
    notes,
    lump,
    mats,
    cons,
    matEntry,
    conEntry,
    matEditKey,
    conEditKey,
    matTried,
    conTried,
    tried,
    error,
    dirty,
    live,
    focusMat,
    focusCon,
    pending,
    savedId,
    missing,
  ];
}

const Object _k = Object();

/// web `entErr`: the entry row must have a name and plain numbers.
EntryError? entryErrorOf(EstList l, EstRow x) {
  if (jsTrim(x.name).isEmpty) return EntryError.name;
  if (numBad(x.qty) || numBad(x.price)) return EntryError.number;
  return null;
}

enum AddResult { added, updated, invalid, full }

enum EditStart { started, needsDiscard }

enum SaveResult { saved, pending, invalid }

/// The estimate editor state machine (web `EstimateEditor`): header fields, ONE
/// entry row per list (materials; contract items for Contract sites) that is
/// Added to / Updated in a compact list, pending-entry prompt on Save, live
/// totals. Saving goes through `repo.saveEstimate` (web validation, numbering,
/// prefs). Estimates never touch accounting.
class EstimateEditorCubit extends Cubit<EstimateEditorState> {
  EstimateEditorCubit._(this._repo, this.existing, EstimateEditorState s, this._initial, this._seq) : super(s);

  /// New estimate for [siteId], or edit [estimateId].
  factory EstimateEditorCubit(SitePayRepository repo, {required String siteId, String? estimateId}) {
    final s = repo.state;
    Estimate? est;
    if (estimateId != null) {
      for (final e in s.estimates) {
        if (e.id == estimateId) est = e;
      }
    }
    final Site? site = s.siteById(est?.siteId ?? siteId);
    if (site == null) {
      return EstimateEditorCubit._(repo, null, EstimateEditorState(siteId: siteId, siteName: '', isContract: false, missing: true), const _Snapshot(), 0);
    }
    var seq = 0;
    EstimateEditorState st;
    if (est != null) {
      st = EstimateEditorState(
        siteId: site.id,
        siteName: site.name,
        isContract: site.isContract,
        editingId: est.id,
        title: est.title,
        no: est.no,
        date: est.date.isNotEmpty ? est.date : todayStr(),
        by: est.preparedBy,
        phone: est.phone,
        clientName: est.clientName,
        clientPhone: est.clientPhone,
        notes: est.notes,
        lump: est.contractLump != null ? plainNum(est.contractLump!) : '',
        mats: [
          for (final m in est.materials)
            EstRow(
              key: 'm${++seq}',
              name: m.name,
              qty: m.qty != null ? plainNum(m.qty!) : '',
              unit: m.unit.isNotEmpty ? m.unit : 'nos',
              other: m.unit.isNotEmpty && !estUnits.contains(m.unit),
              price: m.rate != null ? plainNum(m.rate!) : '',
            ),
        ],
        cons: [
          for (final c in est.contractItems)
            EstRow(key: 'c${++seq}', kind: c.kind, name: c.name, qty: c.qty != null ? plainNum(c.qty!) : '', price: c.amount != null ? plainNum(c.amount!) : ''),
        ],
      );
    } else {
      final p = repo.estimatePrefs();
      st = EstimateEditorState(
        siteId: site.id,
        siteName: site.name,
        isContract: site.isContract,
        title: p.title,
        no: repo.nextEstimateNo(),
        date: todayStr(),
        by: p.by,
        phone: p.phone,
        clientName: site.clientName,
        clientPhone: site.clientPhone,
      );
    }
    final init = _Snapshot.of(st);
    return EstimateEditorCubit._(repo, est, _compute(st, init), init, seq);
  }

  final SitePayRepository _repo;

  /// The estimate being edited (keeps its id / createdAt on save).
  final Estimate? existing;
  final _Snapshot _initial;
  int _seq;

  String _newKey(EstList l) => '${l == EstList.mat ? 'm' : 'c'}${++_seq}';

  /// Recompute dirty + live totals.
  EstimateEditorState _finish(EstimateEditorState s) => _compute(s, _initial);

  static EstimateEditorState _compute(EstimateEditorState s, _Snapshot initial) {
    final t = draftTotals(_draftOf(s), isContract: s.isContract);
    final live = EstLive(materials: t.mat, contract: t.contract, hasFixedPrice: t.hasLump, grand: t.grand, unpriced: t.matUn + t.conUn);
    final dirty = _Snapshot.of(s) != initial || s.matEntry.hasData || (s.isContract && s.conEntry.hasData);
    return s.copyWith(live: live, dirty: dirty);
  }

  void _put(EstimateEditorState s) => emit(_finish(s));

  EstimateDraft _draft(EstimateEditorState s) => _draftOf(s);

  static EstimateDraft _draftOf(EstimateEditorState s) => EstimateDraft(
    title: s.title,
    no: s.no,
    date: s.date,
    by: s.by,
    phone: s.phone,
    clientName: s.clientName,
    clientPhone: s.clientPhone,
    notes: s.notes,
    lump: s.lump,
    mats: [for (final m in s.mats) EstMaterialDraft(name: m.name, qty: m.qty, unit: m.unit, rate: m.price)],
    cons: [for (final c in s.cons) EstContractDraft(kind: c.kind, name: c.name, qty: c.qty, amount: c.price)],
  );

  // ----------------------------------------------------------- header ----

  void setField(EstField f, String v) {
    final s = state;
    _put(switch (f) {
      EstField.title => s.copyWith(title: v, error: null),
      EstField.no => s.copyWith(no: v, error: null),
      EstField.date => s.copyWith(date: v, error: null),
      EstField.by => s.copyWith(by: v),
      EstField.phone => s.copyWith(phone: v),
      EstField.clientName => s.copyWith(clientName: v),
      EstField.clientPhone => s.copyWith(clientPhone: v),
      EstField.notes => s.copyWith(notes: v),
      EstField.lump => s.copyWith(lump: v, error: null),
    });
  }

  // ------------------------------------------------------- entry row ----

  EstRow _blank(EstList l) => const EstRow();

  void _setEntry(EstList l, EstRow e) => _put(l == EstList.mat ? state.copyWith(matEntry: e, error: null) : state.copyWith(conEntry: e, error: null));

  void setName(EstList l, String v) => _setEntry(l, state.entry(l).copyWith(name: v));
  void setQty(EstList l, String v) => _setEntry(l, state.entry(l).copyWith(qty: v));
  void setPrice(EstList l, String v) => _setEntry(l, state.entry(l).copyWith(price: v));
  void setKind(EstList l, String v) => _setEntry(l, state.entry(l).copyWith(kind: v));

  /// Unit select: a known unit, or `other` for free text.
  void setUnit(String v) {
    final e = state.matEntry;
    _setEntry(EstList.mat, v == 'other' ? e.copyWith(other: true, unit: '') : e.copyWith(other: false, unit: v));
  }

  void setOtherUnit(String v) => _setEntry(EstList.mat, state.matEntry.copyWith(unit: v));

  EstimateEditorState _resetEntry(EstimateEditorState s, EstList l) =>
      l == EstList.mat ? s.copyWith(matEntry: _blank(l), matEditKey: null, matTried: false) : s.copyWith(conEntry: _blank(l), conEditKey: null, conTried: false);

  EstimateEditorState _applyEntry(EstimateEditorState s, EstList l) {
    final x = s.entry(l);
    final k = s.editKey(l);
    final rows = s.rows(l);
    final next = k != null
        ? [
            for (final r in rows)
              if (r.key == k) x.copyWith(key: k) else r,
          ]
        : [...rows, x.copyWith(key: _newKey(l))];
    return l == EstList.mat ? s.copyWith(mats: next) : s.copyWith(cons: next);
  }

  EstimateEditorState _bumpFocus(EstimateEditorState s, EstList l) => l == EstList.mat ? s.copyWith(focusMat: s.focusMat + 1) : s.copyWith(focusCon: s.focusCon + 1);

  /// Add (or Update, when editing a row) what is typed in the entry row, then
  /// clear it and refocus the name. Enter = Add.
  AddResult addEntry(EstList l) {
    final s = state;
    if (entryErrorOf(l, s.entry(l)) != null) {
      var n = l == EstList.mat ? s.copyWith(matTried: true) : s.copyWith(conTried: true);
      if (jsTrim(s.entry(l).name).isEmpty) n = _bumpFocus(n, l);
      _put(n);
      return AddResult.invalid;
    }
    if (s.listFull(l)) return AddResult.full;
    final editing = s.editKey(l) != null;
    _put(_bumpFocus(_resetEntry(_applyEntry(s, l), l), l));
    return editing ? AddResult.updated : AddResult.added;
  }

  /// Is something typed in the entry row that is not in the list (or an edit not applied)?
  bool entryPending(EstList l, [EstimateEditorState? st]) {
    final s = st ?? state;
    final x = s.entry(l);
    if (!x.hasData) return false;
    final k = s.editKey(l);
    if (k != null) {
      final r = s.rows(l).where((q) => q.key == k).firstOrNull;
      return r == null || !_same(l, x, r);
    }
    return true;
  }

  bool _same(EstList l, EstRow a, EstRow b) {
    final x = a.sameAs(l), y = b.sameAs(l);
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// Load a row into the entry row. When the entry row holds something else
  /// that is not added yet, nothing happens and `needsDiscard` is returned:
  /// confirm, then call [forceEdit].
  EditStart startEdit(EstList l, String key) {
    if (state.editKey(l) != key && entryPending(l)) return EditStart.needsDiscard;
    forceEdit(l, key);
    return EditStart.started;
  }

  void forceEdit(EstList l, String key) {
    final r = state.rows(l).where((q) => q.key == key).firstOrNull;
    if (r == null) return;
    final s = state;
    _put(
      _bumpFocus(
        l == EstList.mat
            ? s.copyWith(
                matEntry: r.copyWith(key: ''),
                matEditKey: key,
                matTried: false,
              )
            : s.copyWith(
                conEntry: r.copyWith(key: ''),
                conEditKey: key,
                conTried: false,
              ),
        l,
      ),
    );
  }

  /// "Cancel edit": clear the entry row, leave the list untouched.
  void cancelEdit(EstList l) => _put(_resetEntry(state, l));

  /// Remove a row (the view confirmed). Resets the entry row when it was editing it.
  void removeRow(EstList l, String key) {
    final s = state;
    var n = l == EstList.mat ? s.copyWith(mats: s.mats.where((r) => r.key != key).toList()) : s.copyWith(cons: s.cons.where((r) => r.key != key).toList());
    if (s.editKey(l) == key) n = _resetEntry(n, l);
    _put(n);
  }

  // ------------------------------------------------------------- save ----

  List<EstList> get _lists => state.isContract ? const [EstList.mat, EstList.con] : const [EstList.mat];

  /// Save. When an entry row still holds something, the state gets a
  /// [EstimateEditorState.pending] prompt instead ("Add it?" / "Update it?");
  /// answer with [resolvePending].
  SaveResult save() => _save(skipPending: false);

  SaveResult _save({required bool skipPending}) {
    var s = state;
    if (!skipPending) {
      final pl = _lists.where((l) => entryPending(l)).toList();
      if (pl.isNotEmpty) {
        _put(
          s.copyWith(
            pending: EstPending(lists: pl, update: pl.every((l) => s.editKey(l) != null)),
          ),
        );
        return SaveResult.pending;
      }
    }
    s = state.copyWith(tried: true, pending: null);
    final r = _repo.saveEstimate(_draft(s), siteId: s.siteId, existing: existing);
    if (!r.isOk) {
      _put(s.copyWith(error: r.error));
      return SaveResult.invalid;
    }
    emit(s.copyWith(error: null, savedId: r.value!.id, dirty: false));
    return SaveResult.saved;
  }

  /// Answer of the pending-entry prompt: add / update the entries and save, or
  /// discard them and save. Returns [SaveResult.invalid] when an entry itself is
  /// invalid (the entry row shows its error, nothing is saved).
  SaveResult resolvePending({required bool add}) {
    final p = state.pending;
    if (p == null) return SaveResult.invalid;
    var s = state.copyWith(pending: null);
    if (add) {
      final bad = p.lists.where((l) => entryErrorOf(l, s.entry(l)) != null).toList();
      if (bad.isNotEmpty) {
        for (final l in bad) {
          s = l == EstList.mat ? s.copyWith(matTried: true) : s.copyWith(conTried: true);
        }
        _put(_bumpFocus(s, bad.first));
        return SaveResult.invalid;
      }
      for (final l in p.lists) {
        s = _resetEntry(_applyEntry(s, l), l);
      }
    } else {
      for (final l in p.lists) {
        s = _resetEntry(s, l);
      }
    }
    _put(s);
    return _save(skipPending: true);
  }

  void dismissPending() => _put(state.copyWith(pending: null));
}

/// Comparable snapshot of what the user can change (web `dirty` check).
class _Snapshot extends Equatable {
  const _Snapshot({this.fields = const [], this.mats = const [], this.cons = const []});
  final List<String> fields;
  final List<EstRow> mats;
  final List<EstRow> cons;

  factory _Snapshot.of(EstimateEditorState s) =>
      _Snapshot(fields: [s.title, s.no, s.date, s.by, s.phone, s.clientName, s.clientPhone, s.notes, s.lump], mats: s.mats, cons: s.cons);

  @override
  List<Object?> get props => [fields, mats, cons];
}
