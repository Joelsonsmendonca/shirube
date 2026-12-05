const Map<String, String> enBundle = <String, String>{
  'app.title': 'Shirube',
  'app.subtitle': 'Calm daily Japanese writing & recall',
  'nav.home': 'Study',
  'nav.words': 'Words',
  'nav.grammar': 'Grammar',
  'nav.settings': 'Settings',
  'home.streak_days': '{days} day streak',
  'home.batches_title': 'Kana batches',
  'home.hiragana': 'Hiragana',
  'home.katakana': 'Katakana',
  'home.kanji': 'Kanji',
  'home.confusables': 'Confusable pairs',
  'home.batch_items_count': '{count} characters',
  'study.start_session': 'Start practice',
  'study.continue_batch': 'Continue batch',
  'study.due_summary': '{count} reviews due today',
  'study.batch_progress': '{done}/{total} completed',
  'study.step_mnemonic': 'Visual mnemonic & sound',
  'study.step_guided': 'Guided KanjiVG tracing',
  'study.step_freehand': 'Freehand recall',
  'study.ghost_hint': 'Ghost hint',
  'study.replay_audio': 'Listen again',
  'study.stylus_only': 'Stylus only',
  'study.finger_mode': 'Finger mode',
  'study.clear_canvas': 'Clear',
  'study.next_step': 'Next',
  'study.check_drawing': 'Compare overlay',
  'study.stroke_progress': 'Stroke {current} of {total}',
  'study.mini_words_title': 'Real words unlocked',
  'study.mini_words_empty':
      'Finish your first vowel batch to unlock real Japanese words.',
  'study.grammar_title': 'Zero-beginner grammar',
  'study.grammar_examples': 'Examples',
  'study.grammar_drill': 'Practice check',
  'study.grammar_correct': 'Correct! Scheduled in FSRS.',
  'study.grammar_retry': 'Not quite — try another particle.',
  'rating.again': 'Again',
  'rating.hard': 'Hard',
  'rating.good': 'Good',
  'rating.easy': 'Easy',
  'stroke.accepted': 'Clean stroke',
  'stroke.wrong_start': 'Start closer to the red seal dot',
  'stroke.wrong_direction': 'Try starting from the highlighted dot',
  'stroke.off_path': 'Stay closer to the guide line',
  'stroke.similarity': 'Visual match {percent}%',
  'reminder.title': 'Time for your daily writing practice',
  'reminder.body': '{count} items are ready for calm recall.',
  'reminder.permission_denied':
      'Notifications are disabled in system settings.',
  'settings.language': 'Interface language',
  'settings.theme': 'Appearance',
  'settings.follow_system': 'Follow system theme',
  'settings.theme_sumi_oled': 'Sumi OLED',
  'settings.theme_washi': 'Washi paper',
  'settings.theme_dark': 'Standard dark',
  'settings.theme_light': 'Standard light',
  'settings.reminder_section': 'Daily local reminder',
  'settings.reminder_enable': 'Enable daily reminder',
  'settings.reminder_time': 'Reminder time ({time})',
  'settings.backup_section': 'Offline backup',
  'settings.backup_export': 'Export JSON backup',
  'settings.backup_import': 'Import JSON backup',
  'settings.update_section': 'App updates',
  'settings.installed_version': 'v{version}',
  'settings.update_check': 'Check GitHub Releases',
  'settings.update_up_to_date': 'You are on the latest version ({version}).',
  'settings.ai_section': 'Optional AI Tutor (BYOK)',
  'settings.ai_provider': 'Provider',
  'settings.ai_provider_none': 'Disabled',
  'settings.ai_endpoint': 'API endpoint URL',
  'settings.ai_model': 'Model name',
  'settings.ai_api_key':
      'API key (stored in OS secure vault)', // pragma: allowlist secret -- UI translation label
  'settings.ai_save': 'Save AI settings',
  'settings.ai_saved': 'AI Tutor configuration saved securely.',
  'backup.export_success': 'Backup exported successfully.',
  'backup.import_success': 'Backup restored cleanly.',
  'update.available': 'Version {version} is available to install.',
  'ai.ask_tutor': 'Ask AI Tutor',
  'ai.question_hint': 'Ask about this lesson or particle',
  'ai.send': 'Ask',
  'mnemonic.edit_title': 'Personal mnemonic',
  'mnemonic.edit_hint': 'Write your own visual cue to remember this character',
  'mnemonic.save': 'Save cue',
  'mnemonic.visual_cue': 'Visual association',
  'sync.section': 'Local sync (Wi-Fi, USB, Bluetooth)',
  'sync.host_start': 'Start receiving (Host)',
  'sync.host_stop': 'Stop hosting',
  'sync.host_ready': 'Listening on {address} — PIN: {pin}',
  'sync.bt_host_ready': 'Bluetooth RFCOMM listening — PIN: {pin}',
  'sync.client_address': 'Host IP:port (Wi-Fi or 127.0.0.1 for USB)',
  'sync.client_pin': '6-digit PIN',
  'sync.usb_preset': 'USB cable (127.0.0.1)',
  'sync.bt_tab': 'Bluetooth direct',
  'sync.bt_paired_device': 'Paired Bluetooth device',
  'sync.bt_refresh': 'Scan paired',
  'sync.now': 'Sync now',
  'sync.success': 'Synced cleanly ({reviews} reviews total).',
  'home.review_due_today': 'Due today: {count}',
  'home.review_next_tomorrow': 'All caught up. Next review tomorrow: {count}',
  'home.review_next_in_days':
      'All caught up. Next review in {days} days: {count}',
  'home.review_not_started': 'Learn your first batch to start reviews.',
  'home.review_now': 'Review now',
  'review.title': 'FSRS review',
  'review.start_now': 'Review due ({count})',
  'review.all_caught_up': 'All caught up today',
  'review.all_caught_up_hint':
      'No overdue cards right now. Practice confusable pairs or start the next batch.',
  'review.prompt_draw': 'Draw from memory: {reading}',
  'review.prompt_draw_kanji': 'Draw from memory: {meaning} ({reading})',
  'kanji.on_readings': 'on: {readings}',
  'kanji.kun_readings': 'kun: {readings}',
  'kanji.example': '{written} ({kana}): {meaning}',
  'review.progress': '{done}/{total} due',
  'review.completed': 'Daily FSRS review complete!',
  'confusable.title': 'Confusable pairs drill',
  'confusable.subtitle': 'Quick 2-minute training on look-alike kana',
  'confusable.prompt': 'Listen and choose the character for "{reading}"',
  'confusable.correct': 'Spot on!',
  'confusable.wrong': 'That was {chosen} ({chosenReading}). Target: {target}',
  'confusable.score': 'Round complete: {correct}/{total} accurate',
  'confusable.play_again': 'New round',
  'anki.section': 'Anki companion export',
  'anki.ready_summary': '{count} learned items ready for Anki',
  'anki.send_android': 'Send to AnkiDroid',
  'anki.send_desktop': 'Send via AnkiConnect',
  'anki.export_tsv': 'Export .tsv file',
  'anki.sent_success':
      'Exported {added} new notes to Anki ({skipped} already present).',
  'anki.tsv_saved': 'Anki TSV file exported successfully.',
  'anki.nothing_new': 'All learned items are already exported to Anki.',
  'update.downloading': 'Downloading and verifying SHA-256…',
  'update.download_progress': 'Downloading: {percent}%',
  'update.view': 'View',
  'update.whats_new': 'What\'s new in {version}',
  'update.install_confirm': 'Install version {version}?',
  'update.install': 'Install',
  'update.not_now': 'Not now',
  'update.folder_opened':
      'Update downloaded and verified. I opened its folder: install the file from there, because Shirube was installed from the .deb.',
  'update.install_now': 'Install {version}',
  'update.verified_ready': 'Verified SHA-256 cleanly. Launching installer…',
  'error.generic': 'Something went wrong ({code}).',
  'error.SYNC_PIN_INVALID':
      'Wrong PIN. Check the 6-digit PIN shown on the other device.',
  'error.SYNC_PIN_LOCKED':
      'Too many wrong PIN attempts. Stop and reopen receiving on the other device to get a new PIN.',
  'error.SYNC_PIN_EXPIRED':
      'The PIN expired. Reopen receiving on the other device and use the new PIN.',
  'error.SYNC_TIMEOUT':
      'The other device took too long to respond. Check that receiving is still open and try again.',
  'error.SYNC_UNREACHABLE':
      'Couldn\'t connect to that address. Check that both devices are on the same Wi-Fi network and that receiving is open on the other one.',
  'error.SYNC_INVALID_ADDRESS':
      'Enter the address shown on the other device, as IP:port.',
  'error.SYNC_HTTP_ERROR':
      'The other device answered with an error. Update Shirube on both devices and try again.',
  'error.SYNC_UNSUPPORTED_VERSION':
      'The other device uses a different sync version. Update Shirube on both devices.',
  'error.SYNC_CORRUPT_JSON':
      'The received data arrived corrupted and nothing was changed. Try again.',
  'error.SYNC_INVALID_FIELD':
      'The received data has an invalid format and nothing was changed. Update Shirube on both devices.',
  'error.SYNC_UNKNOWN_FIELD':
      'The received data came from a different Shirube version and nothing was changed. Update Shirube on both devices.',
  'error.SYNC_FAILED': 'Sync failed on the other device. Try again.',
  'error.SYNC_HOST_UNSUPPORTED_WEB':
      'The web version can\'t open receiving. Open receiving in the PC or phone app.',
  'error.SYNC_BT_UNREACHABLE':
      'Couldn\'t connect over Bluetooth. Open receiving on the other device, check that it\'s paired and nearby, and try again.',
  'error.SYNC_BT_UNSUPPORTED':
      'Bluetooth sync isn\'t available on this device. Use Wi-Fi or a USB cable.',
  'error.SYNC_BT_FAILED':
      'The Bluetooth connection dropped mid-sync. Move the devices closer and try again.',
  'error.SYNC_BT_PERMISSION_DENIED':
      'Shirube needs the Nearby devices permission to use Bluetooth. Allow it in system settings.',
  'error.SYNC_BT_DISABLED': 'Bluetooth is off. Turn it on and try again.',
  'error.BACKUP_CORRUPT_JSON':
      'The backup file is corrupt or is not a Shirube backup. Your progress was not changed.',
  'error.BACKUP_INVALID_FIELD':
      'The backup has an invalid field. Your progress was not changed.',
  'error.BACKUP_UNKNOWN_FIELD':
      'The backup has an unknown field. Your progress was not changed.',
  'error.BACKUP_UNSUPPORTED_VERSION':
      'This backup comes from a newer Shirube version. Update the app and try again.',
  'error.UPDATE_CHECK_FAILED':
      'Could not check for updates right now. Try again later.',
  'error.UPDATE_OFFLINE':
      'No internet to check for updates. Try again when you are online.',
  'error.UPDATE_DOWNLOAD_TIMEOUT':
      'The download stopped responding. Check your internet and try again.',
  'error.UPDATE_DOWNLOAD_FAILED':
      'Could not download the update. Try again later.',
  'error.UPDATE_HASH_MISMATCH':
      'The downloaded file does not match the published one (SHA-256) and was discarded. Nothing was installed.',
  'error.UPDATE_MANIFEST_INVALID_JSON':
      'The new version information was unreadable. Try again later.',
  'error.UPDATE_MANIFEST_INVALID_FIELD':
      'The new version information has an invalid field. Try again later.',
  'error.UPDATE_MANIFEST_UNKNOWN_FIELD':
      'The new version information has an unknown field. Download the new version from the GitHub page.',
  'error.UPDATE_INVALID_VERSION':
      'The new version number is invalid. Try again later.',
  'error.UPDATE_PLATFORM_ASSET_MISSING':
      'The new version has no installer for this system yet.',
  'error.UPDATE_OS_UNSUPPORTED':
      'The new version needs a newer operating system than this device has.',
  'error.UPDATE_FILE_MISSING':
      'The downloaded installer disappeared before opening. Try updating again.',
  'error.UPDATE_INSTALL_FAILED':
      'Could not open the installer. Allow Shirube to install apps in the device settings and try again.',
  'error.UPDATE_WEB_UNSUPPORTED':
      'On the web, Shirube updates itself when you reload the page.',
  'error.ANKI_CONNECT_UNREACHABLE':
      'Anki did not respond. Open Anki on your computer with the AnkiConnect add-on and try again.',
  'error.ANKI_CONNECT_INVALID_RESPONSE':
      'AnkiConnect sent an unexpected reply. Update the add-on and try again.',
  'error.ANKI_CONNECT_ERROR':
      'Anki refused the export. Check that Anki is open with no dialog windows.',
  'error.ANKI_PLATFORM_UNSUPPORTED':
      'Sending straight to Anki does not work on this system. Export the .tsv file instead.',
  'error.ANKI_DROID_NOT_INSTALLED':
      'AnkiDroid is not installed. Install it from the store or export the .tsv file.',
  'error.ANKI_DROID_PERMISSION_DENIED':
      'Shirube has no permission to use AnkiDroid. Tap export again and accept the request.',
  'error.ANKI_DROID_UNAVAILABLE':
      'AnkiDroid did not respond. Open AnkiDroid once and try again.',
  'error.ANKI_DROID_FAILED': 'AnkiDroid did not accept the cards. Try again.',
  'error.ANKI_DROID_EXPORT_FAILED':
      'AnkiDroid did not accept the cards. Try again.',
  'error.ANKI_DROID_DECK_ERROR':
      'Could not create the Shirube deck in AnkiDroid. Open AnkiDroid and try again.',
  'error.ANKI_DROID_MODEL_ERROR':
      'Could not create the Shirube note type in AnkiDroid. Open AnkiDroid and try again.',
  'error.AI_TIMEOUT': 'The AI tutor took too long to respond. Try again later.',
  'error.AI_OFFLINE':
      'No internet to reach the AI tutor. Try again when you are online.',
  'error.AI_API_KEY_MISSING':
      'The AI tutor API key is missing. Add it in Settings.',
  'error.AI_EMPTY_QUESTION': 'Write a question before sending.',
  'error.AI_TUTOR_DISABLED': 'The AI tutor is off. Turn it on in Settings.',
  'error.AI_HTTP_ERROR':
      'The AI service refused the request. Check the key and model in Settings.',
  'error.AI_RESPONSE_INVALID_JSON':
      'The AI tutor replied in an unreadable format. Try again.',
  'error.AI_RESPONSE_INVALID_FIELD':
      'The AI tutor replied with an invalid field. Try again.',
  'error.AI_RESPONSE_UNKNOWN_FIELD':
      'The AI tutor replied with an unknown field. Try again.',
  'settings.mcp_section': 'Local MCP server',
  'settings.mcp_hint':
      'Paste this command into your agent\'s MCP settings (Claude, Codex, Antigravity). It only reads your progress on this computer.',
  'settings.mcp_copy': 'Copy command',
  'settings.mcp_copied': 'Command copied',
  'settings.playlist_section': 'Your YouTube playlist',
  'settings.playlist_hint': 'Paste the playlist link',
  'settings.playlist_save': 'Save',
  'settings.playlist_remove': 'Remove',
  'settings.playlist_saved': 'Playlist saved. It shows on the home screen.',
  'home.reading_subtitle':
      'You finished a stage: read a short text with what you learned.',
  'home.lesson_subtitle': 'A short lesson before you go on: about 3 minutes.',
  'home.listen_title': 'Listen to Japanese',
  'home.listen_subtitle': 'Open your YouTube playlist',
  'error.PLAYLIST_INVALID_URL':
      'This is not a YouTube link. In the playlist, tap Share and copy the link.',
  'error.PLAYLIST_MISSING_LIST':
      'This link is for a video, not a playlist. Open the playlist and copy its link.',
  'error.LINK_OPEN_FAILED': 'Could not open the link on this device.',
  'path.title': 'Your path',
  'path.stage_label': 'Stage {index} of {count}: {name}',
  'path.progress': '{done} of {total}',
  'path.hiragana': 'Hiragana',
  'path.katakana': 'Katakana',
  'path.words': 'First words',
  'path.grammar': 'Basic grammar',
  'path.kanji': 'Kanji',
  'path.coming_soon': 'Coming soon',
  'path.done': 'Done',
  'path.kanji_locked': 'Opens once hiragana and katakana are done.',
  'path.words_hint': 'In Words, tap I can read it on the words you can read.',
  'path.grammar_hint': 'In Grammar, get each lesson\'s exercise right.',
  'path.kana_hint': 'Finish the batches on the home screen.',
  'path.next_lesson_missing': 'Next lesson: still to learn {kana}',
  'goal.met': 'Today\'s goal done',
  'goal.reviews': 'Today\'s goal: clear {count} reviews',
  'goal.new': 'Today\'s goal: {done} of {target} new kana',
  'settings.goal_section': 'Daily goal',
  'settings.writing_only': 'Review by writing only',
  'settings.writing_only_caption':
      'Reviews leave out words and lesson exercises.',
  'settings.goal_caption': 'New batches per day (5 kana each)',
  'grammar.locked_missing': 'Still to learn: {kana}',
  'lessons.writing_title': 'How the writing works',
  'lessons.grammar_title': 'Grammar',
  'lessons.reading_title': 'Readings',
  'lessons.reading_locked': 'Opens when you finish the {stage} stage.',
  'lessons.writing_locked': 'Opens when you reach this part of the path.',
  'lesson.start': 'Start lesson',
  'lesson.again': 'Review lesson',
  'lesson.next': 'Continue',
  'lesson.check': 'Check',
  'lesson.right': 'Right!',
  'lesson.wrong': 'Right answer: {answer}',
  'lesson.retry': 'Once more, take your time',
  'lesson.listen': 'Listen',
  'lesson.reading_hint': 'Read the text at your own pace.',
  'lesson.show_translation': 'Show translation',
  'lesson.hide_translation': 'Hide translation',
  'lesson.tap_word': 'Tap a word to see how it reads and what it means.',
  'lesson.word_reading': '{surface} ({reading}): {meaning}',
  'lesson.word_meaning': '{surface}: {meaning}',
  'lesson.clear': 'Clear',
  'lesson.finished': 'Lesson finished',
  'lesson.finished_score': '{right} of {total} right on the first try.',
  'lesson.finish': 'Back to lessons',
  'lesson.exit': 'Leave lesson',
  'lesson.progress': 'Screen {n} of {total}',
  'grammar.completed': 'Done',
  'words.practice': 'Practise',
  'words.draw': 'Write by hand',
  'words.drill_listen': 'Listen and pick what the word means.',
  'words.drill_read': 'What does this word mean?',
  'words.drill_build': 'Build the word: {meaning}',
  'words.read_done': 'You can already read this word',
};
