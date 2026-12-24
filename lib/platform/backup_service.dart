import '../data/backup_codec.dart';
import '../data/repositories/sitepay_repository.dart';
import '../core/utils/dates.dart';
import 'clipboard_service.dart';
import 'file_service.dart';

/// Result of "Restore from file".
class RestoreOutcome {
  const RestoreOutcome.cancelled()
      : plan = null,
        error = null;
  const RestoreOutcome.error(String this.error) : plan = null;
  const RestoreOutcome.plan(RestorePlan this.plan) : error = null;
  final RestorePlan? plan;

  /// English key for `t()`.
  final String? error;
}

/// Backup / restore orchestration (web "More" sheet). The user always sees the
/// [RestorePlan] counts and confirms before [SitePayRepository.applyRestore].
class BackupService {
  BackupService(this.repo, this.files, this.clipboard);
  final SitePayRepository repo;
  final FileService files;
  final ClipboardService clipboard;

  String get fileName => backupFileName(todayStr());

  /// "Download backup file" (share sheet on mobile). Marks the backup on success.
  Future<SaveOutcome> download({bool preferShare = false}) async {
    final r = await files.saveText(fileName, repo.exportBackup(), preferShare: preferShare);
    if (r == SaveOutcome.saved || r == SaveOutcome.shared) await repo.markBackup();
    return r;
  }

  /// "Share backup (Google Drive, WhatsApp...)".
  Future<SaveOutcome> share() => download(preferShare: true);

  /// "Copy backup as text".
  Future<bool> copyText() async {
    final ok = await clipboard.copy(repo.exportBackup());
    if (ok) await repo.markBackup();
    return ok;
  }

  /// Pick a file and check it.
  Future<RestoreOutcome> pickAndPrepare() async {
    final p = await files.pickTextFile();
    if (p == null) return const RestoreOutcome.cancelled();
    if (p.error != null) return RestoreOutcome.error(p.error!);
    return prepareText(p.text!);
  }

  /// Check pasted backup text.
  RestoreOutcome prepareText(String text) {
    final plan = repo.prepareRestore(text);
    return plan.isOk ? RestoreOutcome.plan(plan) : RestoreOutcome.error(plan.error!);
  }

  /// After the user confirmed "Replace".
  void apply(RestorePlan plan) => repo.applyRestore(plan);
}
