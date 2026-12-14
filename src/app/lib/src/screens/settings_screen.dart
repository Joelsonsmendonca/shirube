import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shirube_core/shirube_core.dart';

import '../app_version.dart';
import '../services/ai_tutor_http_client.dart';
import '../services/local_sync_service.dart';
import '../services/ollama_model_lister.dart';
import '../state/app_controller.dart';
import '../theme/shirube_theme.dart';
import 'placement_quiz_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.ollamaModelLister,
  });

  final AppController controller;
  final OllamaModelLister? ollamaModelLister;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late AiProviderKind _aiProvider;
  late final TextEditingController _endpointCtrl;
  late final TextEditingController _modelCtrl;
  final TextEditingController _apiKeyCtrl = TextEditingController();

  final TextEditingController _syncAddrCtrl =
      TextEditingController(text: '127.0.0.1:${LocalSyncPayload.defaultPort}');
  final TextEditingController _syncPinCtrl = TextEditingController();
  bool _syncBusy = false;
  late final OllamaModelLister _ollamaLister =
      widget.ollamaModelLister ?? OllamaModelLister();
  List<String>? _ollamaModels;
  String? _ollamaTestError;
  bool _testingOllama = false;
  bool _ankiBusy = false;
  bool _updateBusy = false;
  UpdateCheckResult? _availableUpdate;
  double? _downloadProgress;
  late final TextEditingController _playlistCtrl;

  Future<void> _savePlaylist() async {
    final c = widget.controller;
    try {
      await c.setPlaylist(_playlistCtrl.text);
      _playlistCtrl.text = c.playlistUrl ?? '';
      _showMessage(c.t('settings.playlist_saved'));
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    }
  }

  Future<void> _removePlaylist() async {
    await widget.controller.clearPlaylist();
    _playlistCtrl.clear();
  }

  bool _useBluetoothSync = false;
  List<PairedBluetoothDevice> _pairedDevices = const <PairedBluetoothDevice>[];
  String? _selectedBtAddress;

  @override
  void initState() {
    super.initState();
    _availableUpdate = widget.controller.launchDetectedUpdate;
    _playlistCtrl =
        TextEditingController(text: widget.controller.playlistUrl ?? '');
    final cfg = widget.controller.aiConfig;
    _aiProvider = cfg.provider;
    _endpointCtrl = TextEditingController(text: cfg.endpointUrl);
    _modelCtrl = TextEditingController(text: cfg.model);
  }

  @override
  void dispose() {
    _endpointCtrl.dispose();
    _modelCtrl.dispose();
    _apiKeyCtrl.dispose();
    _syncAddrCtrl.dispose();
    _syncPinCtrl.dispose();
    _playlistCtrl.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup() async {
    final c = widget.controller;
    final jsonContent = c.exportBackupJson();
    final savedUri = await FilePicker.saveFile(
      dialogTitle: c.t('settings.backup_export'),
      fileName: 'shirube-backup-${c.todayLocal.toIsoDate()}.json',
      bytes: Uint8List.fromList(utf8.encode(jsonContent)),
      mimeType: 'application/json',
    );
    if (savedUri == null) return;
    _showMessage(c.t('backup.export_success'));
  }

  Future<void> _importBackup() async {
    final c = widget.controller;
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
    );
    if (picked.isEmpty) return;
    try {
      final bytes = await picked.first.readAsBytes();
      final raw = utf8.decode(bytes);
      await c.importBackupJson(raw);
      _showMessage(c.t('backup.import_success'));
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    } on FormatException {
      _showMessage(c.errorText('BACKUP_CORRUPT_JSON'));
    }
  }

  Future<void> _toggleHost() async {
    final c = widget.controller;
    if (c.syncHostInfo != null) {
      await c.stopLocalSyncHost();
      return;
    }
    try {
      await c.startLocalSyncHost();
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    }
  }

  Future<void> _refreshBluetoothDevices() async {
    final list = await widget.controller.listPairedBluetoothDevices();
    if (!mounted) return;
    setState(() {
      _pairedDevices = list;
      if (list.isNotEmpty && _selectedBtAddress == null) {
        _selectedBtAddress = list.first.address;
      }
    });
  }

  Future<void> _runLocalSync() async {
    final c = widget.controller;
    setState(() => _syncBusy = true);
    try {
      final int totalReviews;
      if (_useBluetoothSync) {
        final addr = _selectedBtAddress ?? '';
        if (addr.isEmpty) {
          throw const DomainError('SYNC_BT_UNREACHABLE');
        }
        totalReviews = await c.syncViaBluetooth(
          deviceAddress: addr,
          pin: _syncPinCtrl.text,
        );
      } else {
        totalReviews = await c.syncWithHttpHost(
          hostAddress: _syncAddrCtrl.text,
          pin: _syncPinCtrl.text,
        );
      }
      _showMessage(
          c.t('sync.success', <String, Object>{'reviews': totalReviews}));
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    } finally {
      if (mounted) setState(() => _syncBusy = false);
    }
  }

  Future<void> _sendToAnki() async {
    final c = widget.controller;
    if (c.pendingAnkiNotes.isEmpty) {
      _showMessage(c.t('anki.nothing_new'));
      return;
    }
    setState(() => _ankiBusy = true);
    try {
      final res = await c.exportPendingToAnki();
      _showMessage(
        c.t('anki.sent_success', <String, Object>{
          'added': res.addedCount,
          'skipped': res.skippedCount,
        }),
      );
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    } finally {
      if (mounted) setState(() => _ankiBusy = false);
    }
  }

  Future<void> _exportAnkiTsv() async {
    final c = widget.controller;
    final tsv = c.buildAnkiTsv();
    final savedUri = await FilePicker.saveFile(
      dialogTitle: c.t('anki.export_tsv'),
      fileName: 'shirube-anki-${c.todayLocal.toIsoDate()}.tsv',
      bytes: Uint8List.fromList(utf8.encode(tsv)),
      mimeType: 'text/tab-separated-values',
    );
    if (savedUri == null) return;
    _showMessage(c.t('anki.tsv_saved'));
  }

  Future<void> _checkUpdates() async {
    final c = widget.controller;
    setState(() => _updateBusy = true);
    try {
      final result = await c.checkForUpdateDetails();
      if (!mounted) return;
      final incompatibility = result.evaluation.incompatibilityCode;
      if (result.updateAvailable) {
        setState(() => _availableUpdate = result);
        _showMessage(
          c.t('update.available',
              <String, Object>{'version': result.latestVersion}),
        );
      } else if (incompatibility != null) {
        setState(() => _availableUpdate = null);
        _showMessage(c.errorText(incompatibility));
      } else {
        setState(() => _availableUpdate = null);
        _showMessage(
          c.t('settings.update_up_to_date',
              <String, Object>{'version': c.currentVersion}),
        );
      }
    } on DomainError catch (err) {
      if (mounted) _showMessage(c.errorText(err.code));
    } finally {
      if (mounted) setState(() => _updateBusy = false);
    }
  }

  Future<bool> _confirmInstall(String version, ReleaseNotes? notes) async {
    final c = widget.controller;
    final lines = notes?.linesFor(c.uiLocale) ?? const <String>[];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lines.isEmpty
            ? c.t(
                'update.install_confirm', <String, Object>{'version': version})
            : c.t('update.whats_new', <String, Object>{'version': version})),
        content: lines.isEmpty
            ? null
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text('・'),
                            Expanded(child: Text(line)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(c.t('update.not_now')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(c.t('update.install')),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _installVerifiedUpdate() async {
    final c = widget.controller;
    final update = _availableUpdate;
    final asset = update?.evaluation.asset;
    if (update == null || asset == null) return;
    setState(() => _updateBusy = true);
    final notes = await c.releaseNotesFor(update.latestVersion);
    if (!mounted) return;
    final confirmed = await _confirmInstall(update.latestVersion, notes);
    if (!mounted) return;
    if (!confirmed) {
      setState(() => _updateBusy = false);
      return;
    }
    setState(() => _downloadProgress = 0);
    _showMessage(c.t('update.downloading'));
    try {
      final outcome = await c.downloadAndInstallUpdate(
        asset,
        onProgress: (received, total) {
          if (mounted) {
            setState(() => _downloadProgress = (received / total).clamp(0, 1));
          }
        },
      );
      _showMessage(outcome == UpdateInstallOutcome.folderOpened
          ? c.t('update.folder_opened')
          : c.t('update.verified_ready'));
    } on DomainError catch (err) {
      _showMessage(c.errorText(err.code));
    } finally {
      if (mounted) {
        setState(() {
          _updateBusy = false;
          _downloadProgress = null;
        });
      }
    }
  }

  Future<void> _testOllama() async {
    setState(() {
      _testingOllama = true;
      _ollamaTestError = null;
      _ollamaModels = null;
    });
    try {
      final models = await _ollamaLister.listModels(_endpointCtrl.text);
      if (mounted) setState(() => _ollamaModels = models);
    } on DomainError catch (err) {
      if (mounted) setState(() => _ollamaTestError = err.code);
    } finally {
      if (mounted) setState(() => _testingOllama = false);
    }
  }

  List<Widget> _ollamaTestResult(AppController c, ShirubePalette palette) {
    final error = _ollamaTestError;
    final models = _ollamaModels;
    final style = TextStyle(fontSize: 12.5, color: palette.inkSecondary);
    if (error != null) {
      final text = error == 'AI_OFFLINE'
          ? c.t('settings.ai_test_offline')
          : c.errorText(error);
      return <Widget>[
        const SizedBox(height: 8),
        Text(text, style: style),
      ];
    }
    if (models == null) return const <Widget>[];
    if (models.isEmpty) {
      return <Widget>[
        const SizedBox(height: 8),
        Text(c.t('settings.ai_test_empty'), style: style),
      ];
    }
    return <Widget>[
      const SizedBox(height: 8),
      Text(
        c.t('settings.ai_test_found', <String, Object>{'count': models.length}),
        style: style,
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: <Widget>[
          for (final name in models)
            ChoiceChip(
              label: Text(name),
              selected: _modelCtrl.text.trim() == name,
              onSelected: (_) => setState(() => _modelCtrl.text = name),
            ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final palette = context.palette;
    final formattedTime =
        '${c.reminderHour.toString().padLeft(2, '0')}:${c.reminderMinute.toString().padLeft(2, '0')}';
    final hostInfo = c.syncHostInfo;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 36),
          children: <Widget>[
            Text(
              c.t('nav.settings'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 20),
            _GroupHeading(c.t('settings.group_study')),
            const SizedBox(height: 10),
            _SectionCard(
              title: c.t('settings.goal_section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    c.t('settings.goal_caption'),
                    style: TextStyle(fontSize: 13, color: palette.inkSecondary),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: const <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 1, label: Text('1')),
                      ButtonSegment<int>(value: 2, label: Text('2')),
                      ButtonSegment<int>(value: 3, label: Text('3')),
                    ],
                    selected: <int>{c.batchesPerDay},
                    onSelectionChanged: (v) => c.setBatchesPerDay(v.first),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.t('settings.writing_only')),
                    subtitle: Text(c.t('settings.writing_only_caption')),
                    value: c.reviewWritingOnly,
                    onChanged: c.setReviewWritingOnly,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.t('settings.left_handed')),
                    subtitle: Text(c.t('settings.left_handed_caption')),
                    value: c.leftHanded,
                    onChanged: c.setLeftHanded,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    c.t('settings.audio_speed'),
                    style: TextStyle(fontSize: 13, color: palette.inkSecondary),
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<bool>>[
                        ButtonSegment<bool>(
                          value: false,
                          label: Text(c.t('settings.audio_normal')),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text(c.t('settings.audio_slow')),
                        ),
                      ],
                      selected: <bool>{c.audioSlow},
                      onSelectionChanged: (v) => c.setAudioSlow(v.first),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('settings.placement_section'),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => PlacementQuizScreen(
                            controller: c,
                            script: 'hiragana',
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      c.isScriptMastered('hiragana')
                          ? Icons.check_circle_rounded
                          : Icons.quiz_outlined,
                      size: 16,
                    ),
                    label: Text(c.t('home.hiragana')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => PlacementQuizScreen(
                            controller: c,
                            script: 'katakana',
                          ),
                        ),
                      );
                    },
                    icon: Icon(
                      c.isScriptMastered('katakana')
                          ? Icons.check_circle_rounded
                          : Icons.quiz_outlined,
                      size: 16,
                    ),
                    label: Text(c.t('home.katakana')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('settings.playlist_section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: _playlistCtrl,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: c.t('settings.playlist_hint'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    children: <Widget>[
                      if (c.playlistUrl != null)
                        TextButton(
                          onPressed: _removePlaylist,
                          child: Text(c.t('settings.playlist_remove')),
                        ),
                      FilledButton(
                        onPressed: _savePlaylist,
                        child: Text(c.t('settings.playlist_save')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('settings.reminder_section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.t('settings.reminder_enable')),
                    value: c.reminderEnabled,
                    onChanged: (enabled) => c.updateReminder(
                      enabled: enabled,
                      hour: c.reminderHour,
                      minute: c.reminderMinute,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                            hour: c.reminderHour, minute: c.reminderMinute),
                      );
                      if (picked != null) {
                        await c.updateReminder(
                          enabled: c.reminderEnabled,
                          hour: picked.hour,
                          minute: picked.minute,
                        );
                      }
                    },
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: Text(
                      c.t('settings.reminder_time',
                          <String, Object>{'time': formattedTime}),
                    ),
                  ),
                  if (c.reminderPermissionDenied) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      c.t('reminder.permission_denied'),
                      style: TextStyle(fontSize: 13, color: palette.hankoSeal),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            _GroupHeading(c.t('settings.group_look')),
            const SizedBox(height: 10),
            _SectionCard(
              title: c.t('settings.language'),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment<String>(
                        value: 'pt-BR', label: Text('Português')),
                    ButtonSegment<String>(value: 'en', label: Text('English')),
                    ButtonSegment<String>(value: 'es', label: Text('Español')),
                  ],
                  selected: <String>{c.uiLocale},
                  onSelectionChanged: (v) => c.setLocale(v.first),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('settings.theme'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.t('settings.follow_system')),
                    value: c.followSystemTheme,
                    onChanged: c.setFollowSystemTheme,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _themeChip(c, ShirubeThemeId.sumiOled,
                          c.t('settings.theme_sumi_oled')),
                      _themeChip(
                          c, ShirubeThemeId.washi, c.t('settings.theme_washi')),
                      _themeChip(
                          c, ShirubeThemeId.dark, c.t('settings.theme_dark')),
                      _themeChip(
                          c, ShirubeThemeId.light, c.t('settings.theme_light')),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _GroupHeading(c.t('settings.group_integrations')),
            const SizedBox(height: 10),
            _SectionCard(
              title: c.t('settings.ai_section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DropdownButtonFormField<AiProviderKind>(
                    initialValue: _aiProvider,
                    decoration: InputDecoration(
                      labelText: c.t('settings.ai_provider'),
                      border: const OutlineInputBorder(),
                    ),
                    items: <DropdownMenuItem<AiProviderKind>>[
                      DropdownMenuItem<AiProviderKind>(
                        value: AiProviderKind.none,
                        child: Text(c.t('settings.ai_provider_none')),
                      ),
                      const DropdownMenuItem<AiProviderKind>(
                        value: AiProviderKind.gemini,
                        child: Text('Gemini'),
                      ),
                      const DropdownMenuItem<AiProviderKind>(
                        value: AiProviderKind.openaiCompatible,
                        child: Text('OpenAI-compatible'),
                      ),
                      const DropdownMenuItem<AiProviderKind>(
                        value: AiProviderKind.ollama,
                        child: Text('Ollama (local)'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _aiProvider = value;
                          if (value == AiProviderKind.ollama) {
                            if (_endpointCtrl.text.trim().isEmpty) {
                              _endpointCtrl.text = 'http://127.0.0.1:11434';
                            }
                            if (_modelCtrl.text.trim().isEmpty) {
                              _modelCtrl.text = 'qwen3:8b';
                            }
                          }
                        });
                      }
                    },
                  ),
                  if (_aiProvider != AiProviderKind.none) ...<Widget>[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _endpointCtrl,
                      decoration: InputDecoration(
                        labelText: c.t('settings.ai_endpoint'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _modelCtrl,
                      decoration: InputDecoration(
                        labelText: c.t('settings.ai_model'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (_aiProvider == AiProviderKind.ollama) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        c.t('settings.ai_ollama_help'),
                        style: TextStyle(
                            fontSize: 12, color: palette.inkSecondary),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _testingOllama ? null : _testOllama,
                          icon: const Icon(Icons.wifi_tethering, size: 18),
                          label: Text(c.t('settings.ai_test_connection')),
                        ),
                      ),
                      ..._ollamaTestResult(c, palette),
                    ],
                    if (_aiProvider != AiProviderKind.ollama) ...<Widget>[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _apiKeyCtrl,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: c.t('settings.ai_api_key'),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        await c.saveAiSettings(
                          provider: _aiProvider,
                          endpointUrl: _endpointCtrl.text,
                          model: _modelCtrl.text,
                          newApiKey: _apiKeyCtrl.text.isEmpty
                              ? null
                              : _apiKeyCtrl.text,
                        );
                        _apiKeyCtrl.clear();
                        _showMessage(c.t('settings.ai_saved'));
                      },
                      child: Text(c.t('settings.ai_save')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('anki.section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    c.t('anki.ready_summary', <String, Object>{
                      'count': c.pendingAnkiNotes.length,
                    }),
                    style:
                        TextStyle(fontSize: 13.5, color: palette.inkSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      FilledButton.icon(
                        onPressed: _ankiBusy ? null : _sendToAnki,
                        icon: const Icon(Icons.layers_rounded, size: 18),
                        label: Text(
                          (!kIsWeb && Platform.isAndroid)
                              ? c.t('anki.send_android')
                              : c.t('anki.send_desktop'),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _ankiBusy ? null : _exportAnkiTsv,
                        icon: const Icon(Icons.table_rows_rounded, size: 18),
                        label: Text(c.t('anki.export_tsv')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (c.mcpCommand case final command?) ...<Widget>[
              const SizedBox(height: 14),
              _SectionCard(
                title: c.t('settings.mcp_section'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      c.t('settings.mcp_hint'),
                      style: TextStyle(
                          fontSize: 13, color: context.palette.inkSecondary),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      command,
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: () => _copyMcpCommand(command),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(c.t('settings.mcp_copy')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            _GroupHeading(c.t('settings.group_data')),
            const SizedBox(height: 10),
            _SectionCard(
              title: c.t('settings.backup_section'),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _exportBackup,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(c.t('settings.backup_export')),
                  ),
                  OutlinedButton.icon(
                    onPressed: _importBackup,
                    icon: const Icon(Icons.upload_rounded, size: 18),
                    label: Text(c.t('settings.backup_import')),
                  ),
                ],
              ),
            ),
            if (c.selfUpdateEnabled) ...<Widget>[
              const SizedBox(height: 14),
              _SectionCard(
                title: c.t('settings.update_section'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: <Widget>[
                        OutlinedButton.icon(
                          onPressed: _updateBusy ? null : _checkUpdates,
                          icon:
                              const Icon(Icons.system_update_rounded, size: 18),
                          label: Text(c.t('settings.update_check')),
                        ),
                        if (_availableUpdate != null &&
                            _availableUpdate!.updateAvailable)
                          FilledButton.icon(
                            onPressed:
                                _updateBusy ? null : _installVerifiedUpdate,
                            icon: const Icon(Icons.verified_user_rounded,
                                size: 18),
                            label: Text(
                              c.t('update.install_now', <String, Object>{
                                'version': _availableUpdate!.latestVersion,
                              }),
                            ),
                          ),
                      ],
                    ),
                    if (_downloadProgress != null) ...<Widget>[
                      const SizedBox(height: 14),
                      LinearProgressIndicator(value: _downloadProgress),
                      const SizedBox(height: 6),
                      Text(
                        c.t('update.download_progress', <String, Object>{
                          'percent': (_downloadProgress! * 100).floor(),
                        }),
                        style: TextStyle(
                            fontSize: 12, color: palette.inkSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            _SectionCard(
              title: c.t('sync.section'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _toggleHost,
                          icon: Icon(
                            hostInfo == null
                                ? Icons.wifi_tethering_rounded
                                : Icons.stop_rounded,
                            size: 18,
                          ),
                          label: Text(
                            hostInfo == null
                                ? c.t('sync.host_start')
                                : c.t('sync.host_stop'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hostInfo != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.elevatedSurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: palette.accentIndigo),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SelectableText(
                            c.t('sync.host_ready', <String, Object>{
                              'address': hostInfo.primaryAddress,
                              'pin': hostInfo.pin,
                            }),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: palette.inkPrimary,
                            ),
                          ),
                          if (hostInfo.bluetoothActive) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              c.t('sync.bt_host_ready',
                                  <String, Object>{'pin': hostInfo.pin}),
                              style: TextStyle(
                                  fontSize: 13,
                                  color: palette.strokeOverlayMatch),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: <ButtonSegment<bool>>[
                        ButtonSegment<bool>(
                          value: false,
                          label: Text(c.t('sync.wifi_tab')),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text(c.t('sync.bt_tab')),
                        ),
                      ],
                      selected: <bool>{_useBluetoothSync},
                      onSelectionChanged: (sel) {
                        setState(() => _useBluetoothSync = sel.first);
                        if (sel.first) {
                          _refreshBluetoothDevices();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!_useBluetoothSync) ...<Widget>[
                    TextField(
                      controller: _syncAddrCtrl,
                      decoration: InputDecoration(
                        labelText: c.t('sync.client_address'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () {
                          _syncAddrCtrl.text =
                              '127.0.0.1:${LocalSyncPayload.defaultPort}';
                        },
                        icon: const Icon(Icons.usb_rounded, size: 16),
                        label: Text(c.t('sync.usb_preset')),
                      ),
                    ),
                  ] else ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedBtAddress,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: c.t('sync.bt_paired_device'),
                              border: const OutlineInputBorder(),
                            ),
                            selectedItemBuilder: (_) => _pairedDevices
                                .map(
                                  (d) => Text(
                                    d.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                                .toList(),
                            items: _pairedDevices
                                .map(
                                  (d) => DropdownMenuItem<String>(
                                    value: d.address,
                                    child: Text(
                                      '${d.name} (${d.address})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setState(() => _selectedBtAddress = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _refreshBluetoothDevices,
                          child: Text(c.t('sync.bt_refresh')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _syncPinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: c.t('sync.client_pin'),
                      counterText: '',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _syncBusy ? null : _runLocalSync,
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(c.t('sync.now')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              c.t('settings.installed_version',
                  <String, Object>{'version': appVersion}),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: palette.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyMcpCommand(String command) async {
    await Clipboard.setData(ClipboardData(text: command));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.controller.t('settings.mcp_copied'))),
    );
  }

  Widget _themeChip(AppController c, ShirubeThemeId id, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: c.themeId == id,
      onSelected: (_) => c.setTheme(id),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: context.palette.inkSecondary,
          ),
        ),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.sheetSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
