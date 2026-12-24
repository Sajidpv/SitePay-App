import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sitepay/core/storage/key_value_store.dart';
import 'package:sitepay/data/backup_codec.dart';
import 'package:sitepay/data/repositories/sitepay_repository.dart';
import 'package:sitepay/platform/backup_service.dart';
import 'package:sitepay/platform/file_service.dart';
import 'package:sitepay/platform/share_service.dart';

import 'support/fakes.dart';
import 'support/golden_support.dart';

void main() {
  setUp(freezeWorld);

  group('WhatsApp link', () {
    test('wa.me with the text percent-encoded', () {
      final u = whatsAppUri('Hello ₹1,000 & more\nline 2');
      expect(u.host, 'wa.me');
      expect(u.queryParameters['text'], 'Hello ₹1,000 & more\nline 2');
    });
    test('long text is cut like the web (maxLen - 20 chars + newline + ellipsis)', () {
      final u = whatsAppUri('x' * 5000);
      expect(u.queryParameters['text'], '${'x' * 3480}\n…');
      final r = whatsAppUri('y' * 2000, maxLen: 1500);
      expect(r.queryParameters['text'], '${'y' * 1480}\n…');
      expect(whatsAppUri('short').queryParameters['text'], 'short');
    });
  });

  group('BackupService', () {
    Future<(BackupService, SitePayRepository, FakeFiles, FakeClipboard)> make() async {
      final store = MemoryKeyValueStore();
      await store.setString('sitepay_v1', File('test/fixtures/st_state.json').readAsStringSync());
      final repo = await SitePayRepository.open(store, debounce: Duration.zero);
      final files = FakeFiles();
      final clip = FakeClipboard();
      return (BackupService(repo, files, clip), repo, files, clip);
    }

    test('download saves sitepay-backup-<today>.json and marks the backup', () async {
      final (svc, repo, files, _) = await make();
      expect(await svc.download(), SaveOutcome.saved);
      expect(files.saved.single, 'sitepay-backup-2026-12-20.json');
      expect(files.texts[files.saved.single], repo.exportBackup());
      expect(repo.backupMeta.lastBackup, '2026-12-20');
      expect(repo.backupMeta.dirty, 0);
    });

    test('a cancelled save does not mark the backup', () async {
      final (svc, repo, files, _) = await make();
      files.outcome = SaveOutcome.cancel;
      await svc.download();
      expect(repo.backupMeta.lastBackup, '');
    });

    test('copy text puts the backup on the clipboard', () async {
      final (svc, repo, _, clip) = await make();
      expect(await svc.copyText(), isTrue);
      expect(clip.last, repo.exportBackup());
      expect((jsonDecode(clip.last!) as Map)['version'], 1);
    });

    test('restore: pick -> plan -> apply', () async {
      final (svc, repo, files, _) = await make();
      final backup = repo.exportBackup();
      repo.deleteSite('s1');
      files.toPick = PickedText.text(backup, backup.length);
      final out = await svc.pickAndPrepare();
      expect(out.plan!.isOk, isTrue);
      svc.apply(out.plan!);
      expect(repo.state.sites.length, 3);
    });

    test('restore: cancelled pick, unreadable file, wrong file', () async {
      final (svc, repo, files, _) = await make();
      expect((await svc.pickAndPrepare()).plan, isNull);
      files.toPick = const PickedText.error(RestoreError.unreadable);
      expect((await svc.pickAndPrepare()).error, RestoreError.unreadable);
      expect(svc.prepareText('{"nope":1}').error, RestoreError.notBackup);
      expect(repo.state.sites.length, 3);
    });
  });
}
