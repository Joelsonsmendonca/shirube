const Map<String, String> esBundle = <String, String>{
  'app.title': 'Shirube',
  'app.subtitle': 'Escritura y memoria tranquila de japonés cada día',
  'nav.home': 'Estudiar',
  'nav.words': 'Palabras',
  'nav.grammar': 'Gramática',
  'nav.settings': 'Ajustes',
  'home.streak_days': 'Racha de {days} días',
  'home.batches_title': 'Grupos de Kana',
  'home.hiragana': 'Hiragana',
  'home.katakana': 'Katakana',
  'home.kanji': 'Kanji',
  'home.confusables': 'Pares confusos',
  'home.batch_items_count': '{count} caracteres',
  'study.start_session': 'Empezar práctica',
  'study.continue_batch': 'Continuar grupo',
  'study.due_summary': '{count} repasos pendientes hoy',
  'study.batch_progress': '{done}/{total} completados',
  'study.step_mnemonic': 'Mnemotecnia visual y sonido',
  'study.step_guided': 'Trazo guiado (KanjiVG)',
  'study.step_freehand': 'Escritura libre de memoria',
  'study.ghost_hint': 'Pista fantasma',
  'study.replay_audio': 'Escuchar de nuevo',
  'study.stylus_only': 'Solo lápiz',
  'study.finger_mode': 'Modo dedo',
  'study.clear_canvas': 'Limpiar',
  'study.next_step': 'Siguiente',
  'study.check_drawing': 'Comparar trazo',
  'study.stroke_progress': 'Trazo {current} de {total}',
  'study.mini_words_title': 'Palabras reales desbloqueadas',
  'study.mini_words_empty':
      'Completa el primer grupo de vocales para desbloquear palabras reales.',
  'study.grammar_title': 'Gramática desde cero',
  'study.grammar_examples': 'Ejemplos',
  'study.grammar_drill': 'Práctica rápida',
  'study.grammar_correct': '¡Correcto! Programado en FSRS.',
  'study.grammar_retry': 'Casi — prueba otra partícula.',
  'rating.again': 'Otra vez',
  'rating.hard': 'Difícil',
  'rating.good': 'Bien',
  'rating.easy': 'Fácil',
  'stroke.accepted': 'Trazo limpio',
  'stroke.wrong_start': 'Empieza más cerca del punto rojo',
  'stroke.wrong_direction': 'Intenta empezar desde el punto marcado',
  'stroke.off_path': 'Mantente más cerca de la línea guía',
  'stroke.similarity': 'Similitud visual {percent}%',
  'reminder.title': 'Hora de tu práctica diaria de escritura',
  'reminder.body': '{count} elementos listos para repasar.',
  'reminder.permission_denied':
      'Las notificaciones están desactivadas en el sistema.',
  'settings.language': 'Idioma de la interfaz',
  'settings.theme': 'Apariencia',
  'settings.follow_system': 'Seguir tema del sistema',
  'settings.theme_sumi_oled': 'Sumi OLED',
  'settings.theme_washi': 'Papel Washi',
  'settings.theme_dark': 'Oscuro estándar',
  'settings.theme_light': 'Claro estándar',
  'settings.reminder_section': 'Recordatorio diario local',
  'settings.reminder_enable': 'Activar recordatorio diario',
  'settings.reminder_time': 'Hora del recordatorio ({time})',
  'settings.backup_section': 'Copia de seguridad offline',
  'settings.backup_export': 'Exportar copia JSON',
  'settings.backup_import': 'Importar copia JSON',
  'settings.update_section': 'Actualizaciones de la app',
  'settings.installed_version': 'v{version}',
  'settings.update_check': 'Comprobar GitHub Releases',
  'settings.update_up_to_date': 'Ya tienes la última versión ({version}).',
  'settings.ai_section': 'Tutor IA opcional (BYOK)',
  'settings.ai_provider': 'Proveedor',
  'settings.ai_provider_none': 'Desactivado',
  'settings.ai_endpoint': 'URL del endpoint API',
  'settings.ai_model': 'Nombre del modelo',
  'settings.ai_api_key':
      'Clave API (guardada en el almacén seguro del SO)', // pragma: allowlist secret -- UI translation label
  'settings.ai_save': 'Guardar ajustes de IA',
  'settings.ai_saved': 'Configuración del Tutor IA guardada con seguridad.',
  'backup.export_success': 'Copia de seguridad exportada con éxito.',
  'backup.import_success': 'Copia de seguridad restaurada correctamente.',
  'update.available': 'La versión {version} está disponible para instalar.',
  'ai.ask_tutor': 'Preguntar al Tutor IA',
  'ai.question_hint': 'Pregunta sobre esta lección o partícula',
  'ai.send': 'Preguntar',
  'mnemonic.edit_title': 'Mnemotecnia personal',
  'mnemonic.edit_hint':
      'Escribe tu propia pista visual para recordar este carácter',
  'mnemonic.save': 'Guardar pista',
  'mnemonic.visual_cue': 'Asociación visual',
  'sync.section': 'Sincronización local (Wi-Fi, USB y Bluetooth)',
  'sync.host_start': 'Abrir recepción (Host)',
  'sync.host_stop': 'Detener recepción',
  'sync.host_ready': 'Escuchando en {address} — PIN: {pin}',
  'sync.bt_host_ready': 'Bluetooth RFCOMM activo — PIN: {pin}',
  'sync.client_address': 'IP:puerto del Host (Wi-Fi o 127.0.0.1 por USB)',
  'sync.client_pin': 'PIN de 6 dígitos',
  'sync.usb_preset': 'Cable USB (127.0.0.1)',
  'sync.bt_tab': 'Bluetooth directo',
  'sync.bt_paired_device': 'Dispositivo Bluetooth emparejado',
  'sync.bt_refresh': 'Listar emparejados',
  'sync.now': 'Sincronizar ahora',
  'sync.success': 'Sincronizado correctamente ({reviews} repasos en total).',
  'home.review_due_today': 'Para repasar hoy: {count}',
  'home.review_next_tomorrow': 'Todo al día. Próximo repaso mañana: {count}',
  'home.review_next_in_days':
      'Todo al día. Próximo repaso en {days} días: {count}',
  'home.review_not_started': 'Aprende tu primer lote para empezar los repasos.',
  'home.review_now': 'Repasar ahora',
  'review.title': 'Repaso FSRS',
  'review.start_now': 'Repasar pendientes ({count})',
  'review.all_caught_up': 'Todo al día hoy',
  'review.all_caught_up_hint':
      'Sin repasos vencidos ahora. Practica pares confusos o avanza al siguiente lote.',
  'review.prompt_draw': 'Escribe de memoria: {reading}',
  'review.prompt_draw_kanji': 'Escribe de memoria: {meaning} ({reading})',
  'kanji.on_readings': 'on: {readings}',
  'kanji.kun_readings': 'kun: {readings}',
  'kanji.example': '{written} ({kana}): {meaning}',
  'review.progress': '{done}/{total} pendientes',
  'review.completed': '¡Repaso FSRS de hoy completado!',
  'confusable.title': 'Práctica de pares confusos',
  'confusable.subtitle': 'Entrenamiento rápido de 2 min para kanas parecidos',
  'confusable.prompt': 'Escucha y toca el carácter de "{reading}"',
  'confusable.correct': '¡Exacto!',
  'confusable.wrong':
      'Ese es {chosen} ({chosenReading}). El objetivo era {target}',
  'confusable.score': 'Ronda terminada: {correct}/{total} aciertos',
  'confusable.play_again': 'Nueva ronda',
  'anki.section': 'Exportación a Anki',
  'anki.ready_summary': '{count} elementos aprendidos listos para Anki',
  'anki.send_android': 'Enviar a AnkiDroid',
  'anki.send_desktop': 'Enviar vía AnkiConnect',
  'anki.export_tsv': 'Exportar archivo .tsv',
  'anki.sent_success':
      'Enviadas {added} notas nuevas a Anki ({skipped} ya existían).',
  'anki.tsv_saved': 'Archivo .tsv de Anki exportado correctamente.',
  'anki.nothing_new':
      'Todos los elementos aprendidos ya fueron enviados a Anki.',
  'update.downloading': 'Descargando y verificando SHA-256…',
  'update.download_progress': 'Descargando: {percent}%',
  'update.view': 'Ver',
  'update.whats_new': 'Novedades de la versión {version}',
  'update.install_confirm': '¿Instalar la versión {version}?',
  'update.install': 'Instalar',
  'update.not_now': 'Ahora no',
  'update.folder_opened':
      'Actualización descargada y verificada. Abrí la carpeta: instala el archivo desde ahí, porque Shirube se instaló desde el .deb.',
  'update.install_now': 'Instalar {version}',
  'update.verified_ready': 'SHA-256 verificado. Abriendo instalador…',
  'error.generic': 'Ocurrió un error ({code}).',
  'error.SYNC_PIN_INVALID':
      'PIN incorrecto. Revisa el PIN de 6 dígitos que muestra el otro dispositivo.',
  'error.SYNC_PIN_LOCKED':
      'Demasiados intentos con un PIN incorrecto. Cierra y vuelve a abrir la recepción en el otro dispositivo para obtener un PIN nuevo.',
  'error.SYNC_PIN_EXPIRED':
      'El PIN caducó. Vuelve a abrir la recepción en el otro dispositivo y usa el PIN nuevo.',
  'error.SYNC_TIMEOUT':
      'El otro dispositivo tardó demasiado en responder. Comprueba que la recepción siga abierta e inténtalo de nuevo.',
  'error.SYNC_UNREACHABLE':
      'No se pudo conectar a esa dirección. Comprueba que ambos dispositivos estén en la misma red Wi-Fi y que la recepción esté abierta en el otro.',
  'error.SYNC_INVALID_ADDRESS':
      'Escribe la dirección que muestra el otro dispositivo, con el formato IP:puerto.',
  'error.SYNC_HTTP_ERROR':
      'El otro dispositivo respondió con un error. Actualiza Shirube en ambos dispositivos e inténtalo de nuevo.',
  'error.SYNC_UNSUPPORTED_VERSION':
      'El otro dispositivo usa otra versión de la sincronización. Actualiza Shirube en ambos dispositivos.',
  'error.SYNC_CORRUPT_JSON':
      'Los datos recibidos llegaron dañados y no se cambió nada. Inténtalo de nuevo.',
  'error.SYNC_INVALID_FIELD':
      'Los datos recibidos tienen un formato no válido y no se cambió nada. Actualiza Shirube en ambos dispositivos.',
  'error.SYNC_UNKNOWN_FIELD':
      'Los datos recibidos vienen de otra versión de Shirube y no se cambió nada. Actualiza Shirube en ambos dispositivos.',
  'error.SYNC_FAILED':
      'La sincronización falló en el otro dispositivo. Inténtalo de nuevo.',
  'error.SYNC_HOST_UNSUPPORTED_WEB':
      'La versión web no puede abrir la recepción. Ábrela en la app del PC o del móvil.',
  'error.SYNC_BT_UNREACHABLE':
      'No se pudo conectar por Bluetooth. Abre la recepción en el otro dispositivo, comprueba que esté emparejado y cerca, e inténtalo de nuevo.',
  'error.SYNC_BT_UNSUPPORTED':
      'La sincronización por Bluetooth no está disponible en este dispositivo. Usa Wi-Fi o cable USB.',
  'error.SYNC_BT_FAILED':
      'La conexión Bluetooth se cortó a mitad de la sincronización. Acerca los dispositivos e inténtalo de nuevo.',
  'error.SYNC_BT_PERMISSION_DENIED':
      'Shirube necesita el permiso de dispositivos cercanos para usar Bluetooth. Actívalo en los ajustes del sistema.',
  'error.SYNC_BT_DISABLED':
      'El Bluetooth está apagado. Actívalo e inténtalo de nuevo.',
  'error.BACKUP_CORRUPT_JSON':
      'El archivo de copia está dañado o no es una copia de Shirube. Tu progreso no cambió.',
  'error.BACKUP_INVALID_FIELD':
      'La copia tiene un campo inválido. Tu progreso no cambió.',
  'error.BACKUP_UNKNOWN_FIELD':
      'La copia tiene un campo desconocido. Tu progreso no cambió.',
  'error.BACKUP_UNSUPPORTED_VERSION':
      'Esta copia viene de una versión más nueva de Shirube. Actualiza la app e inténtalo de nuevo.',
  'error.UPDATE_CHECK_FAILED':
      'No se pudo buscar actualizaciones ahora. Inténtalo de nuevo más tarde.',
  'error.UPDATE_OFFLINE':
      'Sin internet para buscar actualizaciones. Inténtalo de nuevo cuando estés conectado.',
  'error.UPDATE_DOWNLOAD_TIMEOUT':
      'La descarga dejó de responder. Revisa tu internet e inténtalo de nuevo.',
  'error.UPDATE_DOWNLOAD_FAILED':
      'No se pudo descargar la actualización. Inténtalo de nuevo más tarde.',
  'error.UPDATE_HASH_MISMATCH':
      'El archivo descargado no coincide con el publicado (SHA-256) y se descartó. No se instaló nada.',
  'error.UPDATE_MANIFEST_INVALID_JSON':
      'La información de la nueva versión llegó ilegible. Inténtalo de nuevo más tarde.',
  'error.UPDATE_MANIFEST_INVALID_FIELD':
      'La información de la nueva versión tiene un campo inválido. Inténtalo de nuevo más tarde.',
  'error.UPDATE_MANIFEST_UNKNOWN_FIELD':
      'La información de la nueva versión tiene un campo desconocido. Descarga la nueva versión desde la página de GitHub.',
  'error.UPDATE_INVALID_VERSION':
      'El número de la nueva versión no es válido. Inténtalo de nuevo más tarde.',
  'error.UPDATE_PLATFORM_ASSET_MISSING':
      'La nueva versión todavía no tiene instalador para este sistema.',
  'error.UPDATE_OS_UNSUPPORTED':
      'La nueva versión necesita un sistema operativo más nuevo que el de este dispositivo.',
  'error.UPDATE_FILE_MISSING':
      'El instalador descargado desapareció antes de abrirse. Intenta actualizar de nuevo.',
  'error.UPDATE_INSTALL_FAILED':
      'No se pudo abrir el instalador. Permite que Shirube instale apps en los ajustes del dispositivo e inténtalo de nuevo.',
  'error.UPDATE_WEB_UNSUPPORTED':
      'En la web, Shirube se actualiza solo al recargar la página.',
  'error.ANKI_CONNECT_UNREACHABLE':
      'Anki no respondió. Abre Anki en tu computadora con el complemento AnkiConnect e inténtalo de nuevo.',
  'error.ANKI_CONNECT_INVALID_RESPONSE':
      'AnkiConnect respondió algo inesperado. Actualiza el complemento e inténtalo de nuevo.',
  'error.ANKI_CONNECT_ERROR':
      'Anki rechazó el envío. Revisa que Anki esté abierto y sin ventanas de diálogo.',
  'error.ANKI_PLATFORM_UNSUPPORTED':
      'El envío directo a Anki no funciona en este sistema. Exporta el archivo .tsv.',
  'error.ANKI_DROID_NOT_INSTALLED':
      'AnkiDroid no está instalado. Instálalo desde la tienda o exporta el archivo .tsv.',
  'error.ANKI_DROID_PERMISSION_DENIED':
      'Shirube no tiene permiso para usar AnkiDroid. Toca enviar de nuevo y acepta la solicitud.',
  'error.ANKI_DROID_UNAVAILABLE':
      'AnkiDroid no respondió. Abre AnkiDroid una vez e inténtalo de nuevo.',
  'error.ANKI_DROID_FAILED':
      'AnkiDroid no aceptó las tarjetas. Inténtalo de nuevo.',
  'error.ANKI_DROID_EXPORT_FAILED':
      'AnkiDroid no aceptó las tarjetas. Inténtalo de nuevo.',
  'error.ANKI_DROID_DECK_ERROR':
      'No se pudo crear el mazo Shirube en AnkiDroid. Abre AnkiDroid e inténtalo de nuevo.',
  'error.ANKI_DROID_MODEL_ERROR':
      'No se pudo crear el tipo de nota Shirube en AnkiDroid. Abre AnkiDroid e inténtalo de nuevo.',
  'error.AI_TIMEOUT':
      'El tutor IA tardó demasiado en responder. Inténtalo de nuevo.',
  'error.AI_OFFLINE':
      'Sin internet para hablar con el tutor IA. Inténtalo de nuevo cuando estés conectado.',
  'error.AI_API_KEY_MISSING':
      'Falta la clave de API del tutor IA. Agrégala en Ajustes.',
  'error.AI_EMPTY_QUESTION': 'Escribe una pregunta antes de enviar.',
  'error.AI_TUTOR_DISABLED': 'El tutor IA está apagado. Actívalo en Ajustes.',
  'error.AI_HTTP_ERROR':
      'El servicio de IA rechazó la solicitud. Revisa la clave y el modelo en Ajustes.',
  'error.AI_RESPONSE_INVALID_JSON':
      'El tutor IA respondió en un formato ilegible. Inténtalo de nuevo.',
  'error.AI_RESPONSE_INVALID_FIELD':
      'El tutor IA respondió con un campo inválido. Inténtalo de nuevo.',
  'error.AI_RESPONSE_UNKNOWN_FIELD':
      'El tutor IA respondió con un campo desconocido. Inténtalo de nuevo.',
  'settings.mcp_section': 'Servidor MCP local',
  'settings.mcp_hint':
      'Pega este comando en la configuración de MCP de tu agente (Claude, Codex, Antigravity). Solo lee tu progreso en este ordenador.',
  'settings.mcp_copy': 'Copiar comando',
  'settings.mcp_copied': 'Comando copiado',
  'settings.playlist_section': 'Tu lista de YouTube',
  'settings.playlist_hint': 'Pega el enlace de la lista',
  'settings.playlist_save': 'Guardar',
  'settings.playlist_remove': 'Quitar',
  'settings.playlist_saved':
      'Lista guardada. Aparece en la pantalla de inicio.',
  'home.reading_subtitle':
      'Terminaste una etapa: lee un texto corto con lo que aprendiste.',
  'home.lesson_subtitle': 'Una clase corta antes de seguir: unos 3 minutos.',
  'home.listen_title': 'Escuchar japonés',
  'home.listen_subtitle': 'Abrir tu lista en YouTube',
  'error.PLAYLIST_INVALID_URL':
      'Este enlace no es de YouTube. En la lista, toca Compartir y copia el enlace.',
  'error.PLAYLIST_MISSING_LIST':
      'Este enlace es de un video, no de una lista. Abre la lista y copia su enlace.',
  'error.LINK_OPEN_FAILED': 'No se pudo abrir el enlace en este dispositivo.',
  'path.title': 'Tu ruta',
  'path.stage_label': 'Etapa {index} de {count}: {name}',
  'path.progress': '{done} de {total}',
  'path.hiragana': 'Hiragana',
  'path.katakana': 'Katakana',
  'path.words': 'Primeras palabras',
  'path.grammar': 'Gramática básica',
  'path.kanji': 'Kanji',
  'path.coming_soon': 'Próximamente',
  'path.done': 'Completada',
  'path.kanji_locked': 'Se abre cuando completes hiragana y katakana.',
  'path.words_hint':
      'En Palabras, toca Ya sé leerla en las palabras que puedes leer.',
  'path.grammar_hint': 'En Gramática, acierta el ejercicio de cada lección.',
  'path.kana_hint': 'Completa los lotes en la pantalla de inicio.',
  'path.next_lesson_missing': 'Próxima lección: falta aprender {kana}',
  'goal.met': 'Meta de hoy cumplida',
  'goal.reviews': 'Meta de hoy: vaciar {count} repasos',
  'goal.new': 'Meta de hoy: {done} de {target} kanas nuevos',
  'settings.goal_section': 'Meta diaria',
  'settings.writing_only': 'Repasar solo escribiendo',
  'settings.writing_only_caption':
      'El repaso deja fuera las palabras y los ejercicios de las clases.',
  'settings.goal_caption': 'Lotes nuevos por día (5 kanas cada uno)',
  'grammar.locked_missing': 'Falta aprender: {kana}',
  'lessons.writing_title': 'Cómo funciona la escritura',
  'lessons.grammar_title': 'Gramática',
  'lessons.reading_title': 'Lecturas',
  'lessons.reading_locked': 'Se abre cuando termines la etapa {stage}.',
  'lessons.writing_locked': 'Se abre cuando llegues a esta parte de la ruta.',
  'lesson.start': 'Empezar clase',
  'lesson.again': 'Repasar clase',
  'lesson.next': 'Continuar',
  'lesson.check': 'Comprobar',
  'lesson.right': '¡Correcto!',
  'lesson.wrong': 'Respuesta correcta: {answer}',
  'lesson.retry': 'Otra vez, con calma',
  'lesson.listen': 'Escuchar',
  'lesson.reading_hint': 'Lee el texto con calma.',
  'lesson.show_translation': 'Mostrar traducción',
  'lesson.hide_translation': 'Ocultar traducción',
  'lesson.tap_word': 'Toca una palabra para ver cómo se lee y qué significa.',
  'lesson.word_reading': '{surface} ({reading}): {meaning}',
  'lesson.word_meaning': '{surface}: {meaning}',
  'lesson.clear': 'Borrar',
  'lesson.finished': 'Clase terminada',
  'lesson.finished_score': '{right} de {total} correctas a la primera.',
  'lesson.finish': 'Volver a las clases',
  'lesson.exit': 'Salir de la clase',
  'lesson.progress': 'Pantalla {n} de {total}',
  'grammar.completed': 'Completada',
  'words.practice': 'Practicar',
  'words.draw': 'Escribir a mano',
  'words.drill_listen': 'Escucha y elige lo que significa la palabra.',
  'words.drill_read': '¿Qué significa esta palabra?',
  'words.drill_build': 'Arma la palabra: {meaning}',
  'words.read_done': 'Ya sabes leer esta palabra',
  'common.cancel': 'Cancelar',
  'lesson.back': 'Atrás',
  'lesson.review_notes': 'Repasar explicación',
  'lesson.leave_title': '¿Salir de la lección?',
  'lesson.leave_body':
      'El progreso de esta lección se reiniciará si sales ahora.',
  'lesson.stay': 'Seguir estudiando',
  'study.prev_step': 'Paso anterior',
  'study.undo_stroke': 'Deshacer trazo',
  'study.leave_batch_title': '¿Salir de este lote?',
  'study.leave_batch_body':
      'Los elementos que ya calificaste están guardados. Puedes volver a este lote cuando quieras.',
  'words.search_hint': 'Buscar palabras…',
  'words.filter_all': 'Todas',
  'words.filter_todo': 'Por practicar',
  'words.filter_done': 'Hechas',
  'words.no_matches': 'Ninguna palabra coincide con ese filtro.',
  'words.filter_all_count': 'Todas ({count})',
  'words.filter_todo_count': 'Por practicar ({count})',
  'words.filter_done_count': 'Hechas ({count})',
  'words.quick_session': 'Sesión rápida ({count})',
  'words.quick_session_subtitle': 'Escucha, arma y completa frases sin pistas.',
  'words.tap_kana_hint': 'Toca cada kana para escuchar su sonido.',
  'words.hide_study_hints': 'Ocultar significados',
  'words.show_study_hints': 'Mostrar significados',
  'words.tap_to_reveal': 'Toca para ver la lectura y el significado',
  'words.drill_context': 'Completa la frase con la palabra correcta.',
  'words.explore_title': 'Escucha y explora cada kana',
  'words.start_drills': 'Empezar ejercicios',
  'words.practice_title': 'Práctica de palabras',
  'words.practice_finished': '¡Práctica terminada!',
  'words.practice_finished_body':
      '{count} palabra(s) marcada(s) como hecha(s) y programada(s) en FSRS.',
  'words.back_to_words': 'Volver a Palabras',
  'words.leave_title': '¿Salir de la práctica?',
  'words.leave_body':
      'Las palabras que aún no terminaste seguirán en Por practicar.',
  'words.write_title': 'Escribir {word}',
  'words.write_kana_progress': 'Kana {current} de {total}: {kana}',
  'words.write_done': '¡Palabra escrita!',
  'words.write_again': 'Escribir de nuevo',
  'study.printed_form': 'Impreso',
  'study.printed_differs_hint':
      'En fuente impresa cambia un poco, pero es el mismo kana.',
  'study.replay_strokes': 'Repetir trazos',
  'update.dismiss': 'Cerrar aviso',
};
