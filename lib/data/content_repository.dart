import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'categories_data.dart';
import 'exam_scope.dart';
import 'extended_data.dart';
import 'models.dart';
import 'more_questions.dart';
import 'pdf_reference_data.dart';

/// Icons a category can show. The database stores an icon's code point, which
/// is matched to one of these constant icons: release builds can only shrink
/// the icon font when every icon is a constant, not built from a runtime number.
const List<IconData> _categoryIcons = <IconData>[
  Icons.menu_book,
  Icons.report,
  Icons.traffic,
  Icons.add_road,
  Icons.directions_car,
  Icons.alt_route,
  Icons.health_and_safety,
];
final Map<int, IconData> _categoryIconByCode = <int, IconData>{
  for (final IconData icon in _categoryIcons) icon.codePoint: icon,
};
IconData _categoryIcon(Object? code) =>
    _categoryIconByCode[code is num ? code.toInt() : null] ??
    Icons.category_outlined;

/// Konti yinjiye n'umwirondoro wayo ubitswe muri Supabase (user metadata).
typedef SignedInAccount = ({
  String name,
  String email,
  String phone,
  String district,
  String licenseCategory,
  int avatarColor,
});

/// Offline-first content store. Bundled content is written to SQLite once;
/// when Supabase is configured, published rows refresh that local cache.
class ContentRepository {
  ContentRepository._();

  static final ContentRepository instance = ContentRepository._();
  final Random _random = Random();
  Database? _db;
  Future<void> _progressQueue = Future<void>.value();
  List<LearnCategory> _categories = learnCategories;
  List<Question> _all = <Question>[
    ...vehicleQuestions,
    ...drivingQuestions,
    ...moreQuestions,
    ...pdfQuestionBank,
  ];

  List<LearnCategory> get categories => _categories;
  List<Question> get allQuestions => _all;
  List<Question> get examQuestions => _all.where(isExamQuestion).toList();
  List<AppNotification> _notifications = const <AppNotification>[];

  /// Changes whenever the messages do, so the bell can update itself.
  final ValueNotifier<int> messagesVersion = ValueNotifier<int>(0);
  List<AppNotification> get notifications =>
      _notifications.where((n) => !n.isExpired).toList();
  List<Lesson> get allLessons => <Lesson>[
        for (final c in _categories) ...c.lessons,
      ];
  int get totalLessons => allLessons.length;

  /// Load local content before the UI starts. Network refresh is bounded and
  /// failures leave the bundled/SQLite copy available for offline use.
  Future<void> initialize() async {
    if (!kIsWeb) {
      try {
        final dir = await getDatabasesPath();
        var refreshBundledContent = false;
        _db = await openDatabase(
          p.join(dir, 'amategeko_content.db'),
          version: 8,
          onCreate: (db, _) async {
            await db.execute(
                'CREATE TABLE categories (id TEXT PRIMARY KEY, title TEXT, subtitle TEXT, icon_code INTEGER, icon_font TEXT, icon_package TEXT, color INTEGER, soft_color INTEGER, sort_order INTEGER)');
            await db.execute(
                'CREATE TABLE lessons (id TEXT PRIMARY KEY, category_id TEXT, title TEXT, minutes INTEGER, sort_order INTEGER, is_extra INTEGER, audio_path TEXT)');
            await db.execute(
                'CREATE TABLE sections (id TEXT PRIMARY KEY, lesson_id TEXT, position INTEGER, heading TEXT, body TEXT, sign_type TEXT, sign_label TEXT, image_path TEXT)');
            await db.execute(
                'CREATE TABLE questions (id TEXT PRIMARY KEY, category_id TEXT, prompt TEXT, explanation TEXT, sign_type TEXT, sign_label TEXT, image_path TEXT, is_exam_question INTEGER, sort_order INTEGER, number INTEGER, audio_path TEXT)');
            await db.execute(
                'CREATE TABLE options (id TEXT PRIMARY KEY, question_id TEXT, position INTEGER, option_text TEXT, is_correct INTEGER)');
            await _createProgressTables(db);
            await _createNotificationsTable(db);
            await _createSettingsTable(db);
          },
          onUpgrade: (db, oldVersion, _) async {
            if (oldVersion < 2) await _createProgressTables(db);
            if (oldVersion < 3) {
              await db
                  .execute('ALTER TABLE sections ADD COLUMN image_path TEXT');
              await db
                  .execute('ALTER TABLE questions ADD COLUMN image_path TEXT');
            }
            if (oldVersion < 4) refreshBundledContent = true;
            if (oldVersion < 5) await _createNotificationsTable(db);
            if (oldVersion < 6) await _createSettingsTable(db);
            if (oldVersion < 7) {
              await db
                  .execute('ALTER TABLE questions ADD COLUMN number INTEGER');
            }
            if (oldVersion < 8) {
              await db
                  .execute('ALTER TABLE lessons ADD COLUMN audio_path TEXT');
              await db
                  .execute('ALTER TABLE questions ADD COLUMN audio_path TEXT');
            }
          },
        );
        if (refreshBundledContent) {
          await _replaceSqlite(_categories, _all);
        } else {
          await _seedSqliteIfEmpty();
        }
        await _loadSqlite();
        await _loadCachedNotifications();
        await _loadSettings();
      } catch (_) {
        // Keep bundled content on unsupported devices or a corrupt old cache.
      }
    }
    await Future.wait<void>(<Future<void>>[
      _refreshFromSupabase(),
      refreshNotifications(),
    ]);
  }

  Future<void> _createSettingsTable(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
  }

  final Map<String, String> _settings = <String, String>{};

  /// A preference saved on this phone (e.g. the theme), read once at launch.
  String? setting(String key) => _settings[key];

  Future<void> saveSetting(String key, String value) async {
    _settings[key] = value;
    final db = _db;
    if (db == null) return;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Web address of a recording in the "audio" bucket, or null when there is
  /// no recording (the listen button is then hidden).
  String? audioUrl(String? path) {
    if (path == null || path.isEmpty || !_supabaseConfigured) return null;
    try {
      return Supabase.instance.client.storage.from('audio').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  /// Questions this phone already reported, so the button can show "sent".
  Set<String> get _reportedQuestions {
    final raw = _settings['reported_questions'];
    if (raw == null) return <String>{};
    try {
      return (jsonDecode(raw) as List<dynamic>).cast<String>().toSet();
    } catch (_) {
      return <String>{};
    }
  }

  bool hasReported(String questionId) =>
      _reportedQuestions.contains(questionId);

  /// Sends a learner's report about a question to the admin dashboard (Raporo).
  Future<void> reportQuestion({
    required String questionId,
    required String reason,
    String? comment,
  }) async {
    final text = comment?.trim() ?? '';
    try {
      await Supabase.instance.client.from('question_reports').insert({
        'question_id': questionId,
        'reason': reason,
        if (text.isNotEmpty) 'comment': text,
      });
    } on PostgrestException catch (error) {
      // This learner already has an open report on it: treat it as sent.
      if (error.code != '23505') rethrow;
    }
    await saveSetting('reported_questions',
        jsonEncode(<String>[..._reportedQuestions, questionId]));
  }

  Future<void> _loadSettings() async {
    final db = _db;
    if (db == null) return;
    for (final row in await db.query('settings')) {
      _settings[row['key'] as String] = row['value'] as String;
    }
  }

  Future<void> _createNotificationsTable(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS notifications (id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL, icon TEXT, date_ms INTEGER, expires_ms INTEGER)');
  }

  /// Fetches published, unexpired announcements; keeps the cached copy offline.
  Future<void> refreshNotifications() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || key.isEmpty) return;
    try {
      final List<Map<String, dynamic>> rows = await Supabase.instance.client
          .from('notifications')
          .select('id, title, body, icon, published_at, created_at, expires_at')
          .eq('published', true)
          .order('published_at', ascending: false)
          .limit(50)
          .timeout(const Duration(seconds: 8));
      final items = rows
          .map((r) => AppNotification(
                id: r['id'] as String,
                title: r['title'] as String,
                body: r['body'] as String,
                iconKey: r['icon'] as String? ?? 'info',
                date: DateTime.tryParse(
                        (r['published_at'] ?? r['created_at']) as String? ?? '')
                    ?.toLocal(),
                expiresAt: DateTime.tryParse(r['expires_at'] as String? ?? '')
                    ?.toLocal(),
              ))
          .where((n) => !n.isExpired)
          .toList();
      _notifications = items;
      messagesVersion.value++;
      await _storeNotifications(items);
    } catch (error) {
      debugPrint('Notifications sync failed; using cached messages ($error).');
    }
  }

  Future<void> _loadCachedNotifications() async {
    final db = _db;
    if (db == null) return;
    final rows = await db.query('notifications', orderBy: 'date_ms DESC');
    DateTime? fromMs(Object? ms) =>
        ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
    _notifications = rows
        .map((r) => AppNotification(
              id: r['id'] as String,
              title: r['title'] as String,
              body: r['body'] as String,
              iconKey: r['icon'] as String? ?? 'info',
              date: fromMs(r['date_ms']),
              expiresAt: fromMs(r['expires_ms']),
            ))
        .toList();
  }

  Future<void> _storeNotifications(List<AppNotification> items) async {
    final db = _db;
    if (db == null) return;
    await db.transaction((tx) async {
      await tx.delete('notifications');
      for (final n in items) {
        await tx.insert('notifications', {
          'id': n.id,
          'title': n.title,
          'body': n.body,
          'icon': n.iconKey,
          'date_ms': n.date?.millisecondsSinceEpoch,
          'expires_ms': n.expiresAt?.millisecondsSinceEpoch,
        });
      }
    });
  }

  Future<void> _createProgressTables(DatabaseExecutor db) async {
    await db.execute(
        'CREATE TABLE IF NOT EXISTS completed_lessons (lesson_id TEXT PRIMARY KEY)');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS bookmarks (kind TEXT NOT NULL, item_id TEXT NOT NULL, PRIMARY KEY(kind, item_id))');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS question_stats (category_id TEXT PRIMARY KEY, answered INTEGER NOT NULL, correct INTEGER NOT NULL)');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS wrong_questions (question_id TEXT PRIMARY KEY)');
    await db.execute(
        'CREATE TABLE IF NOT EXISTS exam_history (id INTEGER PRIMARY KEY AUTOINCREMENT, date_ms INTEGER NOT NULL, payload TEXT NOT NULL)');
  }

  /// Removes this device's saved progress, e.g. after the account is deleted.
  Future<void> clearLocalProgress() async {
    try {
      await _progressQueue;
    } catch (_) {
      // A failed earlier save does not matter: everything is being removed.
    }
    final db = _db;
    if (db == null) return;
    await db.transaction((tx) async {
      for (final table in [
        'completed_lessons',
        'bookmarks',
        'question_stats',
        'wrong_questions',
        'exam_history'
      ]) {
        await tx.delete(table);
      }
    });
  }

  static const bool _supabaseConfigured =
      String.fromEnvironment('SUPABASE_URL') != '' &&
          String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY') != '';

  /// The learner whose Supabase session is saved on this device, so the app
  /// can reopen signed in. Works offline: the session is stored on the phone.
  SignedInAccount? get signedInAccount {
    if (!_supabaseConfigured) return null;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return null;
      final meta = user.userMetadata ?? const <String, dynamic>{};
      // Metadata can be edited by hand in Supabase, so read it defensively.
      String text(String key) {
        final value = meta[key];
        return value is String ? value.trim() : '';
      }

      final name = text('full_name');
      final license = text('license_category');
      final avatar = meta['avatar_color'];
      return (
        name: name.isEmpty ? 'Umukoresha' : name,
        email: user.email ?? '',
        phone: text('phone'),
        district: text('district'),
        licenseCategory: license.isEmpty ? 'B' : license,
        avatarColor: avatar is num ? avatar.toInt() : 0,
      );
    } catch (_) {
      return null; // Supabase did not initialise (e.g. first launch offline).
    }
  }

  /// Saves the profile in the learner's Supabase account, so it follows them
  /// to any phone they sign in on.
  Future<void> saveProfile({
    required String name,
    required String phone,
    required String district,
    required String licenseCategory,
    required int avatarColor,
  }) async {
    await Supabase.instance.client.auth.updateUser(UserAttributes(
      data: <String, dynamic>{
        'full_name': name,
        'phone': phone,
        'district': district,
        'license_category': licenseCategory,
        'avatar_color': avatarColor,
      },
    ));
  }

  /// Fires when Supabase ends the session: sign-out, an expired or revoked
  /// login, a suspended account, or an account deleted by an admin.
  Stream<void> get signedOutEvents {
    if (!_supabaseConfigured) return const Stream<void>.empty();
    try {
      return Supabase.instance.client.auth.onAuthStateChange
          .where((AuthState s) => s.event == AuthChangeEvent.signedOut)
          .map((_) {});
    } catch (_) {
      return const Stream<void>.empty();
    }
  }

  /// Ends the Supabase session so progress stops syncing to that account.
  Future<void> signOutRemote() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || key.isEmpty) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (error) {
      debugPrint('Supabase sign-out failed: $error');
    }
  }

  Future<Map<String, dynamic>> loadProgress() async {
    final db = _db;
    if (db == null) return <String, dynamic>{};
    final completed = await db.query('completed_lessons');
    final bookmarks = await db.query('bookmarks');
    final stats = await db.query('question_stats');
    final wrong = await db.query('wrong_questions');
    final history = await db.query('exam_history', orderBy: 'date_ms DESC');
    return <String, dynamic>{
      'completedLessons':
          completed.map((r) => r['lesson_id'] as String).toList(),
      'bookmarkedLessons': bookmarks
          .where((r) => r['kind'] == 'lesson')
          .map((r) => r['item_id'] as String)
          .toList(),
      'bookmarkedQuestions': bookmarks
          .where((r) => r['kind'] == 'question')
          .map((r) => r['item_id'] as String)
          .toList(),
      'answeredByCategory': <String, int>{
        for (final row in stats)
          row['category_id'] as String: row['answered'] as int,
      },
      'correctByCategory': <String, int>{
        for (final row in stats)
          row['category_id'] as String: row['correct'] as int,
      },
      'wrongQuestions': wrong.map((r) => r['question_id'] as String).toList(),
      'examResults': history
          .map((r) => _examResultFromJson(
              jsonDecode(r['payload'] as String) as Map<String, dynamic>))
          .toList(),
    };
  }

  /// Pull a user's cloud snapshot and merge additive progress into this device.
  /// Bookmark state follows the cloud snapshot so removals sync as well.
  Future<Map<String, dynamic>?> syncProgressWithSupabase() async {
    final db = _db;
    if (db == null) return null;
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return null;
      final row = await client
          .from('user_progress')
          .select('progress')
          .eq('user_id', user.id)
          .maybeSingle();
      final local = await loadProgress();
      final cloud = row?['progress'];
      if (cloud is Map) {
        final remote = Map<String, dynamic>.from(cloud);
        final merged = _mergeProgress(local, remote);
        await _storeProgressSnapshot(merged);
        await client.from('user_progress').upsert({
          'user_id': user.id,
          'progress': _progressJson(merged),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
        return merged;
      }
      await client.from('user_progress').upsert({
        'user_id': user.id,
        'progress': _progressJson(local),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      return local;
    } catch (error) {
      debugPrint(
          'Progress cloud sync failed; keeping offline progress ($error).');
      return null;
    }
  }

  Future<void> pushProgressSnapshot() {
    _progressQueue = _progressQueue.then((_) async {
      try {
        final client = Supabase.instance.client;
        final user = client.auth.currentUser;
        if (user == null) return;
        final progress = await loadProgress();
        await client.from('user_progress').upsert({
          'user_id': user.id,
          'progress': _progressJson(progress),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      } catch (error) {
        debugPrint(
            'Progress upload failed; it will remain on this device ($error).');
      }
    });
    return _progressQueue;
  }

  Map<String, dynamic> _progressJson(Map<String, dynamic> progress) =>
      <String, dynamic>{
        'completedLessons': progress['completedLessons'] ?? <String>[],
        'bookmarkedLessons': progress['bookmarkedLessons'] ?? <String>[],
        'bookmarkedQuestions': progress['bookmarkedQuestions'] ?? <String>[],
        'answeredByCategory': progress['answeredByCategory'] ?? <String, int>{},
        'correctByCategory': progress['correctByCategory'] ?? <String, int>{},
        'wrongQuestions': progress['wrongQuestions'] ?? <String>[],
        'examResults': (progress['examResults'] as List<ExamResult>? ?? [])
            .map(_examResultToJson)
            .toList(),
      };

  Map<String, dynamic> _mergeProgress(
      Map<String, dynamic> local, Map<String, dynamic> remote) {
    List<String> union(String key) => <String>{
          ...((local[key] as List<dynamic>?)?.cast<String>() ?? []),
          ...((remote[key] as List<dynamic>?)?.cast<String>() ?? []),
        }.toList();
    Map<String, int> maxCounts(String key) {
      final a = Map<String, dynamic>.from(local[key] as Map? ?? {});
      final b = Map<String, dynamic>.from(remote[key] as Map? ?? {});
      return <String, int>{
        for (final id in <String>{...a.keys, ...b.keys})
          id: ((a[id] as num?)?.toInt() ?? 0)
              .clamp((b[id] as num?)?.toInt() ?? 0, 0x7fffffff),
      };
    }

    final exams = <String, Map<String, dynamic>>{};
    for (final raw in <dynamic>[
      ...((local['examResults'] as List<dynamic>?) ?? []),
      ...((remote['examResults'] as List<dynamic>?) ?? []),
    ]) {
      final json = raw is ExamResult
          ? _examResultToJson(raw)
          : Map<String, dynamic>.from(raw as Map);
      exams[json['date'] as String] = json;
    }
    return <String, dynamic>{
      'completedLessons': union('completedLessons'),
      'bookmarkedLessons': remote.containsKey('bookmarkedLessons')
          ? (remote['bookmarkedLessons'] as List<dynamic>).cast<String>()
          : union('bookmarkedLessons'),
      'bookmarkedQuestions': remote.containsKey('bookmarkedQuestions')
          ? (remote['bookmarkedQuestions'] as List<dynamic>).cast<String>()
          : union('bookmarkedQuestions'),
      'answeredByCategory': maxCounts('answeredByCategory'),
      'correctByCategory': maxCounts('correctByCategory'),
      'wrongQuestions': union('wrongQuestions'),
      'examResults': exams.values.map(_examResultFromJson).toList()
        ..sort((a, b) => b.date.compareTo(a.date)),
    };
  }

  Future<void> _storeProgressSnapshot(Map<String, dynamic> snapshot) async {
    final db = _db;
    if (db == null) return;
    await db.transaction((tx) async {
      await tx.delete('completed_lessons');
      await tx.delete('bookmarks');
      await tx.delete('question_stats');
      await tx.delete('wrong_questions');
      await tx.delete('exam_history');
      for (final id
          in (snapshot['completedLessons'] as List<dynamic>).cast<String>()) {
        await tx.insert('completed_lessons', {'lesson_id': id});
      }
      for (final kind in ['lesson', 'question']) {
        final key =
            kind == 'lesson' ? 'bookmarkedLessons' : 'bookmarkedQuestions';
        for (final id in (snapshot[key] as List<dynamic>).cast<String>()) {
          await tx.insert('bookmarks', {'kind': kind, 'item_id': id});
        }
      }
      final answered =
          Map<String, int>.from(snapshot['answeredByCategory'] as Map);
      final correct =
          Map<String, int>.from(snapshot['correctByCategory'] as Map);
      for (final id in <String>{...answered.keys, ...correct.keys}) {
        await tx.insert('question_stats', {
          'category_id': id,
          'answered': answered[id] ?? 0,
          'correct': correct[id] ?? 0,
        });
      }
      for (final id
          in (snapshot['wrongQuestions'] as List<dynamic>).cast<String>()) {
        await tx.insert('wrong_questions', {'question_id': id});
      }
      for (final result in (snapshot['examResults'] as List<ExamResult>)) {
        await tx.insert('exam_history', {
          'date_ms': result.date.millisecondsSinceEpoch,
          'payload': jsonEncode(_examResultToJson(result)),
        });
      }
    });
  }

  Future<void> saveCompletedLesson(String id, bool completed) async {
    final db = _db;
    if (db == null) return;
    if (completed) {
      await db.insert('completed_lessons', {'lesson_id': id},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db
          .delete('completed_lessons', where: 'lesson_id = ?', whereArgs: [id]);
    }
  }

  Future<void> saveBookmark(String kind, String id, bool bookmarked) async {
    final db = _db;
    if (db == null) return;
    if (bookmarked) {
      await db.insert('bookmarks', {'kind': kind, 'item_id': id},
          conflictAlgorithm: ConflictAlgorithm.ignore);
    } else {
      await db.delete('bookmarks',
          where: 'kind = ? AND item_id = ?', whereArgs: [kind, id]);
    }
  }

  Future<void> saveQuestionAnswer(Question question, bool correct) async {
    final db = _db;
    if (db == null) return;
    await db.transaction((tx) async {
      await tx.rawInsert(
        'INSERT INTO question_stats(category_id, answered, correct) VALUES(?, 1, ?) '
        'ON CONFLICT(category_id) DO UPDATE SET answered = answered + 1, correct = correct + excluded.correct',
        [question.categoryId, correct ? 1 : 0],
      );
      if (correct) {
        await tx.delete('wrong_questions',
            where: 'question_id = ?', whereArgs: [question.id]);
      } else {
        await tx.insert('wrong_questions', {'question_id': question.id},
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    });
  }

  Future<void> saveExamResult(ExamResult result) async {
    final db = _db;
    if (db == null) return;
    final payload = jsonEncode(_examResultToJson(result));
    await db.transaction((tx) async {
      await tx.insert('exam_history', {
        'date_ms': result.date.millisecondsSinceEpoch,
        'payload': payload,
      });
      for (var i = 0; i < result.questions.length; i++) {
        final answer = result.answers[i];
        if (answer == null) continue;
        final question = result.questions[i];
        final correct = result.isCorrect(i);
        await tx.rawInsert(
          'INSERT INTO question_stats(category_id, answered, correct) VALUES(?, 1, ?) '
          'ON CONFLICT(category_id) DO UPDATE SET answered = answered + 1, correct = correct + excluded.correct',
          [question.categoryId, correct ? 1 : 0],
        );
        if (correct) {
          await tx.delete('wrong_questions',
              where: 'question_id = ?', whereArgs: [question.id]);
        } else {
          await tx.insert('wrong_questions', {'question_id': question.id},
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
  }

  Map<String, dynamic> _examResultToJson(ExamResult result) =>
      <String, dynamic>{
        'date': result.date.toIso8601String(),
        'timeUsedMs': result.timeUsed.inMilliseconds,
        'passScore': result.passScore,
        'answers': result.answers,
        'questions': result.questions
            .map((q) => <String, dynamic>{
                  'id': q.id,
                  'categoryId': q.categoryId,
                  'text': q.text,
                  'options': q.options,
                  'correctIndex': q.correctIndex,
                  'explanation': q.explanation,
                  'sign': q.sign?.name,
                  'signLabel': q.signLabel,
                  'imagePath': q.imagePath,
                  'isExamQuestion': q.isExamQuestion,
                  'number': q.number,
                })
            .toList(),
      };

  ExamResult _examResultFromJson(Map<String, dynamic> json) => ExamResult(
        date: DateTime.parse(json['date'] as String),
        timeUsed: Duration(milliseconds: json['timeUsedMs'] as int),
        passScore: json['passScore'] as int,
        answers: (json['answers'] as List<dynamic>).cast<int?>(),
        questions: (json['questions'] as List<dynamic>).map((raw) {
          final q = raw as Map<String, dynamic>;
          return Question(
            id: q['id'] as String,
            categoryId: q['categoryId'] as String,
            text: q['text'] as String,
            options: (q['options'] as List<dynamic>).cast<String>(),
            correctIndex: q['correctIndex'] as int,
            explanation: q['explanation'] as String,
            sign: _sign(q['sign'] as String?),
            signLabel: q['signLabel'] as String?,
            imagePath: q['imagePath'] as String?,
            isExamQuestion: q['isExamQuestion'] as bool,
            number: q['number'] as int?,
          );
        }).toList(),
      );

  Future<void> _seedSqliteIfEmpty() async {
    final db = _db;
    if (db == null ||
        Sqflite.firstIntValue(
                await db.rawQuery('SELECT COUNT(*) FROM categories')) !=
            0) {
      return;
    }
    await db.transaction((tx) async {
      for (var ci = 0; ci < _categories.length; ci++) {
        final c = _categories[ci];
        await tx.insert('categories', {
          'id': c.id,
          'title': c.title,
          'subtitle': c.subtitle,
          'icon_code': c.icon.codePoint,
          'icon_font': c.icon.fontFamily,
          'icon_package': c.icon.fontPackage,
          'color': c.color.toARGB32(),
          'soft_color': c.softColor.toARGB32(),
          'sort_order': ci
        });
        for (var li = 0; li < c.lessons.length; li++) {
          final l = c.lessons[li];
          await tx.insert('lessons', {
            'id': l.id,
            'category_id': c.id,
            'title': l.title,
            'minutes': l.minutes,
            'sort_order': li,
            'is_extra': l.isExtra ? 1 : 0,
            'audio_path': l.audioPath
          });
          for (var si = 0; si < l.sections.length; si++) {
            final s = l.sections[si];
            await tx.insert('sections', {
              'id': '${l.id}-$si',
              'lesson_id': l.id,
              'position': si,
              'heading': s.heading,
              'body': s.body,
              'sign_type': s.sign?.name,
              'sign_label': s.signLabel,
              'image_path': s.imagePath
            });
          }
        }
      }
      for (var qi = 0; qi < _all.length; qi++) {
        final q = _all[qi];
        await tx.insert('questions', {
          'id': q.id,
          'category_id': q.categoryId,
          'prompt': q.text,
          'explanation': q.explanation,
          'sign_type': q.sign?.name,
          'sign_label': q.signLabel,
          'image_path': q.imagePath,
          'is_exam_question': q.isExamQuestion ? 1 : 0,
          'sort_order': qi,
          'number': q.number,
          'audio_path': q.audioPath
        });
        for (var oi = 0; oi < q.options.length; oi++) {
          await tx.insert('options', {
            'id': '${q.id}-$oi',
            'question_id': q.id,
            'position': oi,
            'option_text': q.options[oi],
            'is_correct': oi == q.correctIndex ? 1 : 0
          });
        }
      }
    });
  }

  Future<void> _loadSqlite() async {
    final db = _db;
    if (db == null) return;
    final cats = await db.query('categories', orderBy: 'sort_order');
    final lessons = await db.query('lessons', orderBy: 'sort_order');
    final sections = await db.query('sections', orderBy: 'position');
    final questions = await db.query('questions', orderBy: 'sort_order');
    final options = await db.query('options', orderBy: 'position');
    _categories = cats.map((c) {
      final childLessons =
          lessons.where((l) => l['category_id'] == c['id']).map((l) {
        final childSections = sections
            .where((s) => s['lesson_id'] == l['id'])
            .map((s) => LessonSection(
                s['heading'] as String, s['body'] as String,
                sign: _sign(s['sign_type'] as String?),
                signLabel: s['sign_label'] as String?,
                imagePath: s['image_path'] as String?))
            .toList();
        return Lesson(
            id: l['id'] as String,
            categoryId: l['category_id'] as String,
            title: l['title'] as String,
            minutes: l['minutes'] as int,
            isExtra: l['is_extra'] == 1,
            audioPath: l['audio_path'] as String?,
            sections: childSections);
      }).toList();
      return LearnCategory(
          id: c['id'] as String,
          title: c['title'] as String,
          subtitle: c['subtitle'] as String,
          icon: _categoryIcon(c['icon_code']),
          color: Color(c['color'] as int),
          softColor: Color(c['soft_color'] as int),
          lessons: childLessons);
    }).toList();
    _all = questions.map((q) {
      final opts = options.where((o) => o['question_id'] == q['id']).toList();
      final correct = opts.indexWhere((o) => o['is_correct'] == 1);
      return Question(
          id: q['id'] as String,
          categoryId: q['category_id'] as String,
          text: q['prompt'] as String,
          explanation: q['explanation'] as String,
          options: opts.map((o) => o['option_text'] as String).toList(),
          correctIndex: correct < 0 ? 0 : correct,
          sign: _sign(q['sign_type'] as String?),
          signLabel: q['sign_label'] as String?,
          imagePath: q['image_path'] as String?,
          isExamQuestion: q['is_exam_question'] == 1,
          number: q['number'] as int?,
          audioPath: q['audio_path'] as String?);
    }).toList();
  }

  /// Reads every row of a table. The server returns at most 1000 rows per
  /// request, so a long table (like the ~2,200 answer options) has to be read
  /// page by page, otherwise questions end up with missing options.
  Future<List<Map<String, dynamic>>> _fetchAll(
      Future<List<dynamic>> Function(int from, int to) page) async {
    const int size = 1000;
    final List<Map<String, dynamic>> all = <Map<String, dynamic>>[];
    for (int from = 0;; from += size) {
      final List<dynamic> rows = await page(from, from + size - 1);
      all.addAll(rows.cast<Map<String, dynamic>>());
      if (rows.length < size) break;
    }
    return all;
  }

  Future<void> _refreshFromSupabase() async {
    const url = String.fromEnvironment('SUPABASE_URL');
    const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
    if (url.isEmpty || key.isEmpty) return;
    try {
      final client = Supabase.instance.client;
      final remote = await Future.wait<dynamic>(<Future<dynamic>>[
        client
            .from('content_categories')
            .select()
            .eq('published', true)
            .order('sort_order'),
        client
            .from('lessons')
            .select()
            .eq('published', true)
            .order('sort_order'),
        _fetchAll((int a, int b) => client
            .from('lesson_sections')
            .select()
            .order('lesson_id')
            .order('position')
            .range(a, b)),
        _fetchAll((int a, int b) => client
            .from('questions')
            .select()
            .eq('published', true)
            .order('sort_order')
            .order('id')
            .range(a, b)),
        _fetchAll((int a, int b) => client
            .from('question_options')
            .select()
            .order('question_id')
            .order('position')
            .range(a, b)),
      ]).timeout(const Duration(seconds: 30));
      final remoteCategories = remote[0];
      final remoteLessons = remote[1];
      final remoteSections = remote[2];
      final remoteQuestions = remote[3];
      final remoteOptions = remote[4];
      final catList = remoteCategories.cast<Map<String, dynamic>>();
      final lessonList = remoteLessons.cast<Map<String, dynamic>>();
      final sectionList = remoteSections.cast<Map<String, dynamic>>();
      final optionList = remoteOptions.cast<Map<String, dynamic>>();
      final questionsList = remoteQuestions.cast<Map<String, dynamic>>();
      final hydratedCategories = catList
          .map<LearnCategory>((c) => LearnCategory(
                id: c['id'] as String,
                title: c['title'] as String,
                subtitle: c['subtitle'] as String,
                icon: _categoryIcon(c['icon_code']),
                color: Color((c['color_value'] as num).toInt()),
                softColor: Color((c['soft_color_value'] as num).toInt()),
                lessons: lessonList
                    .where((l) => l['category_id'] == c['id'])
                    .map<Lesson>((l) => Lesson(
                          id: l['id'] as String,
                          categoryId: l['category_id'] as String,
                          title: l['title'] as String,
                          minutes: l['minutes'] as int,
                          isExtra: l['is_extra'] == true,
                          audioPath: l['audio_path'] as String?,
                          sections: sectionList
                              .where((s) => s['lesson_id'] == l['id'])
                              .map<LessonSection>((s) => LessonSection(
                                  s['heading'] as String, s['body'] as String,
                                  sign: _sign(s['sign_type'] as String?),
                                  signLabel: s['sign_label'] as String?,
                                  imagePath: s['image_path'] as String?))
                              .toList(),
                        ))
                    .toList(),
              ))
          .toList();
      // Group the options once (instead of scanning the whole list per question).
      final Map<String, List<Map<String, dynamic>>> optionsByQuestion =
          <String, List<Map<String, dynamic>>>{};
      for (final Map<String, dynamic> o in optionList) {
        optionsByQuestion
            .putIfAbsent(
                o['question_id'] as String, () => <Map<String, dynamic>>[])
            .add(o);
      }
      final hydratedQuestions = questionsList
          .map<Question>((q) {
            final List<Map<String, dynamic>> opts =
                optionsByQuestion[q['id']] ?? <Map<String, dynamic>>[];
            final correct = opts.indexWhere((o) => o['is_correct'] == true);
            return Question(
                id: q['id'] as String,
                categoryId: q['category_id'] as String,
                text: q['prompt'] as String,
                explanation: q['explanation'] as String? ?? '',
                options: opts.map((o) => o['option_text'] as String).toList(),
                correctIndex: correct < 0 ? 0 : correct,
                sign: _sign(q['sign_type'] as String?),
                signLabel: q['sign_label'] as String?,
                imagePath: q['image_path'] as String?,
                isExamQuestion: q['is_exam_question'] as bool? ?? true,
                number: (q['number'] as num?)?.toInt(),
                audioPath: q['audio_path'] as String?);
          })
          // A question needs at least two answers to be playable.
          .where((Question q) => q.options.length >= 2)
          .toList();
      if (hydratedCategories.isNotEmpty && hydratedQuestions.isNotEmpty) {
        _categories = hydratedCategories;
        _all = hydratedQuestions;
        await _replaceSqlite(hydratedCategories, hydratedQuestions);
        debugPrint(
          'Supabase content loaded: ${hydratedCategories.length} categories, '
          '${lessonList.length} lessons, ${hydratedQuestions.length} questions.',
        );
      } else {
        debugPrint(
          'Supabase returned no published categories or questions; '
          'keeping bundled/SQLite content.',
        );
      }
    } catch (error) {
      // Supabase is optional; cached data remains usable when offline.
      debugPrint('Supabase content sync failed; using local content ($error).');
    }
  }

  Future<void> _replaceSqlite(
      List<LearnCategory> categories, List<Question> questions) async {
    final db = _db;
    if (db == null) return;
    await db.transaction((tx) async {
      for (final table in [
        'options',
        'questions',
        'sections',
        'lessons',
        'categories'
      ]) {
        await tx.delete(table);
      }
      for (var ci = 0; ci < categories.length; ci++) {
        final c = categories[ci];
        await tx.insert('categories', {
          'id': c.id,
          'title': c.title,
          'subtitle': c.subtitle,
          'icon_code': c.icon.codePoint,
          'icon_font': c.icon.fontFamily,
          'icon_package': c.icon.fontPackage,
          'color': c.color.toARGB32(),
          'soft_color': c.softColor.toARGB32(),
          'sort_order': ci
        });
        for (var li = 0; li < c.lessons.length; li++) {
          final l = c.lessons[li];
          await tx.insert('lessons', {
            'id': l.id,
            'category_id': c.id,
            'title': l.title,
            'minutes': l.minutes,
            'sort_order': li,
            'is_extra': l.isExtra ? 1 : 0,
            'audio_path': l.audioPath
          });
          for (var si = 0; si < l.sections.length; si++) {
            final s = l.sections[si];
            await tx.insert('sections', {
              'id': '${l.id}-$si',
              'lesson_id': l.id,
              'position': si,
              'heading': s.heading,
              'body': s.body,
              'sign_type': s.sign?.name,
              'sign_label': s.signLabel,
              'image_path': s.imagePath
            });
          }
        }
      }
      for (var qi = 0; qi < questions.length; qi++) {
        final q = questions[qi];
        await tx.insert('questions', {
          'id': q.id,
          'category_id': q.categoryId,
          'prompt': q.text,
          'explanation': q.explanation,
          'sign_type': q.sign?.name,
          'sign_label': q.signLabel,
          'image_path': q.imagePath,
          'is_exam_question': q.isExamQuestion ? 1 : 0,
          'sort_order': qi,
          'number': q.number,
          'audio_path': q.audioPath
        });
        for (var oi = 0; oi < q.options.length; oi++) {
          await tx.insert('options', {
            'id': '${q.id}-$oi',
            'question_id': q.id,
            'position': oi,
            'option_text': q.options[oi],
            'is_correct': oi == q.correctIndex ? 1 : 0
          });
        }
      }
    });
  }

  SignType? _sign(String? value) => value == null
      ? null
      : SignType.values.where((e) => e.name == value).firstOrNull;

  LearnCategory categoryById(String id) =>
      _categories.firstWhere((c) => c.id == id);
  Lesson? lessonById(String id) {
    for (final l in allLessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  Question? questionById(String id) {
    for (final q in _all) {
      if (q.id == id) return q;
    }
    return null;
  }

  List<Question> questionsFor(String categoryId) =>
      _all.where((q) => q.categoryId == categoryId).toList();

  List<Question> shuffledQuestions(List<Question> source, {int? limit}) {
    final list = List<Question>.of(source)..shuffle(_random);
    final picked =
        limit == null ? list : list.take(min(limit, list.length)).toList();
    return picked.map((q) => q.shuffled(_random)).toList();
  }

  List<Question> buildExam(int count) =>
      shuffledQuestions(examQuestions, limit: count);
  List<Lesson> searchLessons(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return <Lesson>[];
    return allLessons
        .where((l) =>
            l.title.toLowerCase().contains(q) ||
            l.sections.any((s) =>
                s.heading.toLowerCase().contains(q) ||
                s.body.toLowerCase().contains(q)))
        .toList();
  }

  /// Questions whose text, answers or explanation contain the words, or the
  /// exact question when the query is a code like "#57".
  List<Question> searchQuestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return <Question>[];
    final code = RegExp(r'^#(\d+)$').firstMatch(q);
    if (code != null) {
      final number = int.parse(code.group(1)!);
      return _all.where((x) => x.number == number).toList();
    }
    return _all
        .where((x) =>
            x.text.toLowerCase().contains(q) ||
            x.explanation.toLowerCase().contains(q) ||
            x.options.any((o) => o.toLowerCase().contains(q)))
        .toList();
  }

  List<LearnCategory> searchCategories(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return <LearnCategory>[];
    return _categories
        .where((c) =>
            c.title.toLowerCase().contains(q) ||
            c.subtitle.toLowerCase().contains(q))
        .toList();
  }
}
