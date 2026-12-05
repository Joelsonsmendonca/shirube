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
    GrammarLesson(
      id: 'ja:grammar:deshita',
      language: 'ja',
      level: 'N5',
      order: 11,
      titles: <String, String>{
        'en': 'でした — Past of です',
        'pt-BR': 'でした — Passado de です',
        'es': 'でした — Pasado de です'
      },
      explanations: <String, String>{
        'en':
            'Put です in the past with でした ("was"). The polite negative past is じゃありませんでした ("was not").',
        'pt-BR':
            'Para o passado de です, use でした ("era, foi"). O negativo educado no passado é じゃありませんでした ("não era").',
        'es':
            'Para el pasado de です usa でした ("era, fue"). El negativo cortés en pasado es じゃありませんでした ("no era").'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'きのう は あめ でした。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'きのう', gloss: <String, String>{
              'en': 'yesterday',
              'pt-BR': 'ontem',
              'es': 'ayer'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'あめ', gloss: <String, String>{
              'en': 'rain',
              'pt-BR': 'chuva',
              'es': 'lluvia'
            }),
            GrammarToken(surface: 'でした', gloss: <String, String>{
              'en': 'was',
              'pt-BR': 'foi',
              'es': 'fue'
            }),
          ],
          translations: <String, String>{
            'en': 'Yesterday was rainy.',
            'pt-BR': 'Ontem foi um dia de chuva.',
            'es': 'Ayer fue un día de lluvia.'
          },
        ),
        GrammarExample(
          sentence: 'テスト は かんたん じゃありませんでした。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'テスト', gloss: <String, String>{
              'en': 'test',
              'pt-BR': 'prova',
              'es': 'examen'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'かんたん', gloss: <String, String>{
              'en': 'easy',
              'pt-BR': 'fácil',
              'es': 'fácil'
            }),
            GrammarToken(surface: 'じゃありませんでした', gloss: <String, String>{
              'en': 'was not',
              'pt-BR': 'não foi',
              'es': 'no fue'
            }),
          ],
          translations: <String, String>{
            'en': 'The test was not easy.',
            'pt-BR': 'A prova não foi fácil.',
            'es': 'El examen no fue fácil.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:deshita:drill_1',
          prompt: <String, String>{
            'en': 'きのう は やすみ ___。',
            'pt-BR': 'きのう は やすみ ___。',
            'es': 'きのう は やすみ ___。'
          },
          options: <String>['でした', 'です', 'ます'],
          correctOption: 'でした',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:mashita',
      language: 'ja',
      level: 'N5',
      order: 12,
      titles: <String, String>{
        'en': 'ました — Past of verbs',
        'pt-BR': 'ました — Passado dos verbos',
        'es': 'ました — Pasado de los verbos'
      },
      explanations: <String, String>{
        'en':
            'Change ます to ました for the past ("did"), and to ませんでした for the negative past ("did not").',
        'pt-BR':
            'Troque ます por ました para o passado ("fiz") e por ませんでした para o negativo no passado ("não fiz").',
        'es':
            'Cambia ます por ました para el pasado ("hice") y por ませんでした para el negativo en pasado ("no hice").'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'きのう すし を たべました。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'きのう', gloss: <String, String>{
              'en': 'yesterday',
              'pt-BR': 'ontem',
              'es': 'ayer'
            }),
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
            GrammarToken(surface: 'たべました', gloss: <String, String>{
              'en': 'ate',
              'pt-BR': 'comi',
              'es': 'comí'
            }),
          ],
          translations: <String, String>{
            'en': 'I ate sushi yesterday.',
            'pt-BR': 'Ontem eu comi sushi.',
            'es': 'Ayer comí sushi.'
          },
        ),
        GrammarExample(
          sentence: 'けさ なにも たべませんでした。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'けさ', gloss: <String, String>{
              'en': 'this morning',
              'pt-BR': 'hoje de manhã',
              'es': 'esta mañana'
            }),
            GrammarToken(surface: 'なにも', gloss: <String, String>{
              'en': 'nothing',
              'pt-BR': 'nada',
              'es': 'nada'
            }),
            GrammarToken(surface: 'たべませんでした', gloss: <String, String>{
              'en': 'did not eat',
              'pt-BR': 'não comi',
              'es': 'no comí'
            }),
          ],
          translations: <String, String>{
            'en': 'I did not eat anything this morning.',
            'pt-BR': 'Hoje de manhã eu não comi nada.',
            'es': 'Esta mañana no comí nada.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:mashita:drill_1',
          prompt: <String, String>{
            'en': 'きのう ほん を よみ___。',
            'pt-BR': 'きのう ほん を よみ___。',
            'es': 'きのう ほん を よみ___。'
          },
          options: <String>['ました', 'ます', 'ません'],
          correctOption: 'ました',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:tai',
      language: 'ja',
      level: 'N5',
      order: 13,
      titles: <String, String>{
        'en': 'たい — Wanting to do',
        'pt-BR': 'たい — Querer fazer',
        'es': 'たい — Querer hacer'
      },
      explanations: <String, String>{
        'en':
            'Replace ます with たい to say what you want to do: たべます becomes たべたい ("I want to eat").',
        'pt-BR':
            'Troque ます por たい para dizer o que você quer fazer: たべます vira たべたい ("quero comer").',
        'es':
            'Cambia ます por たい para decir lo que quieres hacer: たべます pasa a たべたい ("quiero comer").'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'にほん に いきたい です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'にほん', gloss: <String, String>{
              'en': 'Japan',
              'pt-BR': 'Japão',
              'es': 'Japón'
            }),
            GrammarToken(surface: 'に', gloss: <String, String>{
              'en': 'to',
              'pt-BR': 'para',
              'es': 'a'
            }),
            GrammarToken(surface: 'いきたい', gloss: <String, String>{
              'en': 'want to go',
              'pt-BR': 'quero ir',
              'es': 'quiero ir'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
          ],
          translations: <String, String>{
            'en': 'I want to go to Japan.',
            'pt-BR': 'Eu quero ir ao Japão.',
            'es': 'Quiero ir a Japón.'
          },
        ),
        GrammarExample(
          sentence: 'みず を のみたい です。',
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
            GrammarToken(surface: 'のみたい', gloss: <String, String>{
              'en': 'want to drink',
              'pt-BR': 'quero beber',
              'es': 'quiero beber'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
          ],
          translations: <String, String>{
            'en': 'I want to drink water.',
            'pt-BR': 'Quero beber água.',
            'es': 'Quiero beber agua.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:tai:drill_1',
          prompt: <String, String>{
            'en': 'すし を たべ___ です。',
            'pt-BR': 'すし を たべ___ です。',
            'es': 'すし を たべ___ です。'
          },
          options: <String>['たい', 'ます', 'ました'],
          correctOption: 'たい',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:mashou',
      language: 'ja',
      level: 'N5',
      order: 14,
      titles: <String, String>{
        'en': 'ましょう / ませんか — Inviting',
        'pt-BR': 'ましょう / ませんか — Convidar',
        'es': 'ましょう / ませんか — Invitar'
      },
      explanations: <String, String>{
        'en':
            'ましょう means "let\'s ..." and ませんか politely invites: "won\'t you ...?"',
        'pt-BR':
            'ましょう quer dizer "vamos ..." e ませんか faz um convite educado: "que tal ...?"',
        'es':
            'ましょう significa "vamos a ..." y ませんか invita con cortesía: "¿por qué no ...?"'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'こうえん に いきましょう。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'こうえん', gloss: <String, String>{
              'en': 'park',
              'pt-BR': 'parque',
              'es': 'parque'
            }),
            GrammarToken(surface: 'に', gloss: <String, String>{
              'en': 'to',
              'pt-BR': 'para',
              'es': 'a'
            }),
            GrammarToken(surface: 'いきましょう', gloss: <String, String>{
              'en': 'let\'s go',
              'pt-BR': 'vamos',
              'es': 'vamos'
            }),
          ],
          translations: <String, String>{
            'en': 'Let\'s go to the park.',
            'pt-BR': 'Vamos ao parque.',
            'es': 'Vamos al parque.'
          },
        ),
        GrammarExample(
          sentence: 'えいが を みませんか。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'えいが', gloss: <String, String>{
              'en': 'movie',
              'pt-BR': 'filme',
              'es': 'película'
            }),
            GrammarToken(surface: 'を', gloss: <String, String>{
              'en': 'object',
              'pt-BR': 'objeto',
              'es': 'objeto'
            }),
            GrammarToken(surface: 'みませんか', gloss: <String, String>{
              'en': 'won\'t you watch?',
              'pt-BR': 'que tal assistir?',
              'es': '¿por qué no vemos?'
            }),
          ],
          translations: <String, String>{
            'en': 'Would you like to watch a movie?',
            'pt-BR': 'Que tal assistir a um filme?',
            'es': '¿Vemos una película?'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:mashou:drill_1',
          prompt: <String, String>{
            'en': 'ごはん を たべ___。 (let\'s eat)',
            'pt-BR': 'ごはん を たべ___。 (vamos comer)',
            'es': 'ごはん を たべ___。 (vamos a comer)'
          },
          options: <String>['ましょう', 'たい', 'ました'],
          correctOption: 'ましょう',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:kara_made',
      language: 'ja',
      level: 'N5',
      order: 15,
      titles: <String, String>{
        'en': 'から / まで — From ... to ...',
        'pt-BR': 'から / まで — De ... até ...',
        'es': 'から / まで — Desde ... hasta ...'
      },
      explanations: <String, String>{
        'en':
            'から marks where or when something starts, まで where or when it ends.',
        'pt-BR':
            'から marca onde ou quando algo começa, e まで onde ou quando termina.',
        'es':
            'から marca dónde o cuándo empieza algo, y まで dónde o cuándo termina.'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'うち から えき まで あるきます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'うち', gloss: <String, String>{
              'en': 'home',
              'pt-BR': 'casa',
              'es': 'casa'
            }),
            GrammarToken(surface: 'から', gloss: <String, String>{
              'en': 'from',
              'pt-BR': 'de',
              'es': 'desde'
            }),
            GrammarToken(surface: 'えき', gloss: <String, String>{
              'en': 'station',
              'pt-BR': 'estação',
              'es': 'estación'
            }),
            GrammarToken(surface: 'まで', gloss: <String, String>{
              'en': 'to, until',
              'pt-BR': 'até',
              'es': 'hasta'
            }),
            GrammarToken(surface: 'あるきます', gloss: <String, String>{
              'en': 'walk',
              'pt-BR': 'ando',
              'es': 'camino'
            }),
          ],
          translations: <String, String>{
            'en': 'I walk from home to the station.',
            'pt-BR': 'Eu ando de casa até a estação.',
            'es': 'Camino de casa a la estación.'
          },
        ),
        GrammarExample(
          sentence: 'げつようび から きんようび まで はたらきます。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'げつようび', gloss: <String, String>{
              'en': 'Monday',
              'pt-BR': 'segunda-feira',
              'es': 'lunes'
            }),
            GrammarToken(surface: 'から', gloss: <String, String>{
              'en': 'from',
              'pt-BR': 'de',
              'es': 'desde'
            }),
            GrammarToken(surface: 'きんようび', gloss: <String, String>{
              'en': 'Friday',
              'pt-BR': 'sexta-feira',
              'es': 'viernes'
            }),
            GrammarToken(surface: 'まで', gloss: <String, String>{
              'en': 'to, until',
              'pt-BR': 'até',
              'es': 'hasta'
            }),
            GrammarToken(surface: 'はたらきます', gloss: <String, String>{
              'en': 'work',
              'pt-BR': 'trabalho',
              'es': 'trabajo'
            }),
          ],
          translations: <String, String>{
            'en': 'I work from Monday to Friday.',
            'pt-BR': 'Eu trabalho de segunda a sexta.',
            'es': 'Trabajo de lunes a viernes.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:kara_made:drill_1',
          prompt: <String, String>{
            'en': 'くじ ___ ごじ まで べんきょう します。',
            'pt-BR': 'くじ ___ ごじ まで べんきょう します。',
            'es': 'くじ ___ ごじ まで べんきょう します。'
          },
          options: <String>['から', 'まで', 'を'],
          correctOption: 'から',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:suki_ga',
      language: 'ja',
      level: 'N5',
      order: 16,
      titles: <String, String>{
        'en': 'が すき です — Liking something',
        'pt-BR': 'が すき です — Gostar de algo',
        'es': 'が すき です — Gustar algo'
      },
      explanations: <String, String>{
        'en':
            'To say you like something, mark it with が: ねこ が すき です ("I like cats"). きらい means the opposite.',
        'pt-BR':
            'Para dizer do que você gosta, marque a coisa com が: ねこ が すき です ("eu gosto de gatos"). きらい é o contrário.',
        'es':
            'Para decir lo que te gusta, marca la cosa con が: ねこ が すき です ("me gustan los gatos"). きらい es lo contrario.'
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
              'pt-BR': 'gosto',
              'es': 'gusta'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
          ],
          translations: <String, String>{
            'en': 'I like sushi.',
            'pt-BR': 'Eu gosto de sushi.',
            'es': 'Me gusta el sushi.'
          },
        ),
        GrammarExample(
          sentence: 'あに は さかな が きらい です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'あに', gloss: <String, String>{
              'en': 'my older brother',
              'pt-BR': 'meu irmão mais velho',
              'es': 'mi hermano mayor'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'さかな', gloss: <String, String>{
              'en': 'fish',
              'pt-BR': 'peixe',
              'es': 'pescado'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'きらい', gloss: <String, String>{
              'en': 'disliked',
              'pt-BR': 'não gosta',
              'es': 'no le gusta'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
          ],
          translations: <String, String>{
            'en': 'My older brother doesn\'t like fish.',
            'pt-BR': 'Meu irmão mais velho não gosta de peixe.',
            'es': 'A mi hermano mayor no le gusta el pescado.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:suki_ga:drill_1',
          prompt: <String, String>{
            'en': 'ねこ ___ すき です。',
            'pt-BR': 'ねこ ___ すき です。',
            'es': 'ねこ ___ すき です。'
          },
          options: <String>['が', 'を', 'で'],
          correctOption: 'が',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:question_words',
      language: 'ja',
      level: 'N5',
      order: 17,
      titles: <String, String>{
        'en': 'なに / だれ / どこ / いつ — Question words',
        'pt-BR': 'なに / だれ / どこ / いつ — Palavras de pergunta',
        'es': 'なに / だれ / どこ / いつ — Palabras de pregunta'
      },
      explanations: <String, String>{
        'en':
            'Swap the unknown part for a question word and end with か: なに (what), だれ (who), どこ (where), いつ (when).',
        'pt-BR':
            'Troque a parte que você não sabe por uma palavra de pergunta e termine com か: なに (o quê), だれ (quem), どこ (onde), いつ (quando).',
        'es':
            'Cambia la parte que no sabes por una palabra de pregunta y termina con か: なに (qué), だれ (quién), どこ (dónde), いつ (cuándo).'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'トイレ は どこ です か。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'トイレ', gloss: <String, String>{
              'en': 'toilet',
              'pt-BR': 'banheiro',
              'es': 'baño'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'どこ', gloss: <String, String>{
              'en': 'where',
              'pt-BR': 'onde',
              'es': 'dónde'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
            GrammarToken(surface: 'か', gloss: <String, String>{
              'en': 'question',
              'pt-BR': 'pergunta',
              'es': 'pregunta'
            }),
          ],
          translations: <String, String>{
            'en': 'Where is the toilet?',
            'pt-BR': 'Onde fica o banheiro?',
            'es': '¿Dónde está el baño?'
          },
        ),
        GrammarExample(
          sentence: 'あの ひと は だれ です か。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'あの', gloss: <String, String>{
              'en': 'that',
              'pt-BR': 'aquela',
              'es': 'esa'
            }),
            GrammarToken(surface: 'ひと', gloss: <String, String>{
              'en': 'person',
              'pt-BR': 'pessoa',
              'es': 'persona'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'だれ', gloss: <String, String>{
              'en': 'who',
              'pt-BR': 'quem',
              'es': 'quién'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
            GrammarToken(surface: 'か', gloss: <String, String>{
              'en': 'question',
              'pt-BR': 'pergunta',
              'es': 'pregunta'
            }),
          ],
          translations: <String, String>{
            'en': 'Who is that person?',
            'pt-BR': 'Quem é aquela pessoa?',
            'es': '¿Quién es esa persona?'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:question_words:drill_1',
          prompt: <String, String>{
            'en': 'えき は ___ です か。 (where?)',
            'pt-BR': 'えき は ___ です か。 (onde?)',
            'es': 'えき は ___ です か。 (¿dónde?)'
          },
          options: <String>['どこ', 'だれ', 'いつ'],
          correctOption: 'どこ',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:tsu_counter',
      language: 'ja',
      level: 'N5',
      order: 18,
      titles: <String, String>{
        'en': 'ひとつ, ふたつ — Counting things',
        'pt-BR': 'ひとつ, ふたつ — Contar coisas',
        'es': 'ひとつ, ふたつ — Contar cosas'
      },
      explanations: <String, String>{
        'en':
            'For everyday objects, count with ひとつ (1), ふたつ (2), みっつ (3), よっつ (4), いつつ (5). The number goes right before the verb.',
        'pt-BR':
            'Para objetos do dia a dia, conte com ひとつ (1), ふたつ (2), みっつ (3), よっつ (4), いつつ (5). O número vem logo antes do verbo.',
        'es':
            'Para objetos cotidianos, cuenta con ひとつ (1), ふたつ (2), みっつ (3), よっつ (4), いつつ (5). El número va justo antes del verbo.'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'りんご を ふたつ かいました。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'りんご', gloss: <String, String>{
              'en': 'apple',
              'pt-BR': 'maçã',
              'es': 'manzana'
            }),
            GrammarToken(surface: 'を', gloss: <String, String>{
              'en': 'object',
              'pt-BR': 'objeto',
              'es': 'objeto'
            }),
            GrammarToken(surface: 'ふたつ', gloss: <String, String>{
              'en': 'two (things)',
              'pt-BR': 'duas (coisas)',
              'es': 'dos (cosas)'
            }),
            GrammarToken(surface: 'かいました', gloss: <String, String>{
              'en': 'bought',
              'pt-BR': 'comprei',
              'es': 'compré'
            }),
          ],
          translations: <String, String>{
            'en': 'I bought two apples.',
            'pt-BR': 'Comprei duas maçãs.',
            'es': 'Compré dos manzanas.'
          },
        ),
        GrammarExample(
          sentence: 'たまご が ひとつ あります。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'たまご', gloss: <String, String>{
              'en': 'egg',
              'pt-BR': 'ovo',
              'es': 'huevo'
            }),
            GrammarToken(surface: 'が', gloss: <String, String>{
              'en': 'subject',
              'pt-BR': 'sujeito',
              'es': 'sujeto'
            }),
            GrammarToken(surface: 'ひとつ', gloss: <String, String>{
              'en': 'one (thing)',
              'pt-BR': 'um (coisa)',
              'es': 'uno (cosa)'
            }),
            GrammarToken(surface: 'あります', gloss: <String, String>{
              'en': 'there is',
              'pt-BR': 'tem',
              'es': 'hay'
            }),
          ],
          translations: <String, String>{
            'en': 'There is one egg.',
            'pt-BR': 'Tem um ovo.',
            'es': 'Hay un huevo.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:tsu_counter:drill_1',
          prompt: <String, String>{
            'en': 'みかん を ___ ください。 (2)',
            'pt-BR': 'みかん を ___ ください。 (2)',
            'es': 'みかん を ___ ください。 (2)'
          },
          options: <String>['ふたつ', 'ひとつ', 'いつつ'],
          correctOption: 'ふたつ',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:te_kudasai',
      language: 'ja',
      level: 'N5',
      order: 19,
      titles: <String, String>{
        'en': 'て ください — Asking politely',
        'pt-BR': 'て ください — Pedir com educação',
        'es': 'て ください — Pedir con cortesía'
      },
      explanations: <String, String>{
        'en':
            'A verb in the て form plus ください politely asks someone to do it: みて ください ("please look").',
        'pt-BR':
            'Verbo na forma て mais ください pede com educação que alguém faça algo: みて ください ("olhe, por favor").',
        'es':
            'Un verbo en forma て más ください pide con cortesía que alguien lo haga: みて ください ("mira, por favor").'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'ここ に なまえ を かいて ください。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'ここ', gloss: <String, String>{
              'en': 'here',
              'pt-BR': 'aqui',
              'es': 'aquí'
            }),
            GrammarToken(surface: 'に', gloss: <String, String>{
              'en': 'to',
              'pt-BR': 'para',
              'es': 'a'
            }),
            GrammarToken(surface: 'なまえ', gloss: <String, String>{
              'en': 'name',
              'pt-BR': 'nome',
              'es': 'nombre'
            }),
            GrammarToken(surface: 'を', gloss: <String, String>{
              'en': 'object',
              'pt-BR': 'objeto',
              'es': 'objeto'
            }),
            GrammarToken(surface: 'かいて', gloss: <String, String>{
              'en': 'write (て form)',
              'pt-BR': 'escreva (forma て)',
              'es': 'escribe (forma て)'
            }),
            GrammarToken(surface: 'ください', gloss: <String, String>{
              'en': 'please',
              'pt-BR': 'por favor',
              'es': 'por favor'
            }),
          ],
          translations: <String, String>{
            'en': 'Please write your name here.',
            'pt-BR': 'Escreva seu nome aqui, por favor.',
            'es': 'Escribe tu nombre aquí, por favor.'
          },
        ),
        GrammarExample(
          sentence: 'もう いちど いって ください。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'もう いちど', gloss: <String, String>{
              'en': 'once more',
              'pt-BR': 'mais uma vez',
              'es': 'una vez más'
            }),
            GrammarToken(surface: 'いって', gloss: <String, String>{
              'en': 'say (て form)',
              'pt-BR': 'diga (forma て)',
              'es': 'di (forma て)'
            }),
            GrammarToken(surface: 'ください', gloss: <String, String>{
              'en': 'please',
              'pt-BR': 'por favor',
              'es': 'por favor'
            }),
          ],
          translations: <String, String>{
            'en': 'Please say it once more.',
            'pt-BR': 'Diga mais uma vez, por favor.',
            'es': 'Dilo una vez más, por favor.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:te_kudasai:drill_1',
          prompt: <String, String>{
            'en': 'これ を み___ ください。',
            'pt-BR': 'これ を み___ ください。',
            'es': 'これ を み___ ください。'
          },
          options: <String>['て', 'た', 'ます'],
          correctOption: 'て',
        ),
      ],
    ),
    GrammarLesson(
      id: 'ja:grammar:adjectives_past',
      language: 'ja',
      level: 'N5',
      order: 20,
      titles: <String, String>{
        'en': 'かった / でした — Adjectives in the past',
        'pt-BR': 'かった / でした — Adjetivos no passado',
        'es': 'かった / でした — Adjetivos en pasado'
      },
      explanations: <String, String>{
        'en':
            'い-adjectives change い to かった for the past: たかい becomes たかかった. な-adjectives use でした: しずか でした.',
        'pt-BR':
            'Adjetivos em い trocam い por かった no passado: たかい vira たかかった. Adjetivos em な usam でした: しずか でした.',
        'es':
            'Los adjetivos en い cambian い por かった en pasado: たかい pasa a たかかった. Los adjetivos en な usan でした: しずか でした.'
      },
      examples: <GrammarExample>[
        GrammarExample(
          sentence: 'きのう は さむかった です。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'きのう', gloss: <String, String>{
              'en': 'yesterday',
              'pt-BR': 'ontem',
              'es': 'ayer'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'さむかった', gloss: <String, String>{
              'en': 'was cold',
              'pt-BR': 'estava frio',
              'es': 'hizo frío'
            }),
            GrammarToken(surface: 'です', gloss: <String, String>{
              'en': 'is (polite)',
              'pt-BR': 'é (educado)',
              'es': 'es (cortés)'
            }),
          ],
          translations: <String, String>{
            'en': 'It was cold yesterday.',
            'pt-BR': 'Ontem estava frio.',
            'es': 'Ayer hizo frío.'
          },
        ),
        GrammarExample(
          sentence: 'こうえん は しずか でした。',
          tokens: <GrammarToken>[
            GrammarToken(surface: 'こうえん', gloss: <String, String>{
              'en': 'park',
              'pt-BR': 'parque',
              'es': 'parque'
            }),
            GrammarToken(surface: 'は', gloss: <String, String>{
              'en': 'topic',
              'pt-BR': 'tópico',
              'es': 'tema'
            }),
            GrammarToken(surface: 'しずか', gloss: <String, String>{
              'en': 'quiet',
              'pt-BR': 'tranquilo',
              'es': 'tranquilo'
            }),
            GrammarToken(surface: 'でした', gloss: <String, String>{
              'en': 'was',
              'pt-BR': 'estava',
              'es': 'estaba'
            }),
          ],
          translations: <String, String>{
            'en': 'The park was quiet.',
            'pt-BR': 'O parque estava tranquilo.',
            'es': 'El parque estaba tranquilo.'
          },
        ),
      ],
      drills: <GrammarDrill>[
        GrammarDrill(
          srsItemId: 'ja:grammar:adjectives_past:drill_1',
          prompt: <String, String>{
            'en': 'すし は おいし___ です。 (past)',
            'pt-BR': 'すし は おいし___ です。 (passado)',
            'es': 'すし は おいし___ です。 (pasado)'
          },
          options: <String>['かった', 'い', 'でした'],
          correctOption: 'かった',
        ),
      ],
    ),
  ];
}
