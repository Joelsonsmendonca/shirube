import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';

import '../services/ai_tutor_http_client.dart';
import '../services/audio_service.dart';
import '../services/local_store.dart';
import '../services/notification_service.dart';
import '../theme/shirube_theme.dart';

class AppController extends ChangeNotifier {
  AppController({
    required LocalStore store,
    required AudioService audio,
    required ReminderService reminders,
    required SecureVault vault,
    ServerlessUpdateService? updater,
    DateTime Function()? clock,
  })  : _store = store,
        _audio = audio,
        _reminders = reminders,
        _vault = vault,
        _updater = updater ?? ServerlessUpdateService(),
        _clock = clock ?? DateTime.now,
        catalog = JapaneseKanaCatalog.build(),
        locales = LocaleRegistry.withBuiltInLocales();

  final LocalStore _store;
  final AudioService _audio;
  final ReminderService _reminders;
  final SecureVault _vault;
  final ServerlessUpdateService _updater;
  final DateTime Function() _clock;

  final StudyCatalog catalog;
  final LocaleRegistry locales;
  final FsrsEngine fsrs = FsrsEngine();
  final Map<String, KanjiVgGlyph> _glyphCache = <String, KanjiVgGlyph>{};

  bool _loaded = false;
  String _uiLocale = 'pt-BR';
  ShirubeThemeId _themeId = ShirubeThemeId.sumiOled;
  bool _followSystemTheme = false;
  bool _stylusOnly = false;

  bool _reminderEnabled = false;
  int _reminderHour = 20;
  int _reminderMinute = 0;
  bool _reminderPermissionDenied = false;

  BatchProgress _batchProgress = BatchProgress(
    unlockedBatchIds: const <String>{'ja:hiragana:row_a'},
  );
  List<ReviewEvent> _reviews = const <ReviewEvent>[];
  Map<String, FsrsCard> _cards = const <String, FsrsCard>{};
  Map<String, Map<String, String>> _customMnemonics =
      const <String, Map<String, String>>{};

  AiTutorConfig _aiConfig = const AiTutorConfig.disabled();

  bool get isLoaded => _loaded;
  String get uiLocale => _uiLocale;
  ShirubeThemeId get themeId => _themeId;
  bool get followSystemTheme => _followSystemTheme;
  bool get stylusOnly => _stylusOnly;
  bool get reminderEnabled => _reminderEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  bool get reminderPermissionDenied => _reminderPermissionDenied;
  BatchProgress get batchProgress => _batchProgress;
  AiTutorConfig get aiConfig => _aiConfig;
  String get currentVersion => _updater.currentVersion;

  CivilDate get todayLocal => CivilDate.fromLocalDateTime(_clock());

  String t(String key,
          [Map<String, Object> params = const <String, Object>{}]) =>
      locales.t(_uiLocale, key, params);

  StreakSummary get streak => StreakCalculator.compute(
        reviewDates: _reviews.map((r) => r.localDate),
        today: todayLocal,
      );

  int get dueReviewCount {
    final today = todayLocal;
    var due = 0;
    for (final card in _cards.values) {
      if (card.dueDate <= today) {
        due += 1;
      }
    }
    return due;
  }

  /// Symbols learned from completed batches or reviewed at least once in FSRS.
  Set<String> get knownSymbols {
    final symbols = <String>{};
    final itemsById = <String, StudyItem>{
      for (final item in catalog.items) item.id: item,
    };

    for (final batch in catalog.batches) {
      if (_batchProgress.isCompleted(batch.id)) {
        for (final itemId in batch.itemIds) {
          final item = itemsById[itemId];
          if (item != null) symbols.add(item.symbol);
        }
      }
    }
    for (final card in _cards.values) {
      if (card.reps > 0) {
        final item = itemsById[card.itemId];
        if (item != null) symbols.add(item.symbol);
      }
    }
    return symbols;
  }

  List<WordEntry> get unlockedMiniWords => MiniWordUnlocker.unlockableWords(
        words: JapaneseMiniWords.entries,
        knownSymbols: knownSymbols,
      );

  List<String> get weakItemIds {
    final sorted = _cards.values.toList()
      ..sort((a, b) {
        final lapseCmp = b.lapses.compareTo(a.lapses);
        if (lapseCmp != 0) return lapseCmp;
        return b.difficulty.compareTo(a.difficulty);
      });
    return sorted.take(10).map((c) => c.itemId).toList();
  }

  StudyBatch get activeBatch {
    for (final batch in catalog.batches) {
      if (!_batchProgress.isCompleted(batch.id)) {
        return batch;
      }
    }
    return catalog.batches.first;
  }

  List<StudyItem> itemsForBatch(StudyBatch batch) {
    final byId = <String, StudyItem>{for (final i in catalog.items) i.id: i};
    return batch.itemIds.map((id) => byId[id]).whereType<StudyItem>().toList();
  }

  Future<void> initialize() async {
    final state = await _store.loadState();
    _uiLocale = state.uiLocale;
    _themeId = ShirubeThemeId.values.firstWhere(
      (id) => id.name == state.themeName,
      orElse: () => ShirubeThemeId.sumiOled,
    );
    _followSystemTheme = state.followSystemTheme;
    _reminderEnabled = state.reminderEnabled;
    _reminderHour = state.reminderHour;
    _reminderMinute = state.reminderMinute;
    _batchProgress = BatchProgress(
      unlockedBatchIds: state.unlockedBatchIds,
      completedBatchIds: state.completedBatchIds,
    );
    _customMnemonics = state.customMnemonics;
    _reviews = SyncReducer.mergeLogs(state.reviews, const <ReviewEvent>[]);
    _cards = SyncReducer.rebuildCards(_reviews, engine: fsrs);

    final storedKey = await _vault.readApiKey();
    final provider = AiProviderKind.values.firstWhere(
      (k) => k.name == state.aiProvider,
      orElse: () => AiProviderKind.none,
    );
    _aiConfig = AiTutorConfig(
      provider: provider,
      endpointUrl: state.aiEndpoint,
      model: state.aiModel,
      timeout: const Duration(seconds: 15),
      hasStoredApiKey: storedKey != null && storedKey.isNotEmpty,
    );

    _loaded = true;
    notifyListeners();
  }

  Future<KanjiVgGlyph?> loadGlyphForItem(StudyItem item) async {
    final file = item.kanjiVgFile;
    if (file == null) return null;
    final cached = _glyphCache[file];
    if (cached != null) return cached;
    try {
      final svg = await rootBundle.loadString('assets/kanjivg/$file');
      final glyph = KanjiVgParser.parseSvg(svg);
      _glyphCache[file] = glyph;
      return glyph;
    } on Object {
      return null;
    }
  }

  Future<bool> playKanaAudio(String reading) => _audio.playKanaReading(reading);
  Future<bool> playWordAudio(String wordId) => _audio.playWordId(wordId);

  void setStylusOnly(bool value) {
    if (_stylusOnly == value) return;
    _stylusOnly = value;
    notifyListeners();
  }

  Future<void> setLocale(String locale) async {
    _uiLocale = locale;
    await _store.savePref('uiLocale', locale);
    notifyListeners();
  }

  Future<void> setTheme(ShirubeThemeId id) async {
    _themeId = id;
    await _store.savePref('themeName', id.name);
    notifyListeners();
  }

  Future<void> setFollowSystemTheme(bool follow) async {
    _followSystemTheme = follow;
    await _store.savePref('followSystemTheme', follow.toString());
    notifyListeners();
  }

  Future<void> recordReview({
    required String itemId,
    required FsrsRating rating,
  }) async {
    final event = ReviewEvent.create(
      itemId: itemId,
      rating: rating,
      localDate: todayLocal,
      recordedAtUtc: _clock().toUtc(),
      deviceId: defaultTargetPlatform.name,
    );
    await _store.appendReview(event);
    _reviews = SyncReducer.mergeLogs(_reviews, <ReviewEvent>[event]);
    _cards = SyncReducer.rebuildCards(_reviews, engine: fsrs);
    await _syncReminders();
    notifyListeners();
  }

  Future<void> markBatchCompleted(StudyBatch batch) async {
    var nextProgress = _batchProgress.complete(batch.id);
    final nextIndex = catalog.batches.indexWhere((b) => b.id == batch.id) + 1;
    if (nextIndex > 0 && nextIndex < catalog.batches.length) {
      nextProgress = nextProgress.unlock(catalog.batches[nextIndex].id);
    }
    _batchProgress = nextProgress;
    await _store.saveUnlockedBatches(
      _batchProgress.unlockedBatchIds,
      _batchProgress.completedBatchIds,
    );
    await _syncReminders();
    notifyListeners();
  }

  Future<void> unlockBatchManually(String batchId) async {
    _batchProgress = _batchProgress.unlock(batchId);
    await _store.saveUnlockedBatches(
      _batchProgress.unlockedBatchIds,
      _batchProgress.completedBatchIds,
    );
    notifyListeners();
  }

  Future<void> updateReminder({
    required bool enabled,
    required int hour,
    required int minute,
  }) async {
    _reminderEnabled = enabled;
    _reminderHour = hour;
    _reminderMinute = minute;
    await _store.savePref('reminderEnabled', enabled.toString());
    await _store.savePref('reminderHour', hour.toString());
    await _store.savePref('reminderMinute', minute.toString());
    await _syncReminders();
    notifyListeners();
  }

  Future<void> _syncReminders() async {
    final decision = await _reminders.syncSchedule(
      preferences: ReminderPreferences(
        enabled: _reminderEnabled,
        hour: _reminderHour,
        minute: _reminderMinute,
        activeWeekdays: const <int>{1, 2, 3, 4, 5, 6, 7},
      ),
      completedToday: streak.completedToday,
      title: t('reminder.title'),
      body: t('reminder.body', <String, Object>{'count': dueReviewCount}),
      lastCompletedDate: streak.lastActiveDate,
    );
    _reminderPermissionDenied =
        decision.action == ReminderAction.permissionDenied;
  }

  String exportBackupJson() {
    final backup = ShirubeBackup(
      schemaVersion: ShirubeBackup.currentSchemaVersion,
      exportedAtUtc: _clock().toUtc(),
      uiLocale: _uiLocale,
      unlockedBatchIds: _batchProgress.unlockedBatchIds.toList(),
      customMnemonics: _customMnemonics,
      reviews: _reviews,
    );
    return encodePrettyBackup(backup);
  }

  Future<void> importBackupJson(String rawJson) async {
    // Throws DomainError before touching SQLite if invalid/corrupt/future version.
    final validated = BackupCodec.decode(rawJson);
    await _store.replaceFromBackup(validated);
    await initialize();
  }

  Future<AutoUpdateEvaluation?> checkForUpdates() => _updater.checkQuietly();

  Future<void> saveAiSettings({
    required AiProviderKind provider,
    required String endpointUrl,
    required String model,
    String? newApiKey,
  }) async {
    await _store.savePref('aiProvider', provider.name);
    await _store.savePref('aiEndpoint', endpointUrl.trim());
    await _store.savePref('aiModel', model.trim());
    if (newApiKey != null) {
      await _vault.writeApiKey(newApiKey);
    }
    final storedKey = await _vault.readApiKey();
    _aiConfig = AiTutorConfig(
      provider: provider,
      endpointUrl: endpointUrl.trim(),
      model: model.trim(),
      timeout: const Duration(seconds: 15),
      hasStoredApiKey: storedKey != null && storedKey.isNotEmpty,
    );
    notifyListeners();
  }

  Future<AiTutorResponse> askAiTutor({
    required String question,
    String? currentLessonId,
  }) async {
    final request = TutorContextBuilder.buildQuestion(
      uiLocale: _uiLocale,
      targetLanguage: 'ja',
      userQuestion: question,
      knownSymbols: knownSymbols,
      weakItemIds: weakItemIds,
      currentLessonId: currentLessonId,
    );
    final client = ByokAiTutorHttpClient(config: _aiConfig, vault: _vault);
    return client.ask(request);
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }
}
