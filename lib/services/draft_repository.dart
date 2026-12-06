import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/complaint_draft.dart';

/// The ONLY place that reads/writes drafts on the phone.
/// One instance + an in-memory list = no two parts of the app can
/// overwrite each other's changes.
class DraftRepository extends GetxService {
  static const _key = 'complaint_drafts_v1';

  final drafts = <ComplaintDraft>[].obs;

  late final SharedPreferences _prefs;
  late final Directory _imagesDir;

  Future<DraftRepository> init() async {
    _prefs = await SharedPreferences.getInstance();

    final docs = await getApplicationDocumentsDirectory();
    _imagesDir = Directory('${docs.path}/complaint_drafts');
    if (!await _imagesDir.exists()) await _imagesDir.create(recursive: true);

    final loaded = <ComplaintDraft>[];
    for (final raw in _prefs.getStringList(_key) ?? <String>[]) {
      try {
        loaded.add(ComplaintDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (_) {
        // a corrupted entry must never crash the app at startup
      }
    }
    // If the app was killed mid-upload, the draft is stuck on "uploading".
    for (final d in loaded) {
      if (d.status == DraftStatus.uploading) d.status = DraftStatus.pending;
    }
    drafts.assignAll(loaded);
    return this;
  }

  Future<void> _persist() => _prefs.setStringList(
    _key,
    drafts.map((d) => jsonEncode(d.toJson())).toList(),
  );

  /// Copies the picked photo out of the temporary cache (the OS may delete
  /// the cache at any time) and returns the stored file name.
  Future<String> saveImage(File source, String draftId) async {
    final name = '$draftId.jpg';
    await source.copy('${_imagesDir.path}/$name');
    return name;
  }

  File? imageFile(ComplaintDraft d) => d.imageFileName == null
      ? null
      : File('${_imagesDir.path}/${d.imageFileName}');

  List<ComplaintDraft> forUser(String uid) =>
      drafts.where((d) => d.studentId == uid).toList();

  Future<void> add(ComplaintDraft d) async {
    drafts.add(d);
    await _persist();
  }

  /// Call after changing fields of a draft.
  Future<void> save(ComplaintDraft d) async {
    drafts.refresh();
    await _persist();
  }

  Future<void> remove(ComplaintDraft d) async {
    drafts.remove(d);
    await _persist();
    final f = imageFile(d);
    if (f != null && await f.exists()) await f.delete();
  }
}