const Map<String, String> ptBrBundle = <String, String>{
  'app.title': 'Shirube',
  'app.subtitle': 'Escrita e memorização calma de japonês todo dia',
  'nav.home': 'Estudar',
  'nav.words': 'Palavras',
  'nav.grammar': 'Gramática',
  'nav.settings': 'Ajustes',
  'home.streak_days': '{days} dias seguidos',
  'home.batches_title': 'Lotes de Kana',
  'home.hiragana': 'Hiragana',
  'home.katakana': 'Katakana',
  'home.kanji': 'Kanji',
  'home.confusables': 'Pares confusos',
  'home.batch_items_count': '{count} caracteres',
  'study.start_session': 'Começar prática',
  'study.continue_batch': 'Continuar lote',
  'study.due_summary': '{count} revisões pendentes hoje',
  'study.batch_progress': '{done}/{total} concluídos',
  'study.step_mnemonic': 'Mnemônico visual e som',
  'study.step_guided': 'Traço guiado (KanjiVG)',
  'study.step_freehand': 'Escrita livre de memória',
  'study.ghost_hint': 'Dica fantasma',
  'study.replay_audio': 'Ouvir de novo',
  'study.stylus_only': 'Só caneta',
  'study.finger_mode': 'Modo dedo',
  'study.clear_canvas': 'Limpar',
  'study.next_step': 'Avançar',
  'study.check_drawing': 'Comparar traço',
  'study.stroke_progress': 'Traço {current} de {total}',
  'study.mini_words_title': 'Palavras reais desbloqueadas',
  'study.mini_words_empty':
      'Conclua o primeiro lote de vogais para desbloquear palavras reais.',
  'study.grammar_title': 'Gramática do zero',
  'study.grammar_examples': 'Exemplos',
  'study.grammar_drill': 'Exercício rápido',
  'study.grammar_correct': 'Correto! Agendado no FSRS.',
  'study.grammar_retry': 'Quase lá — tente outra partícula.',
  'rating.again': 'De novo',
  'rating.hard': 'Difícil',
  'rating.good': 'Bom',
  'rating.easy': 'Fácil',
  'stroke.accepted': 'Traço limpo',
  'stroke.wrong_start': 'Comece mais perto do ponto vermelho',
  'stroke.wrong_direction': 'Tente começar pelo ponto destacado',
  'stroke.off_path': 'Siga mais perto da linha guia',
  'stroke.similarity': 'Semelhança visual {percent}%',
  'reminder.title': 'Hora da sua prática diária de escrita',
  'reminder.body': '{count} itens estão prontos para revisão.',
  'reminder.permission_denied':
      'As notificações estão desativadas nas configurações do sistema.',
  'settings.language': 'Idioma da interface',
  'settings.theme': 'Aparência',
  'settings.follow_system': 'Seguir tema do sistema',
  'settings.theme_sumi_oled': 'Sumi OLED',
  'settings.theme_washi': 'Papel Washi',
  'settings.theme_dark': 'Escuro padrão',
  'settings.theme_light': 'Claro padrão',
  'settings.reminder_section': 'Lembrete diário local',
  'settings.reminder_enable': 'Ativar lembrete diário',
  'settings.reminder_time': 'Horário do lembrete ({time})',
  'settings.backup_section': 'Backup offline',
  'settings.backup_export': 'Exportar backup JSON',
  'settings.backup_import': 'Importar backup JSON',
  'settings.update_section': 'Atualizações do app',
  'settings.installed_version': 'v{version}',
  'settings.update_check': 'Verificar GitHub Releases',
  'settings.update_up_to_date':
      'Você já está na versão mais recente ({version}).',
  'settings.ai_section': 'Tutor IA opcional (BYOK)',
  'settings.ai_provider': 'Provedor',
  'settings.ai_provider_none': 'Desativado',
  'settings.ai_endpoint': 'URL do endpoint da API',
  'settings.ai_model': 'Nome do modelo',
  'settings.ai_api_key':
      'Chave da API (salva no cofre seguro do SO)', // pragma: allowlist secret -- UI translation label
  'settings.ai_save': 'Salvar ajustes de IA',
  'settings.ai_saved': 'Configuração do Tutor IA salva com segurança.',
  'backup.export_success': 'Backup exportado com sucesso.',
  'backup.import_success': 'Backup restaurado com segurança.',
  'update.available': 'A versão {version} está disponível para instalar.',
  'ai.ask_tutor': 'Perguntar ao Tutor IA',
  'ai.question_hint': 'Tire uma dúvida sobre esta lição ou partícula',
  'ai.send': 'Perguntar',
  'mnemonic.edit_title': 'Mnemônico pessoal',
  'mnemonic.edit_hint':
      'Escreva sua própria dica visual para lembrar este caractere',
  'mnemonic.save': 'Salvar dica',
  'mnemonic.visual_cue': 'Associação visual',
  'sync.section': 'Sync local (Wi-Fi, Cabo USB e Bluetooth)',
  'sync.host_start': 'Abrir recepção (Host)',
  'sync.host_stop': 'Encerrar recepção',
  'sync.host_ready': 'Aguardando em {address} — PIN: {pin}',
  'sync.bt_host_ready': 'Bluetooth RFCOMM ativo — PIN: {pin}',
  'sync.client_address': 'IP:porta do Host (Wi-Fi ou 127.0.0.1 no cabo USB)',
  'sync.client_pin': 'PIN de 6 dígitos',
  'sync.usb_preset': 'Cabo USB (127.0.0.1)',
  'sync.bt_tab': 'Bluetooth direto',
  'sync.bt_paired_device': 'Dispositivo Bluetooth pareado',
  'sync.bt_refresh': 'Listar pareados',
  'sync.now': 'Sincronizar agora',
  'sync.success': 'Sincronizado com sucesso ({reviews} revisões no total).',
  'home.review_due_today': 'Para revisar hoje: {count}',
  'home.review_next_tomorrow': 'Tudo em dia. Próxima revisão amanhã: {count}',
  'home.review_next_in_days':
      'Tudo em dia. Próxima revisão em {days} dias: {count}',
  'home.review_not_started':
      'Aprenda o primeiro lote para começar as revisões.',
  'home.review_now': 'Revisar agora',
  'review.title': 'Revisão FSRS',
  'review.start_now': 'Revisar pendentes ({count})',
  'review.all_caught_up': 'Tudo em dia hoje',
  'review.all_caught_up_hint':
      'Nenhuma revisão vencida agora. Pratique pares confusos ou avance para o próximo lote.',
  'review.prompt_draw': 'Escreva de memória: {reading}',
  'review.prompt_draw_kanji': 'Escreva de memória: {meaning} ({reading})',
  'kanji.on_readings': 'on: {readings}',
  'kanji.kun_readings': 'kun: {readings}',
  'kanji.example': '{written} ({kana}): {meaning}',
  'review.progress': '{done}/{total} pendentes',
  'review.completed': 'Revisão FSRS de hoje concluída!',
  'confusable.title': 'Treino de pares confusos',
  'confusable.subtitle': 'Treino rápido de 2 min para kanas parecidos',
  'confusable.prompt': 'Ouça e toque no caractere de "{reading}"',
  'confusable.correct': 'Acertou em cheio!',
  'confusable.wrong': 'Esse é {chosen} ({chosenReading}). O alvo era {target}',
  'confusable.score': 'Rodada concluída: {correct}/{total} acertos',
  'confusable.play_again': 'Nova rodada',
  'anki.section': 'Exportação para o Anki',
  'anki.ready_summary': '{count} itens aprendidos prontos para o Anki',
  'anki.send_android': 'Enviar para AnkiDroid',
  'anki.send_desktop': 'Enviar via AnkiConnect',
  'anki.export_tsv': 'Exportar arquivo .tsv',
  'anki.sent_success':
      'Enviadas {added} notas novas ao Anki ({skipped} já existiam).',
  'anki.tsv_saved': 'Arquivo .tsv do Anki exportado com sucesso.',
  'anki.nothing_new': 'Todos os itens aprendidos já foram enviados ao Anki.',
  'update.downloading': 'Baixando e validando SHA-256…',
  'update.download_progress': 'Baixando: {percent}%',
  'update.view': 'Ver',
  'update.whats_new': 'Novidades da versão {version}',
  'update.install_confirm': 'Instalar a versão {version}?',
  'update.install': 'Instalar',
  'update.not_now': 'Agora não',
  'update.folder_opened':
      'Atualização baixada e verificada. Abri a pasta: instale o arquivo por lá, porque o Shirube foi instalado pelo .deb.',
  'update.install_now': 'Instalar {version}',
  'update.verified_ready': 'SHA-256 verificado. Abrindo instalador…',
  'error.generic': 'Ocorreu um erro ({code}).',
  'error.SYNC_PIN_INVALID':
      'PIN incorreto. Confira o PIN de 6 dígitos mostrado no outro aparelho.',
  'error.SYNC_PIN_LOCKED':
      'Muitas tentativas com PIN errado. Encerre e abra a recepção de novo no outro aparelho para gerar um PIN novo.',
  'error.SYNC_PIN_EXPIRED':
      'O PIN expirou. Abra a recepção de novo no outro aparelho e use o PIN novo.',
  'error.SYNC_TIMEOUT':
      'O outro aparelho demorou demais para responder. Confira se a recepção ainda está aberta e tente de novo.',
  'error.SYNC_UNREACHABLE':
      'Não foi possível conectar a esse endereço. Confira se os dois aparelhos estão na mesma rede Wi-Fi e se a recepção está aberta no outro.',
  'error.SYNC_INVALID_ADDRESS':
      'Digite o endereço mostrado no outro aparelho, no formato IP:porta.',
  'error.SYNC_HTTP_ERROR':
      'O outro aparelho respondeu com um erro. Atualize o Shirube nos dois aparelhos e tente de novo.',
  'error.SYNC_UNSUPPORTED_VERSION':
      'O outro aparelho usa outra versão da sincronização. Atualize o Shirube nos dois aparelhos.',
  'error.SYNC_CORRUPT_JSON':
      'Os dados recebidos chegaram corrompidos e nada foi alterado. Tente de novo.',
  'error.SYNC_INVALID_FIELD':
      'Os dados recebidos têm um formato inválido e nada foi alterado. Atualize o Shirube nos dois aparelhos.',
  'error.SYNC_UNKNOWN_FIELD':
      'Os dados recebidos vieram de uma versão diferente do Shirube e nada foi alterado. Atualize o Shirube nos dois aparelhos.',
  'error.SYNC_FAILED':
      'A sincronização falhou no outro aparelho. Tente de novo.',
  'error.SYNC_HOST_UNSUPPORTED_WEB':
      'A versão web não pode abrir a recepção. Abra a recepção no app do PC ou do celular.',
  'error.SYNC_BT_UNREACHABLE':
      'Não foi possível conectar por Bluetooth. Abra a recepção no outro aparelho, confira se ele está pareado e por perto, e tente de novo.',
  'error.SYNC_BT_UNSUPPORTED':
      'A sincronização por Bluetooth não está disponível neste aparelho. Use Wi-Fi ou cabo USB.',
  'error.SYNC_BT_FAILED':
      'A conexão Bluetooth caiu no meio da sincronização. Aproxime os aparelhos e tente de novo.',
  'error.SYNC_BT_PERMISSION_DENIED':
      'O Shirube precisa da permissão de dispositivos próximos para usar o Bluetooth. Libere nas configurações do sistema.',
  'error.SYNC_BT_DISABLED':
      'O Bluetooth está desligado. Ligue e tente de novo.',
  'error.BACKUP_CORRUPT_JSON':
      'O arquivo de backup está corrompido ou não é um backup do Shirube. Seu progresso não foi alterado.',
  'error.BACKUP_INVALID_FIELD':
      'O backup tem um campo inválido. Seu progresso não foi alterado.',
  'error.BACKUP_UNKNOWN_FIELD':
      'O backup tem um campo desconhecido. Seu progresso não foi alterado.',
  'error.BACKUP_UNSUPPORTED_VERSION':
      'Este backup veio de uma versão mais nova do Shirube. Atualize o app e tente de novo.',
  'error.UPDATE_CHECK_FAILED':
      'Não foi possível verificar atualizações agora. Tente de novo mais tarde.',
  'error.UPDATE_OFFLINE':
      'Sem internet para verificar atualizações. Tente de novo quando estiver conectado.',
  'error.UPDATE_DOWNLOAD_TIMEOUT':
      'O download parou de responder. Verifique a internet e tente de novo.',
  'error.UPDATE_DOWNLOAD_FAILED':
      'Não foi possível baixar a atualização. Tente de novo mais tarde.',
  'error.UPDATE_HASH_MISMATCH':
      'O arquivo baixado não confere com o publicado (SHA-256) e foi descartado. Nada foi instalado.',
  'error.UPDATE_MANIFEST_INVALID_JSON':
      'As informações da nova versão vieram ilegíveis. Tente de novo mais tarde.',
  'error.UPDATE_MANIFEST_INVALID_FIELD':
      'As informações da nova versão têm um campo inválido. Tente de novo mais tarde.',
  'error.UPDATE_MANIFEST_UNKNOWN_FIELD':
      'As informações da nova versão têm um campo desconhecido. Baixe a versão nova pelo site do GitHub.',
  'error.UPDATE_INVALID_VERSION':
      'O número da nova versão é inválido. Tente de novo mais tarde.',
  'error.UPDATE_PLATFORM_ASSET_MISSING':
      'A nova versão ainda não tem instalador para este sistema.',
  'error.UPDATE_OS_UNSUPPORTED':
      'A nova versão precisa de um sistema operacional mais novo que o deste aparelho.',
  'error.UPDATE_FILE_MISSING':
      'O instalador baixado sumiu antes de abrir. Tente atualizar de novo.',
  'error.UPDATE_INSTALL_FAILED':
      'Não foi possível abrir o instalador. Permita instalar apps do Shirube nas configurações do aparelho e tente de novo.',
  'error.UPDATE_WEB_UNSUPPORTED':
      'Na versão web, o Shirube se atualiza sozinho ao recarregar a página.',
  'error.ANKI_CONNECT_UNREACHABLE':
      'O Anki não respondeu. Abra o Anki no computador com o complemento AnkiConnect e tente de novo.',
  'error.ANKI_CONNECT_INVALID_RESPONSE':
      'O AnkiConnect respondeu algo inesperado. Atualize o complemento e tente de novo.',
  'error.ANKI_CONNECT_ERROR':
      'O Anki recusou o envio. Confira se o Anki está aberto e sem janelas de diálogo.',
  'error.ANKI_PLATFORM_UNSUPPORTED':
      'O envio direto ao Anki não funciona neste sistema. Exporte o arquivo .tsv.',
  'error.ANKI_DROID_NOT_INSTALLED':
      'O AnkiDroid não está instalado. Instale pela loja ou exporte o arquivo .tsv.',
  'error.ANKI_DROID_PERMISSION_DENIED':
      'O Shirube não tem permissão para usar o AnkiDroid. Toque em enviar de novo e aceite o pedido.',
  'error.ANKI_DROID_UNAVAILABLE':
      'O AnkiDroid não respondeu. Abra o AnkiDroid uma vez e tente de novo.',
  'error.ANKI_DROID_FAILED':
      'O AnkiDroid não aceitou os cartões. Tente de novo.',
  'error.ANKI_DROID_EXPORT_FAILED':
      'O AnkiDroid não aceitou os cartões. Tente de novo.',
  'error.ANKI_DROID_DECK_ERROR':
      'Não foi possível criar o baralho Shirube no AnkiDroid. Abra o AnkiDroid e tente de novo.',
  'error.ANKI_DROID_MODEL_ERROR':
      'Não foi possível criar o tipo de nota Shirube no AnkiDroid. Abra o AnkiDroid e tente de novo.',
  'error.AI_TIMEOUT':
      'O tutor IA demorou demais para responder. Tente novamente.',
  'error.AI_OFFLINE':
      'Sem internet para falar com o tutor IA. Tente de novo quando estiver conectado.',
  'error.AI_API_KEY_MISSING':
      'Falta a chave de API do tutor IA. Coloque a chave em Ajustes.',
  'error.AI_EMPTY_QUESTION': 'Escreva uma pergunta antes de enviar.',
  'error.AI_TUTOR_DISABLED': 'O tutor IA está desligado. Ligue em Ajustes.',
  'error.AI_HTTP_ERROR':
      'O serviço de IA recusou o pedido. Confira a chave e o modelo em Ajustes.',
  'error.AI_RESPONSE_INVALID_JSON':
      'O tutor IA respondeu num formato ilegível. Tente de novo.',
  'error.AI_RESPONSE_INVALID_FIELD':
      'O tutor IA respondeu com um campo inválido. Tente de novo.',
  'error.AI_RESPONSE_UNKNOWN_FIELD':
      'O tutor IA respondeu com um campo desconhecido. Tente de novo.',
  'settings.mcp_section': 'Servidor MCP local',
  'settings.mcp_hint':
      'Cole este comando nas configurações de MCP do seu agente (Claude, Codex, Antigravity). Ele só lê o seu progresso neste computador.',
  'settings.mcp_copy': 'Copiar comando',
  'settings.mcp_copied': 'Comando copiado',
  'settings.playlist_section': 'Sua playlist do YouTube',
  'settings.playlist_hint': 'Cole o link da playlist',
  'settings.playlist_save': 'Salvar',
  'settings.playlist_remove': 'Remover',
  'settings.playlist_saved': 'Playlist salva. Ela aparece na tela inicial.',
  'home.reading_subtitle':
      'Você terminou uma etapa: leia um texto curto com o que aprendeu.',
  'home.lesson_subtitle': 'Aula curta antes de seguir: uns 3 minutos.',
  'home.listen_title': 'Ouvir japonês',
  'home.listen_subtitle': 'Abrir sua playlist no YouTube',
  'error.PLAYLIST_INVALID_URL':
      'Esse link não é do YouTube. Na playlist, toque em Compartilhar e copie o link.',
  'error.PLAYLIST_MISSING_LIST':
      'Esse link é de um vídeo, não de uma playlist. Abra a playlist e copie o link dela.',
  'error.LINK_OPEN_FAILED': 'Não foi possível abrir o link neste aparelho.',
  'path.title': 'Sua trilha',
  'path.stage_label': 'Etapa {index} de {count}: {name}',
  'path.progress': '{done} de {total}',
  'path.hiragana': 'Hiragana',
  'path.katakana': 'Katakana',
  'path.words': 'Primeiras palavras',
  'path.grammar': 'Gramática básica',
  'path.kanji': 'Kanji',
  'path.coming_soon': 'Em breve',
  'path.done': 'Concluída',
  'path.kanji_locked': 'Abre quando hiragana e katakana estiverem concluídos.',
  'path.words_hint':
      'Em Palavras, toque em Já sei ler nas palavras que você consegue ler.',
  'path.grammar_hint': 'Em Gramática, acerte o exercício de cada lição.',
  'path.kana_hint': 'Conclua os lotes na tela inicial.',
  'path.next_lesson_missing': 'Próxima lição: falta aprender {kana}',
  'goal.met': 'Meta de hoje cumprida',
  'goal.reviews': 'Meta de hoje: zerar {count} revisões',
  'goal.new': 'Meta de hoje: {done} de {target} kanas novos',
  'settings.goal_section': 'Meta diária',
  'settings.writing_only': 'Revisar só escrevendo',
  'settings.writing_only_caption':
      'A revisão deixa de lado palavras e exercícios das aulas.',
  'settings.goal_caption': 'Lotes novos por dia (5 kanas cada)',
  'grammar.locked_missing': 'Falta aprender: {kana}',
  'lessons.writing_title': 'Como a escrita funciona',
  'lessons.grammar_title': 'Gramática',
  'lessons.reading_title': 'Leituras',
  'lessons.reading_locked': 'Abre quando você terminar a etapa {stage}.',
  'lessons.writing_locked': 'Abre quando você chegar a esta parte da trilha.',
  'lesson.start': 'Começar aula',
  'lesson.again': 'Rever aula',
  'lesson.next': 'Continuar',
  'lesson.check': 'Conferir',
  'lesson.right': 'Certo!',
  'lesson.wrong': 'Resposta certa: {answer}',
  'lesson.retry': 'De novo, com calma',
  'lesson.listen': 'Ouvir',
  'lesson.reading_hint': 'Leia o texto com calma.',
  'lesson.show_translation': 'Mostrar tradução',
  'lesson.hide_translation': 'Esconder tradução',
  'lesson.tap_word': 'Toque numa palavra para ver a leitura e o significado.',
  'lesson.word_reading': '{surface} ({reading}): {meaning}',
  'lesson.word_meaning': '{surface}: {meaning}',
  'lesson.clear': 'Limpar',
  'lesson.finished': 'Aula concluída',
  'lesson.finished_score': '{right} de {total} certas de primeira.',
  'lesson.finish': 'Voltar às aulas',
  'lesson.exit': 'Sair da aula',
  'lesson.progress': 'Tela {n} de {total}',
  'grammar.completed': 'Concluída',
  'words.practice': 'Praticar',
  'words.draw': 'Escrever à mão',
  'words.drill_listen': 'Ouça e escolha o que a palavra quer dizer.',
  'words.drill_read': 'O que esta palavra quer dizer?',
  'words.drill_build': 'Monte a palavra: {meaning}',
  'words.read_done': 'Você já lê esta palavra',
  'common.cancel': 'Cancelar',
  'lesson.back': 'Voltar',
  'lesson.review_notes': 'Rever explicação',
  'lesson.leave_title': 'Sair da aula?',
  'lesson.leave_body':
      'O progresso desta aula será reiniciado se você sair agora.',
  'lesson.stay': 'Continuar estudando',
  'study.prev_step': 'Passo anterior',
  'study.undo_stroke': 'Desfazer traço',
  'study.leave_batch_title': 'Sair deste lote?',
  'study.leave_batch_body':
      'Os itens que você já avaliou estão salvos. Você pode voltar a este lote quando quiser.',
  'words.search_hint': 'Buscar palavras…',
  'words.filter_all': 'Todas',
  'words.filter_todo': 'A praticar',
  'words.filter_done': 'Feitas',
  'words.no_matches': 'Nenhuma palavra encontrada para esse filtro.',
  'words.filter_all_count': 'Todas ({count})',
  'words.filter_todo_count': 'A praticar ({count})',
  'words.filter_done_count': 'Feitas ({count})',
  'words.quick_session': 'Sessão rápida ({count})',
  'words.quick_session_subtitle': 'Ouça, monte e complete frases sem cola.',
  'words.tap_kana_hint': 'Toque em cada kana para ouvir o som.',
  'words.hide_study_hints': 'Ocultar tradução',
  'words.show_study_hints': 'Mostrar tradução',
  'words.tap_to_reveal': 'Toque para ver a leitura e o significado',
  'words.drill_context': 'Complete a frase com a palavra certa.',
  'words.explore_title': 'Ouça e explore cada kana',
  'words.start_drills': 'Começar exercícios',
  'words.practice_title': 'Prática de palavras',
  'words.practice_finished': 'Prática concluída!',
  'words.practice_finished_body':
      '{count} palavra(s) marcada(s) como feita(s) e agendada(s) no FSRS.',
  'words.back_to_words': 'Voltar para Palavras',
  'words.leave_title': 'Sair da prática?',
  'words.leave_body':
      'As palavras que você ainda não terminou continuam em A praticar.',
  'words.write_title': 'Escrever {word}',
  'words.write_kana_progress': 'Kana {current} de {total}: {kana}',
  'words.write_done': 'Palavra escrita!',
  'words.write_again': 'Escrever de novo',
  'study.printed_form': 'Impresso',
  'study.printed_differs_hint':
      'Na fonte impressa muda um pouco, mas é o mesmo kana.',
  'study.replay_strokes': 'Repetir traços',
  'update.dismiss': 'Fechar aviso',
};
