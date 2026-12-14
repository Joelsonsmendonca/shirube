import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shirube_core/shirube_core.dart';

import '../services/ai_tutor_http_client.dart';
import '../services/anki_bridge_service.dart';
import '../services/audio_service.dart';
import '../services/external_link_service.dart';
import '../services/local_store.dart';
import '../services/local_sync_service.dart';
import '../services/mcp_command.dart';
import '../services/notification_service.dart';
import '../services/platform_widget_service.dart';
import '../services/voice_recorder.dart';
import '../theme/shirube_theme.dart';

class AppController extends ChangeNotifier {
  AppController({
    required LocalStore store,
    required AudioService audio,
    required ReminderService reminders,
    required SecureVault vault,
    required this.content,
    ServerlessUpdateService? updater,
    LocalSyncService? localSync,
    AnkiBridgeService? ankiBridge,
    PlatformWidgetService? widgetService,
    ExternalLinkService? links,
    VoiceRecorder? voiceRecorder,
    DateTime Function()? clock,
    String? Function(String? databasePath)? resolveMcpCommand,
    bool? selfUpdateEnabled,
  })  : _store = store,
        _resolveMcpCommand = resolveMcpCommand ?? _installedMcpCommand,
        _selfUpdateEnabled = selfUpdateEnabled ?? !selfUpdateDisabled,
        _links = links ?? ExternalLinkService(),
        voiceRecorder = voiceRecorder ?? NoopVoiceRecorder(),
        _audio = audio,
        _reminders = reminders,
        _vault = vault,
        _updater = updater ?? ServerlessUpdateService(),
        _localSync = localSync ?? LocalSyncService(),
        _ankiBridge = ankiBridge ?? AnkiBridgeService(),
        _widgetService = widgetService ?? PlatformWidgetService(),
        _clock = clock ?? DateTime.now,
        catalog = content.extendCatalog(JapaneseKanaCatalog.build()),
        locales = LocaleRegistry.withBuiltInLocales();

  final LocalStore _store;
  final AudioService _audio;
  final ReminderService _reminders;
  final SecureVault _vault;
  final ServerlessUpdateService _updater;
  final LocalSyncService _localSync;
  final AnkiBridgeService _ankiBridge;
  final PlatformWidgetService _widgetService;
  final DateTime Function() _clock;

  final VoiceRecorder voiceRecorder;

  final StudyCatalog catalog;
  final LocaleRegistry locales;
  final FsrsEngine fsrs = FsrsEngine();
  late final KanaMoraLookup moraLookup = KanaMoraLookup(catalog);
  final Map<String, KanjiVgGlyph> _glyphCache = <String, KanjiVgGlyph>{};

  bool _loaded = false;
  String _uiLocale = 'pt-BR';
  ShirubeThemeId _themeId = ShirubeThemeId.sumiOled;
  bool _followSystemTheme = false;
  bool _stylusOnly = false;
  bool _onboardingDone = false;
  bool _leftHanded = false;
  FuriganaMode _furigana = FuriganaMode.all;
  int _readerSize = 1;
  bool? _readerRomaji;
  FuriganaMode get furigana => _furigana;
  int get readerSize => _readerSize;
  bool get hiraganaComplete => progress.studyPath.stages
      .firstWhere((s) => s.kind == StudyStageKind.hiragana)
      .completed;
  bool get readerRomaji => _readerRomaji ?? !hiraganaComplete;
  Map<String, int> _readerScenes = {};
  int sceneFor(GrammarLesson lesson) {
    final scene = _readerScenes[lesson.id] ?? 0;
    return scene >= 0 && scene < lesson.scenes.length ? scene : 0;
  }

  Future<void> rememberScene(GrammarLesson lesson, int scene) async {
    if (sceneFor(lesson) == scene) return;
    await _store.savePref('scene.${lesson.id}', scene.toString());
    _readerScenes[lesson.id] = scene;
    notifyListeners();
  }

  Future<void> setFurigana(FuriganaMode mode) async {
    await _store.savePref('furigana', mode.name);
    _furigana = mode;
    notifyListeners();
  }

  Future<void> setReaderSize(int size) async {
    final value = size.clamp(0, 3);
    await _store.savePref('readerSize', value.toString());
    _readerSize = value;
    notifyListeners();
  }

  Future<void> setReaderRomaji(bool value) async {
    await _store.savePref('readerRomaji', value.toString());
    _readerRomaji = value;
    notifyListeners();
  }

  Future<bool> narrate(String id) => _audio.narrate(id);
  Future<void> stopNarration() => _audio.stopNarration();

  bool _audioSlow = false;
  Set<String> _masteredScripts = const <String>{};
  List<SavedNotebookPage> _savedNotebookPages = const <SavedNotebookPage>[];
  List<Object?> _unreadableNotebookEntries = const <Object?>[];

  bool _reminderEnabled = false;
  int _reminderHour = 20;
  CivilDate? _lastUpdateCheckOn;
  final StudyContent content;
  final ExternalLinkService _links;
  YouTubePlaylistLink? _playlist;

  String? get playlistUrl => _playlist?.url;

  Future<void> setPlaylist(String raw) async {
    final link = YouTubePlaylistLink.parse(raw);
    await _store.savePref('playlistUrl', link.url);
    _playlist = link;
    notifyListeners();
  }

  Future<void> clearPlaylist() async {
    await _store.savePref('playlistUrl', '');
    _playlist = null;
    notifyListeners();
  }

  Future<void> openNoteSource(CulturalNote note) => _links.open(note.sourceUrl);

  Future<void> openPlaylist() async {
    final url = playlistUrl;
    if (url == null) return;
    await _links.open(url);
  }

  int _reminderMinute = 0;
  bool _reminderPermissionDenied = false;

  BatchProgress _batchProgress = BatchProgress(
    unlockedBatchIds: const <String>{'ja:hiragana:row_a'},
  );
  List<ReviewEvent> _reviews = const <ReviewEvent>[];
  List<SavedWordEntry> _savedWords = const <SavedWordEntry>[];
  Map<String, FsrsCard> _cards = const <String, FsrsCard>{};
  List<CustomMnemonicEntry> _customMnemonics = const <CustomMnemonicEntry>[];
  Set<String> _exportedAnkiIds = const <String>{};

  AiTutorConfig _aiConfig = const AiTutorConfig.disabled();
  LocalSyncHostInfo? _syncHostInfo;

  bool get isLoaded => _loaded;

  /// An update must never show the first-run flow to someone who already
  /// studies, so existing progress counts as having done it.
  bool get needsOnboarding =>
      _loaded &&
      !_onboardingDone &&
      _reviews.isEmpty &&
      _batchProgress.completedBatchIds.isEmpty;

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    await _store.savePref('onboardingDone', 'true');
    notifyListeners();
  }

  String get uiLocale => _uiLocale;
  ShirubeThemeId get themeId => _themeId;
  bool get followSystemTheme => _followSystemTheme;
  bool get stylusOnly => _stylusOnly;
  bool get leftHanded => _leftHanded;
  bool get audioSlow => _audioSlow;
  double get audioPlaybackRate => _audioSlow ? 0.75 : 1.0;
  Set<String> get masteredScripts => _masteredScripts;
  List<SavedNotebookPage> get savedNotebookPages => _savedNotebookPages;
  int get unreadableNotebookCount => _unreadableNotebookEntries.length;
  List<SavedWordEntry> get savedWords => _savedWords;
  bool isScriptMastered(String script) => _masteredScripts.contains(script);
  bool get reminderEnabled => _reminderEnabled;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;
  bool get reminderPermissionDenied => _reminderPermissionDenied;

  static const bool selfUpdateDisabled =
      bool.fromEnvironment('DISABLE_SELF_UPDATE');
  final bool _selfUpdateEnabled;
  bool get selfUpdateEnabled => _selfUpdateEnabled;
  BatchProgress get batchProgress => _batchProgress;
  AiTutorConfig get aiConfig => _aiConfig;
  String get currentVersion => _updater.currentVersion;
  LocalSyncHostInfo? get syncHostInfo => _syncHostInfo;
  int get totalReviewsCount => _reviews.length;

  final String? Function(String? databasePath) _resolveMcpCommand;
  String? _mcpCommand;

  /// Desktop installs only; null on phones, the web and source builds.
  String? get mcpCommand => _mcpCommand;

  static String? _installedMcpCommand(String? databasePath) => kIsWeb
      ? null
      : McpCommand.build(
          os: Platform.operatingSystem,
          executable: Platform.resolvedExecutable,
          dbPath: databasePath,
        );

  CivilDate get todayLocal => CivilDate.fromLocalDateTime(_clock());

  String t(String key,
          [Map<String, Object> params = const <String, Object>{}]) =>
      locales.t(_uiLocale, key, params);

  String streakLabel(int days) => t(
      days == 1 ? 'home.streak_day' : 'home.streak_days',
      <String, Object>{'days': days});

  String errorText(String code) => locales.errorMessage(_uiLocale, code);

  /// Returns user's personal custom mnemonic if present for this item/locale, else built-in.
  String mnemonicForItem(StudyItem item) {
    final normLocale = LocaleRegistry.normalizeLocaleTag(_uiLocale);
    for (final entry in _customMnemonics) {
      if (entry.itemId == item.id &&
          LocaleRegistry.normalizeLocaleTag(entry.locale) == normLocale) {
        return entry.text;
      }
    }
    return item.mnemonicFor(_uiLocale);
  }

  Future<void> saveCustomMnemonic({
    required String itemId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final entry = CustomMnemonicEntry(
      itemId: itemId,
      locale: _uiLocale,
      text: trimmed,
      updatedAtUtc: _clock().toUtc(),
    );
    await _store.saveCustomMnemonic(entry);
    final updated = <CustomMnemonicEntry>[
      for (final existing in _customMnemonics)
        if (!(existing.itemId == itemId && existing.locale == _uiLocale))
          existing,
      entry,
    ];
    _customMnemonics = updated;
    notifyListeners();
  }

  /// Rebuilt on each read: the review log, completed batches and the local
  /// day can all change between two frames.
  LearnerProgress get progress => LearnerProgress(
        catalog: catalog,
        content: content,
        completedBatchIds: _batchProgress.completedBatchIds,
        reviews: _reviews,
        cards: _cards,
        today: todayLocal,
        batchesPerDay: _batchesPerDay,
        writingOnly: _writingOnly,
        masteredScripts: _masteredScripts,
        savedWords: _savedWords,
      );

  StreakSummary get streak => progress.streak;

  StudyActivity get studyActivity =>
      StudyActivity.compute(reviews: _reviews, today: todayLocal);

  int get dueReviewCount => progress.reviewPlan.dueCount;

  List<ReviewTask> get reviewTasks => progress.reviewPlan.tasks;

  List<ReviewTask> reviewTasksFor({
    ReviewCategoryFilter filter = ReviewCategoryFilter.all,
    bool includeRecognition = false,
  }) {
    final p = progress;
    return ReviewPlan.build(
      learnedItems: p.learnedItems,
      cards: _cards,
      reviews: _reviews,
      words: p.reviewWords,
      savedWords: _savedWords,
      lessons: <GrammarLesson>[...content.lessons, ...content.writingLessons],
      today: todayLocal,
      writingOnly: _writingOnly && filter == ReviewCategoryFilter.all,
      filter: filter,
      includeRecognition: includeRecognition && !_writingOnly,
      distractorPool: catalog.items,
    ).tasks;
  }

  /// About five minutes of reviews at the pace of one writing task every
  /// thirty seconds.
  static const int shortSessionTasks = 10;

  List<ReviewTask> shortSessionReviewTasks() =>
      reviewTasks.take(shortSessionTasks).toList();

  List<ReviewTask> recentMistakeTasks({int limit = 10}) {
    final learned = <String, StudyItem>{
      for (final item in progress.learnedItems) item.id: item,
    };
    // Word and grammar reviews are logged under their own ids and have no
    // writing task, so only characters can be practised from this list.
    return <ReviewTask>[
      for (final id in RecentMistakes.itemIds(
        reviews: _reviews,
        today: todayLocal,
        limit: limit,
      ))
        if (learned.containsKey(id)) WritingTask(learned[id]!, due: false),
    ];
  }

  List<ReviewTask> weakPointReviewTasks({int limit = 8}) {
    final p = progress;
    return ReviewPlan.weakPoints(
      learnedItems: p.learnedItems,
      cards: _cards,
      words: p.reviewWords,
      savedWords: _savedWords,
      distractorPool: catalog.items,
      includeRecognition: !_writingOnly,
      limit: limit,
    ).tasks;
  }

  List<StudyItem> get studiedKanaItems {
    final learned = progress.learnedItems;
    final seen = <String>{for (final item in learned) item.id};
    final out = <StudyItem>[
      for (final item in learned)
        if (item.script == 'hiragana' || item.script == 'katakana') item,
    ];
    for (final item in catalog.items) {
      if ((item.script == 'hiragana' || item.script == 'katakana') &&
          !seen.contains(item.id) &&
          _cards.containsKey(item.id)) {
        out.add(item);
        seen.add(item.id);
      }
    }
    return List<StudyItem>.unmodifiable(out);
  }

  Set<String> studiedSymbolsForScript(String script) => <String>{
        for (final item in studiedKanaItems)
          if (item.script == script) item.symbol,
      };

  KanaSprintSession createKanaSprint({
    KanaSprintScope scope = KanaSprintScope.allStudied,
    int questionCount = 16,
    bool fallbackToFirstRow = false,
  }) {
    var studied = studiedKanaItems;
    if (studied.isEmpty && fallbackToFirstRow) {
      final first = catalog.batches.firstWhere(
        (b) => b.id == 'ja:hiragana:row_a',
        orElse: () => catalog.batches.first,
      );
      studied = itemsForBatch(first);
    }
    return KanaSprintSession.build(
      studiedItems: studied,
      distractorPool: catalog.items
          .where((i) => i.script == 'hiragana' || i.script == 'katakana')
          .toList(),
      cards: _cards,
      scope: scope,
      questionCount: questionCount,
    );
  }

  BatchFixationSession createBatchFixationSession(StudyBatch batch) {
    final batchItems = itemsForBatch(batch);
    final pool = catalog.items.where((i) => i.script == batch.script).toList();
    final previous =
        studiedKanaItems.where((i) => i.script == batch.script).toList();
    return BatchFixationSession.build(
      batchItems: batchItems,
      previousItems: previous,
      cards: _cards,
      distractorPool: pool,
      knownSymbols: knownSymbols,
      knownWordIds: readWordIds,
      words: content.words,
    );
  }

  PlacementQuiz createPlacementQuiz(String script) =>
      PlacementQuiz.build(catalog: catalog, script: script);

  bool _writingOnly = false;
  bool get reviewWritingOnly => _writingOnly;

  Future<void> setReviewWritingOnly(bool value) async {
    _writingOnly = value;
    await _store.savePref('reviewWritingOnly', value.toString());
    await _syncReminders();
    notifyListeners();
  }

  static const int batchSize = LearnerProgress.batchSize;

  int _batchesPerDay = 1;
  int get batchesPerDay => _batchesPerDay;

  Future<void> setBatchesPerDay(int value) async {
    _batchesPerDay = value.clamp(1, 3);
    await _store.savePref('batchesPerDay', _batchesPerDay.toString());
    await _syncReminders();
    notifyListeners();
  }

  Set<String> get readWordIds => progress.readWordIds;

  /// The next practice question for [word]: listening, reading and building
  /// take turns, counted by how often the word was practised.
  WordDrill wordDrill(WordEntry word) => WordDrill.forWord(
        word,
        variant: _cards[word.id]?.reps ?? 0,
        pool: unlockedMiniWords,
        fallbackPool: content.words,
      );

  WordPracticeSession createSingleWordSession(WordEntry word) =>
      WordPracticeSession.singleWord(
        word,
        pool: unlockedMiniWords,
        fallbackPool: content.words,
        seed: _cards[word.id]?.reps ?? 0,
      );

  WordPracticeSession createQuickWordSession(List<WordEntry> targets) =>
      WordPracticeSession.quickSession(
        targets,
        pool: unlockedMiniWords,
        fallbackPool: content.words,
        knownWordIds: readWordIds,
        seed: _reviews.length,
      );

  Future<void> recordWordAnswer(WordEntry word, {required bool correct}) =>
      recordReview(
          itemId: word.id,
          rating: correct ? FsrsRating.good : FsrsRating.again);

  Future<void> saveWord(WordEntry word, {String? sourceReadingId}) async {
    final existing = _savedWords.where((entry) => entry.wordId == word.id);
    if (existing.isNotEmpty && !existing.first.removed) return;
    final now = _clock();
    final entry = SavedWordEntry(
      wordId: word.id,
      savedLocalDate: CivilDate.fromLocalDateTime(now),
      updatedAtUtc: now.toUtc(),
      sourceReadingId: sourceReadingId,
    );
    await _store.saveSavedWord(entry);
    _savedWords = <SavedWordEntry>[
      for (final saved in _savedWords)
        if (saved.wordId != word.id) saved,
      entry,
    ];
    notifyListeners();
  }

  Future<void> removeSavedWord(String wordId) async {
    final index = _savedWords.indexWhere(
      (entry) => entry.wordId == wordId && !entry.removed,
    );
    if (index == -1) return;
    final current = _savedWords[index];
    final entry = SavedWordEntry(
      wordId: current.wordId,
      savedLocalDate: current.savedLocalDate,
      updatedAtUtc: _clock().toUtc(),
      removed: true,
      sourceReadingId: current.sourceReadingId,
    );
    await _store.saveSavedWord(entry);
    _savedWords = <SavedWordEntry>[
      for (final saved in _savedWords)
        if (saved.wordId != wordId) saved,
      entry,
    ];
    notifyListeners();
  }

  Future<void> recordWordPracticeCompleted(
    WordEntry word, {
    required bool hadMistake,
  }) =>
      recordReview(
        itemId: word.id,
        rating: hadMistake ? FsrsRating.hard : FsrsRating.good,
      );

  List<GrammarLessonStatus> get grammarStatuses => progress.grammarStatuses;

  List<WritingLessonStatus> get writingStatuses => progress.writingStatuses;

  GrammarLesson? get suggestedLesson => progress.suggestedLesson;

  List<ReadingStatus> get readingStatuses => progress.readingStatuses;

  GrammarLesson? get suggestedReading => progress.suggestedReading;

  DailyGoal get dailyGoal => progress.dailyGoal;

  StudyPath get studyPath => progress.studyPath;

  ReviewForecast get reviewForecast {
    final known = <String>{for (final item in catalog.items) item.id};
    return ReviewForecast.compute(
      cards: _cards.values.where((c) => known.contains(c.itemId)),
      today: todayLocal,
    );
  }

  List<StudyItem> get dueStudyItems => progress.dueItems;

  List<StudyItem> get learnedStudyItems => progress.learnedItems;

  Map<String, String> _customMnemonicMapForLocale() {
    final normLocale = LocaleRegistry.normalizeLocaleTag(_uiLocale);
    return <String, String>{
      for (final m in _customMnemonics)
        if (LocaleRegistry.normalizeLocaleTag(m.locale) == normLocale)
          m.itemId: m.text,
    };
  }

  List<AnkiNoteDraft> get pendingAnkiNotes {
    final itemNotes = AnkiExportCodec.buildNotesForItems(
      items: learnedStudyItems,
      locale: _uiLocale,
      customMnemonics: _customMnemonicMapForLocale(),
      alreadyExportedIds: _exportedAnkiIds,
    );
    final wordNotes = AnkiExportCodec.buildNotesForWords(
      words: progress.exportableWords,
      locale: _uiLocale,
      alreadyExportedIds: _exportedAnkiIds,
    );
    return <AnkiNoteDraft>[...itemNotes, ...wordNotes];
  }

  int get totalExportableAnkiCount =>
      learnedStudyItems.length + progress.exportableWords.length;

  Set<String> get knownSymbols => progress.knownSymbols;

  List<WordEntry> get unlockedMiniWords => progress.unlockedWords;

  List<String> get weakItemIds => progress.weakItemIds;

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
    _savedWords = state.savedWords;
    _exportedAnkiIds = state.exportedAnkiIds;
    _lastUpdateCheckOn = _parseStoredDate(state.lastUpdateCheckOn);
    _playlist = _parseStoredPlaylist(state.playlistUrl);
    _batchesPerDay = (state.batchesPerDay ?? 1).clamp(1, 3);
    _writingOnly = state.writingOnly;
    _leftHanded = state.leftHanded;
    _furigana = state.furigana;
    _readerScenes = state.readerScenes;
    _readerSize = state.readerSize;
    _readerRomaji = state.readerRomaji;
    _audioSlow = state.audioSlow;
    await _audio.setPlaybackRate(audioPlaybackRate);
    _masteredScripts = Set<String>.unmodifiable(state.masteredScripts);
    _stylusOnly = state.stylusOnly;
    _onboardingDone = state.onboardingDone;
    _savedNotebookPages =
        List<SavedNotebookPage>.unmodifiable(state.savedNotebookPages);
    _unreadableNotebookEntries =
        List<Object?>.unmodifiable(state.unreadableNotebookEntries);
    _mcpCommand = _resolveMcpCommand(_store.databasePath);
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
      timeout: _aiTimeout(provider),
      hasStoredApiKey: storedKey != null && storedKey.isNotEmpty,
    );

    _loaded = true;
    await _syncHomeWidget();
    if (_reminderEnabled) {
      await _syncReminders();
    }
    notifyListeners();
  }

  Future<KanjiVgGlyph?> loadGlyphForItem(StudyItem item) async {
    final file = item.kanjiVgFile;
    if (file == null) return null;
    final small = item.kanjiVgSmallFile;
    final key = small == null ? file : '$file+$small';
    final cached = _glyphCache[key];
    if (cached != null) return cached;
    try {
      Future<KanjiVgGlyph> read(String f) async => KanjiVgParser.parseSvg(
          await rootBundle.loadString('assets/kanjivg/$f'));
      final glyph = small == null
          ? await read(file)
          : KanjiVgGlyph.sideBySide(await read(file), await read(small));
      _glyphCache[key] = glyph;
      return glyph;
    } on Object {
      return null;
    }
  }

  Future<KanjiVgGlyph?> loadGlyphForMora(String mora) async {
    final item = moraLookup.studyItemForMora(mora);
    if (item == null) return null;
    return loadGlyphForItem(item);
  }

  Future<bool> playKanaAudio(String reading) => _audio.playKanaReading(reading);

  Future<bool> playKanaSymbolAudio(String mora) async {
    final reading = moraLookup.readingForMora(mora);
    if (reading == null) return false;
    return _audio.playKanaReading(reading);
  }

  Future<bool> playWordAudio(String wordId) => _audio.playWordId(wordId);

  Future<bool> playSentenceAudio(String audioId) =>
      _audio.playSentence(audioId);

  /// A miss is logged as Again so the exercise comes back sooner in review;
  /// the lesson itself asks it again until it is right.
  Future<void> recordLessonAnswer(LessonExercise exercise,
          {required bool correct}) =>
      recordReview(
        itemId: exercise.srsItemId,
        rating: correct ? FsrsRating.good : FsrsRating.again,
      );

  Future<bool> playItemAudio(StudyItem item) => item.script == 'kanji'
      ? _audio.playKanjiId(item.id)
      : _audio.playKanaReading(item.reading);

  bool get kanjiOpen => progress.kanjiOpen;

  Future<void> setStylusOnly(bool value) async {
    if (_stylusOnly == value) return;
    _stylusOnly = value;
    await _store.savePref('stylusOnly', value.toString());
    notifyListeners();
  }

  Future<void> setLeftHanded(bool value) async {
    if (_leftHanded == value) return;
    _leftHanded = value;
    await _store.savePref('leftHanded', value.toString());
    notifyListeners();
  }

  Future<void> setAudioSlow(bool slow) async {
    if (_audioSlow == slow) return;
    _audioSlow = slow;
    await _audio.setPlaybackRate(audioPlaybackRate);
    await _store.savePref('audioSlow', slow.toString());
    notifyListeners();
  }

  Future<void> markScriptMastered(String script) async {
    final next = <String>{..._masteredScripts, script};
    _masteredScripts = Set<String>.unmodifiable(next);
    await _store.savePref('masteredScripts', next.join(','));
    await _syncHomeWidget();
    notifyListeners();
  }

  Future<void> unmarkScriptMastered(String script) async {
    final next = <String>{..._masteredScripts}..remove(script);
    _masteredScripts = Set<String>.unmodifiable(next);
    await _store.savePref('masteredScripts', next.join(','));
    await _syncHomeWidget();
    notifyListeners();
  }

  Future<SavedNotebookPage> saveNotebookPage({
    required String title,
    required List<List<List<StrokePoint>>> boxes,
  }) async {
    final page = SavedNotebookPage(
      id: 'nb-${_clock().toUtc().microsecondsSinceEpoch}',
      title: title,
      savedAtUtc: _clock().toUtc(),
      boxes: boxes,
    );
    final updated = <SavedNotebookPage>[page, ..._savedNotebookPages];
    _savedNotebookPages = List<SavedNotebookPage>.unmodifiable(updated);
    await _store.savePref(
      'savedNotebookPages',
      SavedNotebookPage.encodeList(
        updated,
        unreadable: _unreadableNotebookEntries,
      ),
    );
    notifyListeners();
    return page;
  }

  Future<void> deleteNotebookPage(String id) async {
    final updated = _savedNotebookPages.where((page) => page.id != id).toList();
    _savedNotebookPages = List<SavedNotebookPage>.unmodifiable(updated);
    await _store.savePref(
      'savedNotebookPages',
      SavedNotebookPage.encodeList(
        updated,
        unreadable: _unreadableNotebookEntries,
      ),
    );
    notifyListeners();
  }

  Future<void> setLocale(String locale) async {
    _uiLocale = locale;
    await _store.savePref('uiLocale', locale);
    await _syncHomeWidget();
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

  Future<String> recordReview({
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
    await _syncHomeWidget();
    notifyListeners();
    return event.reviewId;
  }

  Future<void> undoReview(String reviewId) async {
    await _store.deleteReview(reviewId);
    _reviews = _reviews.where((r) => r.reviewId != reviewId).toList();
    _cards = SyncReducer.rebuildCards(_reviews, engine: fsrs);
    await _syncReminders();
    await _syncHomeWidget();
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
    await _syncHomeWidget();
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
    final today = todayLocal;
    final rolledBackDate =
        streak.lastActiveDate != null && streak.lastActiveDate! > today
            ? streak.lastActiveDate
            : null;
    final decision = await _reminders.syncSchedule(
      preferences: ReminderPreferences(
        enabled: _reminderEnabled,
        hour: _reminderHour,
        minute: _reminderMinute,
        activeWeekdays: const <int>{1, 2, 3, 4, 5, 6, 7},
      ),
      completedToday: dailyGoal.met,
      title: t('reminder.title'),
      body: t('reminder.body', <String, Object>{'count': dueReviewCount}),
      lastCompletedDate: dailyGoal.met ? today : rolledBackDate,
    );
    _reminderPermissionDenied =
        decision.action == ReminderAction.permissionDenied;
  }

  LocalSyncPayload buildLocalSyncPayload() {
    return LocalSyncPayload(
      protocolVersion: LocalSyncPayload.currentProtocolVersion,
      deviceId: defaultTargetPlatform.name,
      sentAtUtc: _clock().toUtc(),
      unlockedBatchIds: _batchProgress.unlockedBatchIds.toList(),
      completedBatchIds: _batchProgress.completedBatchIds.toList(),
      reviews: _reviews,
      customMnemonics: _customMnemonics,
      savedWords: _savedWords,
    );
  }

  Future<void> applyLocalSyncPayload(LocalSyncPayload merged) async {
    await _store.applyMergedSync(merged);
    await initialize();
  }

  Future<LocalSyncHostInfo> startLocalSyncHost({
    int port = LocalSyncPayload.defaultPort,
  }) async {
    final info = await _localSync.startHost(
      readLocalPayload: buildLocalSyncPayload,
      onMerged: applyLocalSyncPayload,
      port: port,
    );
    _syncHostInfo = info;
    notifyListeners();
    return info;
  }

  Future<void> stopLocalSyncHost() async {
    await _localSync.stopHost();
    _syncHostInfo = null;
    notifyListeners();
  }

  Future<int> syncWithHttpHost({
    required String hostAddress,
    required String pin,
  }) async {
    final merged = await _localSync.syncWithHttpHost(
      hostAddress: hostAddress,
      pin: pin,
      localPayload: buildLocalSyncPayload(),
    );
    await applyLocalSyncPayload(merged);
    return _reviews.length;
  }

  Future<List<PairedBluetoothDevice>> listPairedBluetoothDevices() =>
      _localSync.listPairedBluetoothDevices();

  Future<int> syncViaBluetooth({
    required String deviceAddress,
    required String pin,
  }) async {
    final merged = await _localSync.syncViaBluetooth(
      deviceAddress: deviceAddress,
      pin: pin,
      localPayload: buildLocalSyncPayload(),
    );
    await applyLocalSyncPayload(merged);
    return _reviews.length;
  }

  String exportBackupJson() {
    final mnemonicsMap = <String, Map<String, String>>{};
    for (final m in _customMnemonics) {
      mnemonicsMap.putIfAbsent(m.itemId, () => <String, String>{})[m.locale] =
          m.text;
    }
    final backup = ShirubeBackup(
      schemaVersion: ShirubeBackup.currentSchemaVersion,
      exportedAtUtc: _clock().toUtc(),
      uiLocale: _uiLocale,
      unlockedBatchIds: _batchProgress.unlockedBatchIds.toList(),
      completedBatchIds: _batchProgress.completedBatchIds.toList(),
      masteredScripts: _masteredScripts.toList(),
      customMnemonics: mnemonicsMap,
      reviews: _reviews,
      savedWords: _savedWords,
    );
    return encodePrettyBackup(backup);
  }

  Future<void> importBackupJson(String rawJson) async {
    var validated = BackupCodec.decode(rawJson);
    BackupCodec.validateKnownSavedWords(
      validated,
      content.allWords.map((word) => word.id).toSet(),
    );
    if (validated.schemaVersion == 1 && validated.completedBatchIds.isEmpty) {
      validated = validated.withCompletedBatchIds(
        validated.inferLegacyCompletedBatchIds(catalog),
      );
    }
    await _store.replaceFromBackup(validated);
    await initialize();
    await _syncHomeWidget();
  }

  UpdateCheckResult? _launchDetectedUpdate;
  bool _launchUpdateDismissed = false;
  UpdateCheckResult? get launchDetectedUpdate => _launchDetectedUpdate;
  bool get showLaunchUpdateBanner =>
      _launchDetectedUpdate != null && !_launchUpdateDismissed;

  void dismissLaunchUpdateBanner() {
    if (_launchUpdateDismissed) return;
    _launchUpdateDismissed = true;
    notifyListeners();
  }

  Future<void> checkForUpdatesOnLaunch() async {
    if (kIsWeb || !_selfUpdateEnabled) return;
    final today = todayLocal;
    if (!AutoUpdateCheckSchedule.isDue(
        lastCheckedOn: _lastUpdateCheckOn, today: today)) {
      return;
    }
    final result = await _updater.checkQuietly();
    // Offline launches record nothing, so the next launch tries again today.
    if (result == null) return;
    _lastUpdateCheckOn = today;
    await _store.savePref('lastUpdateCheckOn', today.toIsoDate());
    if (result.updateAvailable) {
      _launchDetectedUpdate = result;
      notifyListeners();
    }
  }

  Future<UpdateCheckResult> checkForUpdateDetails() =>
      _updater.checkWithManifest();

  Future<ReleaseNotes?> releaseNotesFor(String version) =>
      _updater.fetchReleaseNotes(version);

  Future<UpdateInstallOutcome> downloadAndInstallUpdate(
    ReleaseAsset asset, {
    void Function(int received, int total)? onProgress,
  }) async {
    if (!_selfUpdateEnabled) {
      throw const DomainError('SELF_UPDATE_DISABLED');
    }
    final verifiedPath =
        await _updater.downloadAndVerify(asset, onProgress: onProgress);
    final outcome = await _updater.launchVerifiedInstaller(verifiedPath);
    if (outcome == UpdateInstallOutcome.relaunching) {
      // The new process is already starting from the swapped folder; the sync
      // host would otherwise keep its port and Bluetooth channel busy.
      await stopLocalSyncHost();
      exit(0);
    }
    return outcome;
  }

  Future<AnkiBridgeResult> exportPendingToAnki() async {
    final pending = pendingAnkiNotes;
    if (pending.isEmpty) {
      return const AnkiBridgeResult(
        addedCount: 0,
        skippedCount: 0,
        target: 'none',
      );
    }
    // External bridge / HTTP call runs strictly outside any SQLite transaction.
    final result = await _ankiBridge.exportNotes(pending);
    final exportedIds = pending.map((n) => n.itemId).toList();
    await _store.markAnkiExported(
      exportedIds,
      result.target,
      _clock().toUtc(),
    );
    _exportedAnkiIds = <String>{..._exportedAnkiIds, ...exportedIds};
    notifyListeners();
    return result;
  }

  String buildAnkiTsv({bool onlyPending = false}) {
    final notes = onlyPending
        ? pendingAnkiNotes
        : <AnkiNoteDraft>[
            ...AnkiExportCodec.buildNotesForItems(
              items: learnedStudyItems,
              locale: _uiLocale,
              customMnemonics: _customMnemonicMapForLocale(),
            ),
            ...AnkiExportCodec.buildNotesForWords(
              words: progress.exportableWords,
              locale: _uiLocale,
            ),
          ];
    return AnkiExportCodec.encodeTsv(notes);
  }

  Future<String?> consumeInitialWidgetRoute() =>
      _widgetService.consumeInitialRoute();

  Future<void> _syncHomeWidget() async {
    final days = streak.currentDays;
    final due = dueReviewCount;
    await _widgetService.updateHomeWidget(
      streakDays: days,
      dueCount: due,
      streakLabel: streakLabel(days),
      dueLabel: due > 0
          ? t('study.due_summary', <String, Object>{'count': due})
          : t('review.all_caught_up'),
      ctaLabel: due > 0
          ? t('review.start_now', <String, Object>{'count': due})
          : t('study.start_session'),
    );
  }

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
      timeout: _aiTimeout(provider),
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
      lessonContext: _aiLessonContext(currentLessonId),
      knownSymbols: knownSymbols,
      weakItemIds: weakItemIds,
      currentLessonId: currentLessonId,
    );
    final client = ByokAiTutorHttpClient(config: _aiConfig, vault: _vault);
    return client.ask(request);
  }

  Duration _aiTimeout(AiProviderKind provider) =>
      provider == AiProviderKind.ollama
          ? const Duration(seconds: 90)
          : const Duration(seconds: 15);

  String _aiLessonContext(String? lessonId) {
    if (lessonId == null) return '';
    final lessons = <GrammarLesson>[
      ...content.lessons,
      ...content.writingLessons,
      ...content.readings,
    ];
    GrammarLesson? lesson;
    for (final candidate in lessons) {
      if (candidate.id == lessonId) {
        lesson = candidate;
        break;
      }
    }
    if (lesson == null) return '';

    final parts = <String>[
      'Title: ${lesson.titleFor(_uiLocale)}',
      if (lesson.summaryFor(_uiLocale) case final summary?) 'Summary: $summary',
      for (final step in lesson.steps)
        if (step.bodyFor(_uiLocale).isNotEmpty)
          'Teaching point: ${step.bodyFor(_uiLocale)}${step.pattern == null ? '' : ' Pattern: ${step.pattern}'}',
      for (final example in lesson.examples.take(12))
        'Example: ${example.sentence} — ${example.translationFor(_uiLocale)}',
      for (final scene in lesson.scenes)
        for (final line in scene.lines.take(12))
          'Story line: ${line.sentence} — ${line.translationFor(_uiLocale)}',
    ];
    return parts.join('\n');
  }

  @override
  void dispose() {
    _localSync.stopHost();
    _audio.dispose();
    super.dispose();
  }

  /// A corrupt stored date only means "never checked": the worst outcome is
  /// one extra update check, never a crash at startup.
  /// Only canonical links are ever saved, so a value that no longer parses
  /// was edited outside the app: treat it as no playlist rather than crash.
  static YouTubePlaylistLink? _parseStoredPlaylist(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return YouTubePlaylistLink.parse(raw);
    } on DomainError {
      return null;
    }
  }

  static CivilDate? _parseStoredDate(String? iso) {
    if (iso == null) return null;
    try {
      return CivilDate.parse(iso);
    } on DomainError {
      return null;
    }
  }
}
