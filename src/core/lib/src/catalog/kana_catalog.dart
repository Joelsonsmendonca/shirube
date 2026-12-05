import 'models.dart';

class _BasicKanaDef {
  const _BasicKanaDef(
    this.symbol,
    this.reading,
    this.en,
    this.ptBr,
    this.es,
  );

  final String symbol;
  final String reading;
  final String en;
  final String ptBr;
  final String es;
}

class _RowDef {
  const _RowDef(
    this.key,
    this.enTitle,
    this.ptTitle,
    this.esTitle,
    this.chars,
  );

  final String key;
  final String enTitle;
  final String ptTitle;
  final String esTitle;
  final List<_BasicKanaDef> chars;
}

class JapaneseKanaCatalog {
  static String _svgFileFor(String symbol) {
    final hex = symbol.runes.single.toRadixString(16).padLeft(5, '0');
    return '$hex.svg';
  }

  static const List<_RowDef> _hiraganaRows = <_RowDef>[
    _RowDef('row_a', 'Vowels (a–o)', 'Vogais (a–o)',
        'Vocales (a–o)', <_BasicKanaDef>[
      _BasicKanaDef('あ', 'a', 'An Antenna with a loop', 'Uma Antena com laço',
          'Una Antena con lazo'),
      _BasicKanaDef('い', 'i', 'Two Eels swimming side by side',
          'Dois Ioiôs lado a lado', 'Dos anguilas juntas (i)'),
      _BasicKanaDef('う', 'u', 'A boxer bending from an "Ooh!" punch',
          'Um U deitado levando um golpe', 'Una U inclinada al decir "¡Uh!"'),
      _BasicKanaDef('え', 'e', 'An Exotic bird stepping forward',
          'Uma garça Elegante andando', 'Un ave Exótica caminando'),
      _BasicKanaDef(
          'お',
          'o',
          'A UFO golfer swinging at an "O" ball',
          'Um Olho girando com ponto ao lado',
          'Un OVNI flotando sobre un lazo'),
    ]),
    _RowDef('row_ka', 'K-row (ka–ko)', 'Fileira K (ka–ko)',
        'Fila K (ka–ko)', <_BasicKanaDef>[
      _BasicKanaDef('か', 'ka', 'A blade Cutting a stick',
          'Uma faca Cortando (ka) um galho', 'Una hoja Cortando (ka) una rama'),
      _BasicKanaDef('き', 'ki', 'An old-fashioned Key',
          'Uma chave antiga (Key -> ki)', 'Una llave antigua (Key -> ki)'),
      _BasicKanaDef('く', 'ku', 'A Cuckoo bird beak', 'O bico de um Cuco (ku)',
          'El pico de un Cuco (ku)'),
      _BasicKanaDef('け', 'ke', 'A Keg of sake standing upright',
          'Um barril de saquê (Keg -> ke)', 'Un barril abierto (ke)'),
      _BasicKanaDef('こ', 'ko', 'Two Koi fish swimming together',
          'Duas carpas Koi nadando juntas', 'Dos peces Koi nadando juntos'),
    ]),
    _RowDef('row_sa', 'S-row (sa–so)', 'Fileira S (sa–so)',
        'Fila S (sa–so)', <_BasicKanaDef>[
      _BasicKanaDef('さ', 'sa', 'A smiling Salsa dancer',
          'Um sorriso de Sábio (sa)', 'Una sonrisa de Salsa (sa)'),
      _BasicKanaDef('し', 'shi', 'A fishing hook catching a Sheep',
          'Um anzol curvado (shi)', 'Un anzuelo largo (shi)'),
      _BasicKanaDef('す', 'su', 'A Swing looping downward',
          'Um laço de Suco descendo (su)', 'Un columpio en espiral (su)'),
      _BasicKanaDef('せ', 'se', 'A wide mouth Saying "seh"',
          'Uma boca aberta dizendo "sê"', 'Una boca diciendo "se"'),
      _BasicKanaDef(
          'そ',
          'so',
          'A zig-zag Sewing stitch',
          'Um ponto de costura em zigue-zague (so)',
          'Una puntada en zigzag (so)'),
    ]),
    _RowDef('row_ta', 'T-row (ta–to)', 'Fileira T (ta–to)',
        'Fila T (ta–to)', <_BasicKanaDef>[
      _BasicKanaDef('た', 'ta', 'Literally spells "t-a"',
          'Lembra as letras "t" e "a"', 'Parece las letras "t" y "a"'),
      _BasicKanaDef('ち', 'chi', 'A Cheerleader shaped like 5',
          'Um número 5 animado (chi)', 'Un número 5 alegre (chi)'),
      _BasicKanaDef('つ', 'tsu', 'A curling Tsunami wave',
          'Uma onda de Tsunami curvada', 'Una ola de Tsunami curvada'),
      _BasicKanaDef('て', 'te', 'A dog Tail curving below a bar',
          'Um Teto com curva embaixo (te)', 'Un Techo con curva debajo (te)'),
      _BasicKanaDef(
          'と',
          'to',
          'A Toe with a splinter',
          'Um Toco com espinho preso (to)',
          'Un Tornillo clavado en curva (to)'),
    ]),
    _RowDef('row_na', 'N-row (na–no)', 'Fileira N (na–no)',
        'Fila N (na–no)', <_BasicKanaDef>[
      _BasicKanaDef('な', 'na', 'A knot tied by a Nun',
          'Um nó amarrado com cruz (na)', 'Un nudo atado bajo una cruz (na)'),
      _BasicKanaDef('に', 'ni', 'A Knee cap beside a leg',
          'Um joelho dobrado ao lado (ni)', 'Una rodilla con dos líneas (ni)'),
      _BasicKanaDef(
          'ぬ',
          'nu',
          'Noodles tangled with a loop tail',
          'Macarrão (Noodles) com lacinho no fim',
          'Fideos (Noodles) con lazo final'),
      _BasicKanaDef(
          'ね',
          'ne',
          'A cat curling by a pole (Neko)',
          'Um gato (Neko) enrolado num poste',
          'Un gato (Neko) junto a un poste'),
      _BasicKanaDef('の', 'no', 'A "No" entry sign spiral',
          'Uma placa circular de "No" (proibido)', 'Una señal espiral de "No"'),
    ]),
    _RowDef('row_ha', 'H-row (ha–ho)', 'Fileira H (ha–ho)',
        'Fila H (ha–ho)', <_BasicKanaDef>[
      _BasicKanaDef('は', 'ha', 'A smiling H saying "Ha!"',
          'Um H sorrindo dizendo "Ha!"', 'Una H riendo "¡Ha!"'),
      _BasicKanaDef('ひ', 'hi', 'A big grinning "Hee-hee" smile',
          'Um sorriso largo de "Hi-hi!"', 'Una gran sonrisa de "¡Ji-ji!"'),
      _BasicKanaDef('ふ', 'fu', 'Mount Fuji under clouds',
          'O Monte Fuji entre nuvens (fu)', 'El Monte Fuji con nubes (fu)'),
      _BasicKanaDef('へ', 'he', 'A mountain peak pointing to Heaven',
          'Um chapéu ou montanha (he)', 'Un pico hacia el cielo (he)'),
      _BasicKanaDef('ほ', 'ho', 'A hat on top of は ("Ho-ho!")',
          'Um は com chapéu duplo (ho)', 'Una は con doble techo (ho)'),
    ]),
    _RowDef('row_ma', 'M-row (ma–mo)', 'Fileira M (ma–mo)',
        'Fila M (ma–mo)', <_BasicKanaDef>[
      _BasicKanaDef('ま', 'ma', 'A ship Mast with two crossbars',
          'Um Mastro duplo com laço (ma)', 'Un Mástil doble con lazo (ma)'),
      _BasicKanaDef('み', 'mi', 'Who turned 21? "Me!" (looks like 21)',
          'Parece o número 21 (mi)', 'Parece el número 21 (mi)'),
      _BasicKanaDef('む', 'mu', 'A cow face saying "Moo"',
          'Uma vaca dizendo "Mu"', 'Una vaca diciendo "Mu"'),
      _BasicKanaDef('め', 'me', 'An eye (Me) with no final loop',
          'Um olho (Me) sem lacinho na ponta', 'Un ojo (Me) sin lazo al final'),
      _BasicKanaDef(
          'も',
          'mo',
          'A fish hook catching More worms',
          'Um anzol duplo pegando Mais (mo)',
          'Un anzuelo con Más lombrices (mo)'),
    ]),
    _RowDef('row_ya', 'Y-row (ya–yo)', 'Fileira Y (ya–yo)',
        'Fila Y (ya–yo)', <_BasicKanaDef>[
      _BasicKanaDef('や', 'ya', 'A hairy Yak head', 'A cabeça de um Iaque (ya)',
          'La cabeza de un Yak (ya)'),
      _BasicKanaDef('ゆ', 'yu', 'A Unique tropical fish',
          'Um peixe estilizado (yu)', 'Un pez nadando en círculo (yu)'),
      _BasicKanaDef('よ', 'yo', 'A Yo-yo dangling from a finger',
          'Um Ioiô pendurado (yo)', 'Un Yo-yo colgando (yo)'),
    ]),
    _RowDef('row_ra', 'R-row (ra–ro)', 'Fileira R (ra–ro)',
        'Fila R (ra–ro)', <_BasicKanaDef>[
      _BasicKanaDef('ら', 'ra', 'A Rabbit sitting like a 5',
          'Um coelho sentado (ra)', 'Un conejo sentado (ra)'),
      _BasicKanaDef('り', 'ri', 'Two Reeds swaying in a river',
          'Dois juncos de Rio (ri)', 'Dos juncos junto al Río (ri)'),
      _BasicKanaDef(
          'る',
          'ru',
          'A 3 holding a Ruby loop',
          'Um 3 segurando um Rubi (lacinho)',
          'Un 3 sosteniendo un Rubí (lazo)'),
      _BasicKanaDef(
          'れ',
          're',
          'A runner kicking out (Reaching)',
          'Uma perna chutando para fora (re)',
          'Una pierna pateando hacia fuera (re)'),
      _BasicKanaDef('ろ', 'ro', 'A plain 3 on the Road (no ruby)',
          'Um 3 aberto na Rota (sem lacinho)', 'Un 3 sin lazo en la Ruta (ro)'),
    ]),
    _RowDef('row_wa', 'W & N (wa–n)', 'W e N (wa–n)',
        'W y N (wa–n)', <_BasicKanaDef>[
      _BasicKanaDef('わ', 'wa', 'A white swan curving round (Wa)',
          'Um cisne arredondado (wa)', 'Un cisne curvo (wa)'),
      _BasicKanaDef(
          'を',
          'wo',
          'A surfer shouting "Whoa!" on a wave',
          'Um surfista na onda gritando "Uou!"',
          'Un surfista sobre una ola (wo)'),
      _BasicKanaDef('ん', 'n', 'Literally looks like cursive "n"',
          'Parece exatamente um "n" cursivo', 'Parece una "n" cursiva'),
    ]),
  ];

  static const List<_RowDef> _katakanaRows = <_RowDef>[
    _RowDef('row_a', 'Katakana Vowels (a–o)', 'Katakana Vogais (a–o)',
        'Katakana Vocales (a–o)', <_BasicKanaDef>[
      _BasicKanaDef('ア', 'a', 'An Axe blade', 'Um machado angular (a)',
          'Un hacha afilada (a)'),
      _BasicKanaDef('イ', 'i', 'An Easel standing tall',
          'Um cavalete inclinado (i)', 'Un caballete inclinado (i)'),
      _BasicKanaDef('ウ', 'u', 'Angular roof over う', 'Versão angular de う (u)',
          'Versión angular de う (u)'),
      _BasicKanaDef('エ', 'e', 'An Elevator I-beam',
          'Um elevador em forma de I (e)', 'Una viga de ascensor (e)'),
      _BasicKanaDef('オ', 'o', 'An Opera singer kicking',
          'Uma figura de Ópera chutando (o)', 'Una figura de Ópera (o)'),
    ]),
    _RowDef('row_ka', 'Katakana K-row (ka–ko)', 'Katakana Fileira K (ka–ko)',
        'Katakana Fila K (ka–ko)', <_BasicKanaDef>[
      _BasicKanaDef('カ', 'ka', 'Sharp twin of hiragana か',
          'Versão reta de か (ka)', 'Versión recta de か (ka)'),
      _BasicKanaDef(
          'キ',
          'ki',
          'Top half of hiragana き Key',
          'Metade superior da chave き (ki)',
          'Mitad superior de la llave き (ki)'),
      _BasicKanaDef('ク', 'ku', 'A sharp Cook hat / hawk beak',
          'Um bico afiado (ku)', 'Un pico afilado (ku)'),
      _BasicKanaDef('ケ', 'ke', 'Looks like a tilted K',
          'Lembra um K inclinado (ke)', 'Parece una K inclinada (ke)'),
      _BasicKanaDef(
          'コ',
          'ko',
          'Two right Corners (Ko)',
          'Dois cantos retos formando [ invertido (ko)',
          'Dos esquinas rectas (ko)'),
    ]),
    _RowDef('row_sa', 'Katakana S-row (sa–so)', 'Katakana Fileira S (sa–so)',
        'Katakana Fila S (sa–so)', <_BasicKanaDef>[
      _BasicKanaDef('サ', 'sa', 'A Sardine skewered on two sticks',
          'Duas estacas de cerca (sa)', 'Dos postes cruzados (sa)'),
      _BasicKanaDef('シ', 'shi', 'Smiley looking UP-right (Shi)',
          'Rosto olhando PARA CIMA (shi)', 'Cara mirando HACIA ARRIBA (shi)'),
      _BasicKanaDef('ス', 'su', 'A Skier sliding down a slope',
          'Um esquiador descendo (su)', 'Un esquiador bajando (su)'),
      _BasicKanaDef('セ', 'se', 'Angular version of せ', 'Versão reta de せ (se)',
          'Versión recta de せ (se)'),
      _BasicKanaDef('ソ', 'so', 'One eye looking DOWN-left (So)',
          'Um traço descendo reto (so)', 'Un trazo bajando de arriba (so)'),
    ]),
    _RowDef('row_ta', 'Katakana T-row (ta–to)', 'Katakana Fileira T (ta–to)',
        'Katakana Fila T (ta–to)', <_BasicKanaDef>[
      _BasicKanaDef('タ', 'ta', 'A Tag hanging on ク',
          'Um ク com traço interno (ta)', 'Una ク con barra interna (ta)'),
      _BasicKanaDef('チ', 'chi', 'A Cheerleader doing a high kick',
          'Um teto com perna curvada (chi)', 'Un techo con pierna curva (chi)'),
      _BasicKanaDef(
          'ツ',
          'tsu',
          'Smiley looking DOWN-left (Tsu)',
          'Dois pingos olhando PARA BAIXO (tsu)',
          'Dos gotas mirando HACIA ABAJO (tsu)'),
      _BasicKanaDef('テ', 'te', 'A Telephone pole', 'Um poste de Telefone (te)',
          'Un poste de Teléfono (te)'),
      _BasicKanaDef('ト', 'to', 'A Totem pole with one branch',
          'Um Totem com galho (to)', 'Un Tótem con rama (to)'),
    ]),
    _RowDef('row_na', 'Katakana N-row (na–no)', 'Katakana Fileira N (na–no)',
        'Katakana Fila N (na–no)', <_BasicKanaDef>[
      _BasicKanaDef('ナ', 'na', 'A Narwhal cross', 'Uma cruz curvada (na)',
          'Una cruz curvada (na)'),
      _BasicKanaDef(
          'ニ',
          'ni',
          'The kanji for two (Ni)',
          'Duas linhas paralelas (ni = dois)',
          'Dos líneas paralelas (ni = dos)'),
      _BasicKanaDef('ヌ', 'nu', 'Chopsticks crossing Noodles',
          'Hashis cruzando macarrão (nu)', 'Palillos cruzando fideos (nu)'),
      _BasicKanaDef('ネ', 'ne', 'A bird Nest on a branch',
          'Um Ninho num galho (ne)', 'Un Nido en una rama (ne)'),
      _BasicKanaDef('ノ', 'no', 'The diagonal slash of a "No" sign',
          'O traço diagonal da placa "No"', 'La barra diagonal de "No"'),
    ]),
    _RowDef('row_ha', 'Katakana H-row (ha–ho)', 'Katakana Fileira H (ha–ho)',
        'Katakana Fila H (ha–ho)', <_BasicKanaDef>[
      _BasicKanaDef('ハ', 'ha', 'A peaked Hat (or kanji 8)',
          'Um chapéu aberto (ha)', 'Un sombrero abierto (ha)'),
      _BasicKanaDef('ヒ', 'hi', 'A Heel sticking out', 'Um salto inclinado (hi)',
          'Un tacón inclinado (hi)'),
      _BasicKanaDef('フ', 'fu', 'A sharp corner hood (Fu)',
          'Um canto inclinado (fu)', 'Una esquina inclinada (fu)'),
      _BasicKanaDef('ヘ', 'he', 'Same mountain peak as へ',
          'Igual à montanha へ (he)', 'Igual al pico へ (he)'),
      _BasicKanaDef('ホ', 'ho', 'A Holy cross with two sparks',
          'Uma cruz com dois pontos (ho)', 'Una cruz con dos destellos (ho)'),
    ]),
    _RowDef('row_ma', 'Katakana M-row (ma–mo)', 'Katakana Fileira M (ma–mo)',
        'Katakana Fila M (ma–mo)', <_BasicKanaDef>[
      _BasicKanaDef('マ', 'ma', 'A Manta ray wing',
          'A asa de uma arraia Manta (ma)', 'El ala de una Mantarraya (ma)'),
      _BasicKanaDef('ミ', 'mi', 'Three Missile streaks',
          'Três riscos paralelos (mi)', 'Tres rayas paralelas (mi)'),
      _BasicKanaDef('ム', 'mu', 'A cow snout / triangle (Mu)',
          'Um triângulo de focinho (mu)', 'Un triángulo simple (mu)'),
      _BasicKanaDef('メ', 'me', 'A sword slash X over an eye (Me)',
          'Um corte em X (me)', 'Un corte en X (me)'),
      _BasicKanaDef('モ', 'mo', 'Angular twin of hiragana も',
          'Versão reta de も (mo)', 'Versión recta de も (mo)'),
    ]),
    _RowDef('row_ya', 'Katakana Y-row (ya–yo)', 'Katakana Fileira Y (ya–yo)',
        'Katakana Fila Y (ya–yo)', <_BasicKanaDef>[
      _BasicKanaDef('ヤ', 'ya', 'Angular twin of hiragana や',
          'Versão reta de や (ya)', 'Versión recta de や (ya)'),
      _BasicKanaDef(
          'ユ',
          'yu',
          'A U-boat periscope on water',
          'Um periscópio sobre a linha (yu)',
          'Un periscopio sobre la línea (yu)'),
      _BasicKanaDef('ヨ', 'yo', 'Backward E for "Yo!"', 'Um E invertido (yo)',
          'Una E invertida (yo)'),
    ]),
    _RowDef('row_ra', 'Katakana R-row (ra–ro)', 'Katakana Fileira R (ra–ro)',
        'Katakana Fila R (ra–ro)', <_BasicKanaDef>[
      _BasicKanaDef('ラ', 'ra', 'A Rocking chair with lid',
          'Um フ com barra em cima (ra)', 'Una フ con barra arriba (ra)'),
      _BasicKanaDef('リ', 'ri', 'Straight Reeds twin of り',
          'Juncos retos de り (ri)', 'Juncos rectos de り (ri)'),
      _BasicKanaDef('ル', 'ru', 'Two tree Roots',
          'Duas Raízes apontando para fora (ru)', 'Dos Raíces (ru)'),
      _BasicKanaDef('レ', 're', 'A sharp Laser check-mark',
          'Um sinal de visto afiado (re)', 'Una marca de verificación (re)'),
      _BasicKanaDef('ロ', 'ro', 'A square Road block',
          'Um quadrado fechado (ro)', 'Un cuadrado cerrado (ro)'),
    ]),
    _RowDef('row_wa', 'Katakana W & N (wa–n)', 'Katakana W e N (wa–n)',
        'Katakana W y N (wa–n)', <_BasicKanaDef>[
      _BasicKanaDef('ワ', 'wa', 'A Wine glass rim without stem',
          'Uma taça aberta sem base (wa)', 'Una copa sin tallo (wa)'),
      _BasicKanaDef('ヲ', 'wo', 'A wave with two flat crests',
          'Duas barras sobre curva (wo)', 'Dos barras sobre curva (wo)'),
      _BasicKanaDef(
          'ン',
          'n',
          'One eye looking UP-right (N)',
          'Um pingo olhando PARA CIMA (n)',
          'Un punto mirando HACIA ARRIBA (n)'),
    ]),
  ];

  static const List<(String, String)> _hiraganaDakuten = <(String, String)>[
    ('が', 'ga'),
    ('ぎ', 'gi'),
    ('ぐ', 'gu'),
    ('げ', 'ge'),
    ('ご', 'go'),
    ('ざ', 'za'),
    ('じ', 'ji'),
    ('ず', 'zu'),
    ('ぜ', 'ze'),
    ('ぞ', 'zo'),
    ('だ', 'da'),
    ('ぢ', 'ji'),
    ('づ', 'zu'),
    ('で', 'de'),
    ('ど', 'do'),
    ('ば', 'ba'),
    ('び', 'bi'),
    ('ぶ', 'bu'),
    ('べ', 'be'),
    ('ぼ', 'bo'),
    ('ぱ', 'pa'),
    ('ぴ', 'pi'),
    ('ぷ', 'pu'),
    ('ぺ', 'pe'),
    ('ぽ', 'po'),
  ];

  static const List<(String, String)> _katakanaDakuten = <(String, String)>[
    ('ガ', 'ga'),
    ('ギ', 'gi'),
    ('グ', 'gu'),
    ('ゲ', 'ge'),
    ('ゴ', 'go'),
    ('ザ', 'za'),
    ('ジ', 'ji'),
    ('ズ', 'zu'),
    ('ゼ', 'ze'),
    ('ゾ', 'zo'),
    ('ダ', 'da'),
    ('ヂ', 'ji'),
    ('ヅ', 'zu'),
    ('デ', 'de'),
    ('ド', 'do'),
    ('バ', 'ba'),
    ('ビ', 'bi'),
    ('ブ', 'bu'),
    ('ベ', 'be'),
    ('ボ', 'bo'),
    ('パ', 'pa'),
    ('ピ', 'pi'),
    ('プ', 'pu'),
    ('ペ', 'pe'),
    ('ポ', 'po'),
  ];

  static const List<(String, String)> _hiraganaYoon = <(String, String)>[
    ('きゃ', 'kya'),
    ('きゅ', 'kyu'),
    ('きょ', 'kyo'),
    ('しゃ', 'sha'),
    ('しゅ', 'shu'),
    ('しょ', 'sho'),
    ('ちゃ', 'cha'),
    ('ちゅ', 'chu'),
    ('ちょ', 'cho'),
    ('にゃ', 'nya'),
    ('にゅ', 'nyu'),
    ('にょ', 'nyo'),
    ('ひゃ', 'hya'),
    ('ひゅ', 'hyu'),
    ('ひょ', 'hyo'),
    ('みゃ', 'mya'),
    ('みゅ', 'myu'),
    ('みょ', 'myo'),
    ('りゃ', 'rya'),
    ('りゅ', 'ryu'),
    ('りょ', 'ryo'),
    ('ぎゃ', 'gya'),
    ('ぎゅ', 'gyu'),
    ('ぎょ', 'gyo'),
    ('じゃ', 'ja'),
    ('じゅ', 'ju'),
    ('じょ', 'jo'),
    ('びゃ', 'bya'),
    ('びゅ', 'byu'),
    ('びょ', 'byo'),
    ('ぴゃ', 'pya'),
    ('ぴゅ', 'pyu'),
    ('ぴょ', 'pyo'),
  ];

  static const List<(String, String)> _katakanaYoon = <(String, String)>[
    ('キャ', 'kya'),
    ('キュ', 'kyu'),
    ('キョ', 'kyo'),
    ('シャ', 'sha'),
    ('シュ', 'shu'),
    ('ショ', 'sho'),
    ('チャ', 'cha'),
    ('チュ', 'chu'),
    ('チョ', 'cho'),
    ('ニャ', 'nya'),
    ('ニュ', 'nyu'),
    ('ニョ', 'nyo'),
    ('ヒャ', 'hya'),
    ('ヒュ', 'hyu'),
    ('ヒョ', 'hyo'),
    ('ミャ', 'mya'),
    ('ミュ', 'myu'),
    ('ミョ', 'myo'),
    ('リャ', 'rya'),
    ('リュ', 'ryu'),
    ('リョ', 'ryo'),
    ('ギャ', 'gya'),
    ('ギュ', 'gyu'),
    ('ギョ', 'gyo'),
    ('ジャ', 'ja'),
    ('ジュ', 'ju'),
    ('ジョ', 'jo'),
    ('ビャ', 'bya'),
    ('ビュ', 'byu'),
    ('ビョ', 'byo'),
    ('ピャ', 'pya'),
    ('ピュ', 'pyu'),
    ('ピョ', 'pyo'),
  ];

  static StudyCatalog build() {
    final items = <StudyItem>[];
    final batches = <StudyBatch>[];
    var order = 1;

    void addBasicRows(String script, List<_RowDef> rows) {
      for (final row in rows) {
        final batchId = 'ja:$script:${row.key}';
        final itemIds = <String>[];
        for (final def in row.chars) {
          final id = 'ja:$script:${def.reading}';
          itemIds.add(id);
          items.add(
            StudyItem(
              id: id,
              language: 'ja',
              script: script,
              category: 'basic',
              symbol: def.symbol,
              reading: def.reading,
              groupId: batchId,
              kanjiVgFile: _svgFileFor(def.symbol),
              mnemonics: <String, String>{
                'en': def.en,
                'pt-BR': def.ptBr,
                'es': def.es,
              },
            ),
          );
        }
        batches.add(
          StudyBatch(
            id: batchId,
            language: 'ja',
            script: script,
            category: 'basic',
            order: order++,
            itemIds: itemIds,
            titles: <String, String>{
              'en': row.enTitle,
              'pt-BR': row.ptTitle,
              'es': row.esTitle,
            },
          ),
        );
      }
    }

    void addDerivedChunks({
      required String script,
      required String category,
      required List<(String, String)> pairs,
      required int chunkSize,
    }) {
      for (var i = 0; i < pairs.length; i += chunkSize) {
        final slice = pairs.sublist(i, (i + chunkSize).clamp(0, pairs.length));
        final chunkIndex = (i ~/ chunkSize) + 1;
        final batchId = 'ja:$script:${category}_$chunkIndex';
        final itemIds = <String>[];
        for (var j = 0; j < slice.length; j++) {
          final (symbol, reading) = slice[j];
          final id = 'ja:$script:$category:${i + j}_$reading';
          itemIds.add(id);
          items.add(
            StudyItem(
              id: id,
              language: 'ja',
              script: script,
              category: category,
              symbol: symbol,
              reading: reading,
              groupId: batchId,
              mnemonics: <String, String>{
                'en': '$symbol reads "$reading"',
                'pt-BR': '$symbol lê-se "$reading"',
                'es': '$symbol se lee "$reading"',
              },
            ),
          );
        }
        batches.add(
          StudyBatch(
            id: batchId,
            language: 'ja',
            script: script,
            category: category,
            order: order++,
            itemIds: itemIds,
            titles: <String, String>{
              'en': '$script $category #$chunkIndex',
              'pt-BR': '$script $category #$chunkIndex',
              'es': '$script $category #$chunkIndex',
            },
          ),
        );
      }
    }

    addBasicRows('hiragana', _hiraganaRows);
    addDerivedChunks(
      script: 'hiragana',
      category: 'dakuten',
      pairs: _hiraganaDakuten,
      chunkSize: 5,
    );
    addDerivedChunks(
      script: 'hiragana',
      category: 'yoon',
      pairs: _hiraganaYoon,
      chunkSize: 3,
    );

    addBasicRows('katakana', _katakanaRows);
    addDerivedChunks(
      script: 'katakana',
      category: 'dakuten',
      pairs: _katakanaDakuten,
      chunkSize: 5,
    );
    addDerivedChunks(
      script: 'katakana',
      category: 'yoon',
      pairs: _katakanaYoon,
      chunkSize: 3,
    );

    final confusablePairs = <ConfusableGroup>[
      ConfusableGroup(
        id: 'ja:confusable:nu_me',
        language: 'ja',
        script: 'hiragana',
        symbols: const <String>['ぬ', 'め'],
        tip: const <String, String>{
          'en': 'ぬ (nu) ends with a noodle loop; め (me) stays open.',
          'pt-BR': 'ぬ (nu) termina com lacinho; め (me) fica aberto.',
          'es': 'ぬ (nu) termina con lazo; め (me) queda abierto.',
        },
      ),
      ConfusableGroup(
        id: 'ja:confusable:wa_re_ne',
        language: 'ja',
        script: 'hiragana',
        symbols: const <String>['わ', 'れ', 'ね'],
        tip: const <String, String>{
          'en': 'わ curves in, れ kicks out, ね curls into a loop.',
          'pt-BR': 'わ fecha para dentro, れ chuta para fora, ね faz lacinho.',
          'es': 'わ cierra hacia dentro, れ patea afuera, ね hace lazo.',
        },
      ),
      ConfusableGroup(
        id: 'ja:confusable:ru_ro',
        language: 'ja',
        script: 'hiragana',
        symbols: const <String>['る', 'ろ'],
        tip: const <String, String>{
          'en': 'る (ru) holds a ruby loop; ろ (ro) has no loop.',
          'pt-BR': 'る (ru) tem lacinho no fim; ろ (ro) não tem.',
          'es': 'る (ru) tiene lazo final; ろ (ro) no tiene.',
        },
      ),
      ConfusableGroup(
        id: 'ja:confusable:shi_tsu',
        language: 'ja',
        script: 'katakana',
        symbols: const <String>['シ', 'ツ'],
        tip: const <String, String>{
          'en':
              'シ (shi) strokes go horizontally upward; ツ (tsu) drops vertically downward.',
          'pt-BR':
              'シ (shi) sobe da esquerda para a direita; ツ (tsu) desce de cima para baixo.',
          'es': 'シ (shi) sube hacia la derecha; ツ (tsu) cae desde arriba.',
        },
      ),
      ConfusableGroup(
        id: 'ja:confusable:so_n',
        language: 'ja',
        script: 'katakana',
        symbols: const <String>['ソ', 'ン'],
        tip: const <String, String>{
          'en':
              'ソ (so) drops from top-right; ン (n) sweeps upward from bottom-left.',
          'pt-BR': 'ソ (so) desce de cima; ン (n) sobe de baixo para cima.',
          'es': 'ソ (so) baja desde arriba; ン (n) sube desde abajo.',
        },
      ),
      ConfusableGroup(
        id: 'ja:confusable:ku_ke_ta',
        language: 'ja',
        script: 'katakana',
        symbols: const <String>['ク', 'ケ', 'タ'],
        tip: const <String, String>{
          'en': 'ク is bare, タ has a crossbar inside, ケ extends right.',
          'pt-BR': 'ク é limpo, タ tem corte interno, ケ abre para a direita.',
          'es': 'ク está limpio, タ tiene barra interna, ケ se abre a la derecha.',
        },
      ),
    ];

    return StudyCatalog(
      items: items,
      batches: batches,
      confusablePairs: confusablePairs,
    );
  }
}
