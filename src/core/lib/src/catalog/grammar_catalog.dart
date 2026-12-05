import 'models.dart';

/// Curated 100% offline Zero-Beginner (Pre-N5 / Early N5) Japanese grammar track.
class JapaneseBeginnerGrammar {
  static const List<GrammarLesson> lessons = <GrammarLesson>[
    GrammarLesson(
      id: 'ja:grammar:wa_desu',
      language: 'ja',
      level: 'pre-N5',
      order: 1,
      titles: <String, String>{
        'en': 'A は B です — Basic Identity',
        'pt-BR': 'A は B です — Frase básica',
        'es': 'A は B です — Identidad básica',
      },
      explanations: <String, String>{
        'en':
            'Use は (pronounced "wa") to set the topic and です to state politely what it is.',
        'pt-BR':
            'Use は (lido "wa") para marcar o tema e です para afirmar educadamente o que ele é.',
        'es':
            'Usa は (se lee "wa") para marcar el tema y です para afirmar con cortesía qué es.',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'わたし は がくせい です。',
          tokens: <GrammarToken>[
            GrammarToken(
                surface: 'わたし',
                gloss: <String, String>{'en': 'I', 'pt-BR': 'eu', 'es': 'yo'}),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'がくせい', gloss: <String, String>{
              'en': 'student',
              'pt-BR': 'estudante',
              'es': 'estudiante'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'am/is',
              'pt-BR': 'sou/é',
              'es': 'soy/es'
            }),
          ],
          translations: <String, String>{
            'en': 'I am a student.',
            'pt-BR': 'Eu sou estudante.',
            'es': 'Soy estudiante.',
          },
        ),
        GrammarExample(
          sentence: 'これ は ねこ です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'これ', gloss: <String, String>{
              'en': 'this',
              'pt-BR': 'isto',
              'es': 'esto'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'ねこ', gloss: <String, String>{
              'en': 'cat',
              'pt-BR': 'gato',
              'es': 'gato'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'This is a cat.',
            'pt-BR': 'Isto é um gato.',
            'es': 'Esto es un gato.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:wa_desu:drill_1',
          prompt: <String, String>{
            'en': 'わたし ___ がくせい です。',
            'pt-BR': 'わたし ___ がくせい です。',
            'es': 'わたし ___ がくせい です。',
          },
          options: <String>['は', 'を', 'に'],
          correctOption: 'は',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:negation_ka',
      language: 'ja',
      level: 'pre-N5',
      order: 2,
      titles: <String, String>{
        'en': 'Negation & Questions (じゃありません / か)',
        'pt-BR': 'Negativa e Perguntas (じゃありません / か)',
        'es': 'Negación y Preguntas (じゃありません / か)',
      },
      explanations: <String, String>{
        'en':
            'Replace です with じゃありません for polite negation, and add か at the end to ask a yes/no question.',
        'pt-BR':
            'Troque です por じゃありません para negar educadamente, e coloque か no fim para transformar em pergunta.',
        'es':
            'Cambia です por じゃありません para negar con cortesía y añade か al final para preguntar.',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'ねこ です か。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'ねこ', gloss: <String, String>{
              'en': 'cat',
              'pt-BR': 'gato',
              'es': 'gato'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
            GrammarToken(
                surface: 'か',
                gloss: <String, String>{'en': '?', 'pt-BR': '?', 'es': '?'}),
          ],
          translations: <String, String>{
            'en': 'Is it a cat?',
            'pt-BR': 'É um gato?',
            'es': '¿Es un gato?',
          },
        ),
        GrammarExample(
          sentence: 'いぬ じゃありません。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'いぬ', gloss: <String, String>{
              'en': 'dog',
              'pt-BR': 'cachorro',
              'es': 'perro'
            }),
            GrammarToken(surface: 'じゃありません', gloss: <String, String>{
              'en': 'is not',
              'pt-BR': 'não é',
              'es': 'no es'
            }),
          ],
          translations: <String, String>{
            'en': 'It is not a dog.',
            'pt-BR': 'Não é um cachorro.',
            'es': 'No es un perro.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:negation_ka:drill_1',
          prompt: <String, String>{
            'en': 'がくせい です ___。 (Are you a student?)',
            'pt-BR': 'がくせい です ___。 (Você é estudante?)',
            'es': 'がくせい です ___。 (¿Eres estudiante?)',
          },
          options: <String>['か', 'の', 'も'],
          correctOption: 'か',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:demonstratives',
      language: 'ja',
      level: 'pre-N5',
      order: 3,
      titles: <String, String>{
        'en': 'これ / それ / あれ (This, That, That over there)',
        'pt-BR': 'これ / それ / あれ (Isto, Isso, Aquilo)',
        'es': 'これ / それ / あれ (Esto, Eso, Aquello)',
      },
      explanations: <String, String>{
        'en':
            'これ is near the speaker, それ is near the listener, and あれ is far from both.',
        'pt-BR':
            'これ fica perto de quem fala, それ perto de quem ouve, e あれ longe dos dois.',
        'es':
            'これ está cerca de quien habla, それ cerca de quien escucha y あれ lejos de ambos.',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'それ は かさ です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'それ', gloss: <String, String>{
              'en': 'that',
              'pt-BR': 'isso',
              'es': 'eso'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'かさ', gloss: <String, String>{
              'en': 'umbrella',
              'pt-BR': 'guarda-chuva',
              'es': 'paraguas'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'That is an umbrella.',
            'pt-BR': 'Isso é um guarda-chuva.',
            'es': 'Eso es un paraguas.',
          },
        ),
        GrammarExample(
          sentence: 'あれ は やま です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'あれ', gloss: <String, String>{
              'en': 'that over there',
              'pt-BR': 'aquilo',
              'es': 'aquello'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'やま', gloss: <String, String>{
              'en': 'mountain',
              'pt-BR': 'montanha',
              'es': 'montaña'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'That over there is a mountain.',
            'pt-BR': 'Aquilo lá é uma montanha.',
            'es': 'Aquello de allá es una montaña.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:demonstratives:drill_1',
          prompt: <String, String>{
            'en': '___ は やま です。 (far from both)',
            'pt-BR': '___ は やま です。 (longe dos dois)',
            'es': '___ は やま です。 (lejos de ambos)',
          },
          options: <String>['これ', 'それ', 'あれ'],
          correctOption: 'あれ',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:no_possession',
      language: 'ja',
      level: 'pre-N5',
      order: 4,
      titles: <String, String>{
        'en': 'Particle の — Possession & Connection',
        'pt-BR': 'Partícula の — Posse e Conexão',
        'es': 'Partícula の — Posesión y Conexión',
      },
      explanations: <String, String>{
        'en': 'A の B links two nouns so A modifies or owns B (like "A\'s B").',
        'pt-BR':
            'A の B conecta dois substantivos: A possui ou qualifica B (como "B de A").',
        'es': 'A の B une dos sustantivos: A posee o modifica a B ("B de A").',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'わたし の ほん です。',
          tokens: <GrammarToken>[
            GrammarToken(
                surface: 'わたし',
                gloss: <String, String>{'en': 'I', 'pt-BR': 'eu', 'es': 'yo'}),
            GrammarToken(surface: 'の', gloss: <String, String>{
              'en': '\'s / of',
              'pt-BR': 'de',
              'es': 'de'
            }),
            GrammarToken(surface: 'ほん', gloss: <String, String>{
              'en': 'book',
              'pt-BR': 'livro',
              'es': 'libro'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'It is my book.',
            'pt-BR': 'É o meu livro.',
            'es': 'Es mi libro.',
          },
        ),
        GrammarExample(
          sentence: 'にほん の さくら です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'にほん', gloss: <String, String>{
              'en': 'Japan',
              'pt-BR': 'Japão',
              'es': 'Japón'
            }),
            GrammarToken(
                surface: 'の',
                gloss: <String, String>{'en': 'of', 'pt-BR': 'do', 'es': 'de'}),
            GrammarToken(surface: 'さくら', gloss: <String, String>{
              'en': 'cherry blossom',
              'pt-BR': 'cerejeira',
              'es': 'flor de cerezo'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'It is Japanese cherry blossom.',
            'pt-BR': 'É cerejeira do Japão.',
            'es': 'Es flor de cerezo de Japón.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:no_possession:drill_1',
          prompt: <String, String>{
            'en': 'わたし ___ かさ です。 (my umbrella)',
            'pt-BR': 'わたし ___ かさ です。 (meu guarda-chuva)',
            'es': 'わたし ___ かさ です。 (mi paraguas)',
          },
          options: <String>['の', 'を', 'で'],
          correctOption: 'の',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:mo_to',
      language: 'ja',
      level: 'pre-N5',
      order: 5,
      titles: <String, String>{
        'en': 'Particles も (Also) and と (And)',
        'pt-BR': 'Partículas も (Também) e と (E)',
        'es': 'Partículas も (También) y と (Y)',
      },
      explanations: <String, String>{
        'en':
            'も replaces は to mean "also / too". と connects complete lists of nouns ("A and B").',
        'pt-BR':
            'も substitui は com sentido de "também". と liga substantivos numa lista ("A e B").',
        'es':
            'も reemplaza a は con sentido de "también". と une sustantivos ("A y B").',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'わたし も がくせい です。',
          tokens: <GrammarToken>[
            GrammarToken(
                surface: 'わたし',
                gloss: <String, String>{'en': 'I', 'pt-BR': 'eu', 'es': 'yo'}),
            GrammarToken(surface: 'も', gloss: <String, String>{
              'en': 'also',
              'pt-BR': 'também',
              'es': 'también'
            }),
            GrammarToken(surface: 'がくせい', gloss: <String, String>{
              'en': 'student',
              'pt-BR': 'estudante',
              'es': 'estudiante'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'am',
              'pt-BR': 'sou',
              'es': 'soy'
            }),
          ],
          translations: <String, String>{
            'en': 'I am also a student.',
            'pt-BR': 'Eu também sou estudante.',
            'es': 'Yo también soy estudiante.',
          },
        ),
        GrammarExample(
          sentence: 'いぬ と ねこ です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'いぬ', gloss: <String, String>{
              'en': 'dog',
              'pt-BR': 'cachorro',
              'es': 'perro'
            }),
            GrammarToken(
                surface: 'と',
                gloss: <String, String>{'en': 'and', 'pt-BR': 'e', 'es': 'y'}),
            GrammarToken(surface: 'ねこ', gloss: <String, String>{
              'en': 'cat',
              'pt-BR': 'gato',
              'es': 'gato'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'are',
              'pt-BR': 'são',
              'es': 'son'
            }),
          ],
          translations: <String, String>{
            'en': 'They are a dog and a cat.',
            'pt-BR': 'São um cachorro e um gato.',
            'es': 'Son un perro y un gato.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:mo_to:drill_1',
          prompt: <String, String>{
            'en': 'ねこ ___ いぬ です。 (a cat and a dog)',
            'pt-BR': 'ねこ ___ いぬ です。 (um gato e um cachorro)',
            'es': 'ねこ ___ いぬ です。 (un gato y un perro)',
          },
          options: <String>['と', 'か', 'へ'],
          correctOption: 'と',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:wa_vs_ga',
      language: 'ja',
      level: 'N5',
      order: 6,
      titles: <String, String>{
        'en': 'Topic は vs. Subject が',
        'pt-BR': 'Tópico は vs. Sujeito が',
        'es': 'Tema は vs. Sujeto が',
      },
      explanations: <String, String>{
        'en':
            'は sets the stage ("as for X"); が spotlights the exact subject or new information (and pairs with すき, "like").',
        'pt-BR':
            'は abre o assunto ("quanto a X"); が destaca o sujeito exato ou informação nova (e acompanha すき, "gostar").',
        'es':
            'は introduce el tema ("en cuanto a X"); が enfoca el sujeto exacto o información nueva (y acompaña a すき, "gustar").',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'わたし は すし が すき です。',
          tokens: <GrammarToken>[
            GrammarToken(
                surface: 'わたし',
                gloss: <String, String>{'en': 'I', 'pt-BR': 'eu', 'es': 'yo'}),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'すし', gloss: <String, String>{
              'en': 'sushi',
              'pt-BR': 'sushi',
              'es': 'sushi'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'すき', gloss: <String, String>{
              'en': 'liked',
              'pt-BR': 'querido/gostar',
              'es': 'gustar'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'I like sushi.',
            'pt-BR': 'Eu gosto de sushi.',
            'es': 'Me gusta el sushi.',
          },
        ),
        GrammarExample(
          sentence: 'そら が あおい です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'そら', gloss: <String, String>{
              'en': 'sky',
              'pt-BR': 'céu',
              'es': 'cielo'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'あおい', gloss: <String, String>{
              'en': 'blue',
              'pt-BR': 'azul',
              'es': 'azul'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is',
              'pt-BR': 'está/é',
              'es': 'es'
            }),
          ],
          translations: <String, String>{
            'en': 'The sky is blue.',
            'pt-BR': 'O céu está azul.',
            'es': 'El cielo es azul.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:wa_vs_ga:drill_1',
          prompt: <String, String>{
            'en': 'わたし は ねこ ___ すき です。',
            'pt-BR': 'わたし は ねこ ___ すき です。',
            'es': 'わたし は ねこ ___ すき です。',
          },
          options: <String>['が', 'を', 'へ'],
          correctOption: 'が',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:wo_verbs',
      language: 'ja',
      level: 'N5',
      order: 7,
      titles: <String, String>{
        'en': 'Direct Object を + Essential Verbs',
        'pt-BR': 'Objeto Direto を + Verbos Essenciais',
        'es': 'Objeto Directo を + Verbos Esenciales',
      },
      explanations: <String, String>{
        'en':
            'Japanese places the verb at the end. Mark the object receiving the action with を (pronounced "o").',
        'pt-BR':
            'Em japonês o verbo vai no final. Marque o objeto que recebe a ação com を (lido "o").',
        'es':
            'En japonés el verbo va al final. Marca el objeto de la acción con を (se lee "o").',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'すし を たべます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'すし', gloss: <String, String>{
              'en': 'sushi',
              'pt-BR': 'sushi',
              'es': 'sushi'
            }),
            GrammarToken(surface: 'を', gloss: <String, String>{
              'en': 'object',
              'pt-BR': 'objeto',
              'es': 'objeto'
            }),
            GrammarToken(surface: 'たべます', gloss: <String, String>{
              'en': 'eat',
              'pt-BR': 'como',
              'es': 'como'
            }),
          ],
          translations: <String, String>{
            'en': 'I eat sushi.',
            'pt-BR': 'Eu como sushi.',
            'es': 'Como sushi.',
          },
        ),
        GrammarExample(
          sentence: 'みず を のみます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'みず', gloss: <String, String>{
              'en': 'water',
              'pt-BR': 'água',
              'es': 'agua'
            }),
            GrammarToken(surface: 'を', gloss: <String, String>{
              'en': 'object',
              'pt-BR': 'objeto',
              'es': 'objeto'
            }),
            GrammarToken(surface: 'のみます', gloss: <String, String>{
              'en': 'drink',
              'pt-BR': 'bebo',
              'es': 'bebo'
            }),
          ],
          translations: <String, String>{
            'en': 'I drink water.',
            'pt-BR': 'Eu bebo água.',
            'es': 'Bebo agua.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:wo_verbs:drill_1',
          prompt: <String, String>{
            'en': 'すし ___ たべます。',
            'pt-BR': 'すし ___ たべます。',
            'es': 'すし ___ たべます。',
          },
          options: <String>['を', 'の', 'か'],
          correctOption: 'を',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:ni_de_e',
      language: 'ja',
      level: 'N5',
      order: 8,
      titles: <String, String>{
        'en': 'Place & Movement: に, で, and へ',
        'pt-BR': 'Lugar e Movimento: に, で e へ',
        'es': 'Lugar y Movimiento: に, で y へ',
      },
      explanations: <String, String>{
        'en':
            'Use で where an action happens, に for destination/specific time, and へ (pronounced "e") for direction.',
        'pt-BR':
            'Use で onde uma ação acontece, に para destino/horário exato, e へ (lido "e") para direção.',
        'es':
            'Usa で donde ocurre una acción, に para destino u hora exacta, y へ (se lee "e") para dirección.',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'えき へ いきます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'えき', gloss: <String, String>{
              'en': 'station',
              'pt-BR': 'estação',
              'es': 'estación'
            }),
            GrammarToken(surface: 'へ', gloss: <String, String>{
              'en': 'toward',
              'pt-BR': 'para',
              'es': 'hacia'
            }),
            GrammarToken(surface: 'いきます', gloss: <String, String>{
              'en': 'go',
              'pt-BR': 'vou',
              'es': 'voy'
            }),
          ],
          translations: <String, String>{
            'en': 'I go toward the station.',
            'pt-BR': 'Eu vou para a estação.',
            'es': 'Voy hacia la estación.',
          },
        ),
        GrammarExample(
          sentence: 'いえ で たべます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'いえ', gloss: <String, String>{
              'en': 'house',
              'pt-BR': 'casa',
              'es': 'casa'
            }),
            GrammarToken(surface: 'で', gloss: <String, String>{
              'en': 'at (action)',
              'pt-BR': 'em (ação)',
              'es': 'en (acción)'
            }),
            GrammarToken(surface: 'たべます', gloss: <String, String>{
              'en': 'eat',
              'pt-BR': 'como',
              'es': 'como'
            }),
          ],
          translations: <String, String>{
            'en': 'I eat at home.',
            'pt-BR': 'Eu como em casa.',
            'es': 'Como en casa.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:ni_de_e:drill_1',
          prompt: <String, String>{
            'en': 'いえ ___ すし を たべます。 (at home)',
            'pt-BR': 'いえ ___ すし を たべます。 (em casa)',
            'es': 'いえ ___ すし を たべます。 (en casa)',
          },
          options: <String>['で', 'を', 'か'],
          correctOption: 'で',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:imasu_arimasu',
      language: 'ja',
      level: 'N5',
      order: 9,
      titles: <String, String>{
        'en': 'Existence: います (Living) vs. あります (Things)',
        'pt-BR': 'Existência: います (Seres vivos) vs. あります (Objetos)',
        'es': 'Existencia: います (Seres vivos) vs. あります (Objetos)',
      },
      explanations: <String, String>{
        'en':
            'Use います for people and animals, and あります for objects and plants. Mark the location with に.',
        'pt-BR':
            'Use います para pessoas e animais, e あります para objetos e plantas. O lugar leva に.',
        'es':
            'Usa います para personas y animales, y あります para objetos y plantas. El lugar lleva に.',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'いえ に ねこ が います。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'いえ', gloss: <String, String>{
              'en': 'house',
              'pt-BR': 'casa',
              'es': 'casa'
            }),
            GrammarToken(surface: 'に', gloss: <String, String>{
              'en': 'in/at',
              'pt-BR': 'em',
              'es': 'en'
            }),
            GrammarToken(surface: 'ねこ', gloss: <String, String>{
              'en': 'cat',
              'pt-BR': 'gato',
              'es': 'gato'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'います', gloss: <String, String>{
              'en': 'exists (living)',
              'pt-BR': 'há/está (vivo)',
              'es': 'hay/está (vivo)'
            }),
          ],
          translations: <String, String>{
            'en': 'There is a cat at home.',
            'pt-BR': 'Há um gato em casa.',
            'es': 'Hay un gato en casa.',
          },
        ),
        GrammarExample(
          sentence: 'いえ に ほん が あります。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'いえ', gloss: <String, String>{
              'en': 'house',
              'pt-BR': 'casa',
              'es': 'casa'
            }),
            GrammarToken(surface: 'に', gloss: <String, String>{
              'en': 'in/at',
              'pt-BR': 'em',
              'es': 'en'
            }),
            GrammarToken(surface: 'ほん', gloss: <String, String>{
              'en': 'book',
              'pt-BR': 'livro',
              'es': 'libro'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'あります', gloss: <String, String>{
              'en': 'exists (object)',
              'pt-BR': 'há/existe (coisa)',
              'es': 'hay (objeto)'
            }),
          ],
          translations: <String, String>{
            'en': 'There is a book at home.',
            'pt-BR': 'Há um livro em casa.',
            'es': 'Hay un libro en casa.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:imasu_arimasu:drill_1',
          prompt: <String, String>{
            'en': 'いえ に いぬ が ___。 (a dog is at home)',
            'pt-BR': 'いえ に いぬ が ___。 (há um cachorro em casa)',
            'es': 'いえ に いぬ が ___。 (hay un perro en casa)',
          },
          options: <String>['います', 'あります', 'です'],
          correctOption: 'います',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:adjectives_i_na',
      language: 'ja',
      level: 'N5',
      order: 10,
      titles: <String, String>{
        'en': '-い and -な Adjectives Basics',
        'pt-BR': 'Adjetivos -い e -な (Básico)',
        'es': 'Adjetivos -い y -な (Básico)',
      },
      explanations: <String, String>{
        'en':
            '-い adjectives connect directly to nouns (あかい はな) and negate with くない; -な adjectives insert な before nouns (しずか な いえ).',
        'pt-BR':
            'Adjetivos -い ligam direto ao substantivo (あかい はな) e negam com くない; adjetivos -な usam な antes do substantivo (しずか な いえ).',
        'es':
            'Los adjetivos -い se unen directo al sustantivo (あかい はな) y niegan con くない; los -な usan な antes del sustantivo (しずか な いえ).',
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'あかい はな です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'あかい', gloss: <String, String>{
              'en': 'red (-i)',
              'pt-BR': 'vermelha (-i)',
              'es': 'roja (-i)'
            }),
            GrammarToken(surface: 'はな', gloss: <String, String>{
              'en': 'flower',
              'pt-BR': 'flor',
              'es': 'flor'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'It is a red flower.',
            'pt-BR': 'É uma flor vermelha.',
            'es': 'Es una flor roja.',
          },
        ),
        GrammarExample(
          sentence: 'しずか な いえ です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'しずか', gloss: <String, String>{
              'en': 'quiet (-na)',
              'pt-BR': 'silenciosa (-na)',
              'es': 'tranquila (-na)'
            }),
            GrammarToken(surface: 'な', gloss: <String, String>{
              'en': 'connector',
              'pt-BR': 'conector',
              'es': 'conector'
            }),
            GrammarToken(surface: 'いえ', gloss: <String, String>{
              'en': 'house',
              'pt-BR': 'casa',
              'es': 'casa'
            }),
            GrammarToken(
                surface: 'です',
                gloss: <String, String>{'en': 'is', 'pt-BR': 'é', 'es': 'es'}),
          ],
          translations: <String, String>{
            'en': 'It is a quiet house.',
            'pt-BR': 'É uma casa silenciosa.',
            'es': 'Es una casa tranquila.',
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:adjectives_i_na:drill_1',
          prompt: <String, String>{
            'en': 'しずか ___ いえ です。 (quiet house)',
            'pt-BR': 'しずか ___ いえ です。 (casa silenciosa)',
            'es': 'しずか ___ いえ です。 (casa tranquila)',
          },
          options: <String>['な', 'を', 'か'],
          correctOption: 'な',
        ),
      ],
    ),
  ];
}
