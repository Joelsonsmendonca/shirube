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
  static Map<String, String> _derivedTitles(
      String script, String category, int n) {
    final name = script == 'hiragana' ? 'Hiragana' : 'Katakana';
    final small = script == 'hiragana' ? 'ゃ ゅ ょ' : 'ャ ュ ョ';
    return category == 'yoon'
        ? <String, String>{
            'en': '$name with small $small, group $n',
            'pt-BR': '$name com $small pequenos, grupo $n',
            'es': '$name con $small pequeñas, grupo $n',
          }
        : <String, String>{
            'en': '$name with ゛ and ゜, group $n',
            'pt-BR': '$name com ゛ e ゜, grupo $n',
            'es': '$name con ゛ y ゜, grupo $n',
          };
  }

  /// が is か plus two ticks one code point later; ぱ is は plus the circle
  /// two code points later, in both hiragana and katakana.
  static Map<String, String> _dakutenRelation(
      String symbol, String reading, Map<String, String> readingOf) {
    final circle = reading.startsWith('p');
    final base = String.fromCharCode(symbol.runes.single - (circle ? 2 : 1));
    final mark = circle ? '゜' : '゛';
    final relation = '$base (${readingOf[base]}) + $mark → $symbol ($reading)';
    final sameAs = switch (reading) {
      'ji' when base == 'ち' || base == 'チ' => 'じ',
      'zu' when base == 'つ' || base == 'ツ' => 'ず',
      _ => null,
    };
    return <String, String>{
      'en': circle
          ? '$relation: the small circle turns h into p.'
          : '$relation: the two ticks make the sound voiced.'
              '${sameAs == null ? '' : ' It sounds just like $sameAs, the usual spelling.'}',
      'pt-BR': circle
          ? '$relation: a bolinha transforma o h em p.'
          : '$relation: as duas risquinhas deixam o som mais forte.'
              '${sameAs == null ? '' : ' Soa igual a $sameAs, que é a forma mais usada.'}',
      'es': circle
          ? '$relation: el circulito convierte la h en p.'
          : '$relation: las dos rayitas hacen el sonido más fuerte.'
              '${sameAs == null ? '' : ' Suena igual que $sameAs, la forma más usada.'}',
    };
  }

  static const Map<String, String> _smallReading = <String, String>{
    'ゃ': 'ya', 'ゅ': 'yu', 'ょ': 'yo', //
    'ャ': 'ya', 'ュ': 'yu', 'ョ': 'yo',
  };

  static Map<String, String> _yoonRelation(
      String symbol, String reading, Map<String, String> readingOf) {
    final [base, small] = symbol.runes.map(String.fromCharCode).toList();
    final relation = '$base (${readingOf[base]}) + $small '
        '(${_smallReading[small]}) → $symbol ($reading)';
    return <String, String>{
      'en': '$relation: the two become a single syllable.',
      'pt-BR': '$relation: os dois viram uma sílaba só.',
      'es': '$relation: los dos forman una sola sílaba.',
    };
  }

  static String _svgFileFor(String symbol) {
    final hex = symbol.runes.single.toRadixString(16).padLeft(5, '0');
    return '$hex.svg';
  }

  static const List<_RowDef> _hiraganaRows = <_RowDef>[
    _RowDef('row_a', 'Vowels (a–o)', 'Vogais (a–o)',
        'Vocales (a–o)', <_BasicKanaDef>[
      _BasicKanaDef(
        'あ',
        'a',
        'Look at the sweeping bottom loop: it hides a cursive lowercase "a" under a cross.',
        'Olhe o laço arredondado embaixo: ele desenha uma letra "a" cursiva escondida sob uma cruz.',
        'Mira el lazo inferior: dibuja una letra "a" cursiva escondida bajo una cruz.',
      ),
      _BasicKanaDef(
        'い',
        'i',
        'Two curved Eels swimming side by side — the "ee" sound of い (i).',
        'Dois risquinhos lado a lado como dois "i" gêmeos (ou duas enguias nadando juntas).',
        'Dos trazos gemelos lado a lado como dos letras "i" (o dos anguilas juntas).',
      ),
      _BasicKanaDef(
        'う',
        'u',
        'A sideways U curving back like someone punched in the belly saying "Ooh!" (u).',
        'A curva de baixo é um "U" deitado levando um toque no topo: "Uu!"',
        'La curva inferior es una "U" acostada con un toque arriba al decir "¡Uu!"',
      ),
      _BasicKanaDef(
        'え',
        'e',
        'An Energetic bird leaning forward with a small crest on top — "eh" (e).',
        'Parece uma garça Elegante (ou o número 2 estilizado) dando um passo para a frente (E).',
        'Parece un ave Exótica (o un número 2 inclinado) dando un paso adelante (E).',
      ),
      _BasicKanaDef(
        'お',
        'o',
        'A golfer swinging a club into a big "O" loop, sending a tiny ball flying right — "Oh!" (o).',
        'Um taco de golfe cruzando um grande laço em "O", com a bolinha voando à direita: "Oh!"',
        'Un palo de golf formando una gran "O" abajo con la pelotita volando a la derecha: "¡Oh!"',
      ),
    ]),
    _RowDef('row_ka', 'K-row (ka–ko)', 'Fileira K (ka–ko)',
        'Fila K (ka–ko)', <_BasicKanaDef>[
      _BasicKanaDef(
        'か',
        'ka',
        'A sharp blade Cutting through a stick with a tiny spark flying off — KA!',
        'Uma lâmina afiada Cortando um galho, soltando uma lasquinha ao lado — som seco de KA!',
        'Una cuchilla Cortando una rama y soltando una chispa al costado — sonido seco KA.',
      ),
      _BasicKanaDef(
        'き',
        'ki',
        'An antique Key with two teeth at the top and a round bow handle below — KI.',
        'Uma chave antiga (Key = KI): dois dentes horizontais em cima e o arco da chave embaixo.',
        'Una llave antigua (Key = KI): dos dientes arriba y el mango curvo abajo.',
      ),
      _BasicKanaDef(
        'く',
        'ku',
        'A wide-open Cuckoo bird beak pointing left — "Koo-koo!" (ku).',
        'O bico aberto de um pássaro Cuco apontando para a esquerda — "Cu-cu!" (KU).',
        'El pico abierto de un pájaro Cuco mirando a la izquierda — "¡Cu-cu!" (KU).',
      ),
      _BasicKanaDef(
        'け',
        'ke',
        'A wooden Keg of sake standing upright with a curved tap on the left — KE.',
        'Um barril de saquê em pé (Keg = KE) com a parede curva na esquerda e a cruz à direita.',
        'Un barril de madera vertical (Keg = KE) con lado curvo a la izquierda y cruz a la derecha.',
      ),
      _BasicKanaDef(
        'こ',
        'ko',
        'Two Koi fish swimming in parallel horizontal arcs, one above the other — KO.',
        'Duas carpas Koi nadando em paralelo, uma em cima e outra embaixo formando um "C" aberto (KO).',
        'Dos peces Koi nadando en paralelo, uno arriba y otro abajo en curvas suaves (KO).',
      ),
    ]),
    _RowDef('row_sa', 'S-row (sa–so)', 'Fileira S (sa–so)',
        'Fila S (sa–so)', <_BasicKanaDef>[
      _BasicKanaDef(
        'さ',
        'sa',
        'Like き (ki) with only one crossbar — a happy smiling face dancing Salsa (sa).',
        'Igual ao き (chave), mas com só um risco: lembra um rosto Sorrindo ao dançar Salsa (SA).',
        'Como き pero con una sola barra: una cara Sonriendo bailando Salsa (SA).',
      ),
      _BasicKanaDef(
        'し',
        'shi',
        'A long fishing hook curving smoothly upward — She catches a fish (shi).',
        'Um grande anzol descendo reto e curvando para cima, pescando um peixe (som suave de SHI).',
        'Un anzuelo largo que baja recto y sube en curva pescando en silencio (SHI).',
      ),
      _BasicKanaDef(
        'す',
        'su',
        'A Swing rope hanging from a bar and looping into a spiral — SU.',
        'Uma corda descendo da barra e fazendo um giro em espiral, como um redemoinho de Suco (SU).',
        'Una cuerda que cae de la barra y forma un rizo como un columpio (SU).',
      ),
      _BasicKanaDef(
        'せ',
        'se',
        'A wide mouth Saying "seh!" with two teeth hanging from the top bar — SE.',
        'Uma boca aberta dizendo "Sê!", com dois traços descendo da linha de cima (SE).',
        'Una boca abierta diciendo "¡Se!" con dos trazos cayendo desde la barra superior (SE).',
      ),
      _BasicKanaDef(
        'そ',
        'so',
        'A single continuous zig-zag Sewing stitch curving gently at the bottom — SO.',
        'Um zigue-zague único de costura (como Z + C) que termina num laço suave embaixo (SO).',
        'Una puntada en zigzag continuo (Z + C) que cierra en curva suave abajo (SO).',
      ),
    ]),
    _RowDef('row_ta', 'T-row (ta–to)', 'Fileira T (ta–to)',
        'Fila T (ta–to)', <_BasicKanaDef>[
      _BasicKanaDef(
        'た',
        'ta',
        'Literally spells the letters "t" on the left and "a" (こ) on the right — TA!',
        'Quase escreve "t" na esquerda e "a" na direita — fácil de bater o olho e ler TA!',
        'Literalmente forma una "t" a la izquierda y una "a" (こ) a la derecha — ¡TA!',
      ),
      _BasicKanaDef(
        'ち',
        'chi',
        'A cheerful number 5 leaping forward — "five" cheerleader shouting CHI!',
        'Parece exatamente um número 5 animado (ou um nariz/queixo de perfil): CHI!',
        'Parece un número 5 saltando hacia adelante con energía: ¡CHI!',
      ),
      _BasicKanaDef(
        'つ',
        'tsu',
        'A massive curling Tsunami wave rolling from left to right — TSU.',
        'Uma onda gigante de Tsunami curvando da esquerda para a direita em um só traço — TSU.',
        'Una ola gigante de Tsunami curvándose de izquierda a derecha en un solo trazo — TSU.',
      ),
      _BasicKanaDef(
        'て',
        'te',
        'A letter T on top that curves right under like a dog Tail (or a hand: Te).',
        'Um traço de Teto em cima que vira um C por baixo, como o perfil de uma mão aberta (Te).',
        'Una barra superior como Techo que gira debajo en forma de C (mano = Te).',
      ),
      _BasicKanaDef(
        'と',
        'to',
        'A curved Toe with a sharp wooden splinter stuck straight into the top — TO.',
        'Um Toco curvado com um espinho cravado bem no topo — ai, TO!',
        'Un Tornillo clavado justo encima de una curva redonda — TO.',
      ),
    ]),
    _RowDef('row_na', 'N-row (na–no)', 'Fileira N (na–no)',
        'Fila N (na–no)', <_BasicKanaDef>[
      _BasicKanaDef(
        'な',
        'na',
        'A small cross on the left beside a ribbon tied in a loop Knot — NA.',
        'Uma cruz à esquerda e um lacinho amarrado em Nó à direita — NA.',
        'Una pequeña cruz a la izquierda junto a un Nudo de lazo a la derecha — NA.',
      ),
      _BasicKanaDef(
        'に',
        'ni',
        'A vertical leg standing next to the two strokes of こ (a bent Knee) — NI.',
        'Uma perna reta à esquerda ao lado de dois tracinhos de joelho dobrado (Knee = NI).',
        'Una pierna recta a la izquierda junto a dos líneas horizontales como rodilla (NI).',
      ),
      _BasicKanaDef(
        'ぬ',
        'nu',
        'Tangled Noodles held by chopsticks with a little loop tail at the bottom right — NU.',
        'Fios de macarrão (Noodles) cruzados com um lacinho fechado no canto inferior direito — NU.',
        'Fideos (Noodles) enredados que terminan con un pequeño lazo abajo a la derecha — NU.',
      ),
      _BasicKanaDef(
        'ね',
        'ne',
        'A cat (Neko) curling its tail into a loop beside a vertical scratching post — NE.',
        'Um gato (Neko) subindo num poste vertical e enrolando o rabo num lacinho — NE.',
        'Un gato (Neko) junto a un poste vertical con la cola enrollada en lazo — NE.',
      ),
      _BasicKanaDef(
        'の',
        'no',
        'A round circular "No entry" street sign drawn in one smooth spiral — NO.',
        'Uma placa redonda de "NO" (proibido) desenhada numa espiral contínua — NO.',
        'Una señal circular de "NO" (prohibido) trazada en una sola espiral — NO.',
      ),
    ]),
    _RowDef('row_ha', 'H-row (ha–ho)', 'Fileira H (ha–ho)',
        'Fila H (ha–ho)', <_BasicKanaDef>[
      _BasicKanaDef(
        'は',
        'ha',
        'A tall letter H with a playful loop at the bottom right laughing "Ha!"',
        'Forma uma letra H com um lacinho alegre na base à direita rindo "Ha!"',
        'Dibuja una letra H con un lazo alegre abajo a la derecha riendo "¡Ha!"',
      ),
      _BasicKanaDef(
        'ひ',
        'hi',
        'A wide open grinning mouth laughing "Hee-hee!" in one continuous stroke — HI.',
        'Um sorrisão bem aberto dando risada "Hi-hi!" em um único traço — HI.',
        'Una gran sonrisa abierta riéndose "¡Ji-ji!" en un solo trazo — HI.',
      ),
      _BasicKanaDef(
        'ふ',
        'fu',
        'Mount Fuji peaking in the center with two drifting clouds flanking its slopes — FU.',
        'O pico do Monte Fuji no centro com duas nuvens soprando vento dos lados — FU.',
        'La cima del Monte Fuji en el centro con dos nubes a los costados — FU.',
      ),
      _BasicKanaDef(
        'へ',
        'he',
        'A sharp mountain peak pointing up to Heaven in one clean stroke — HE.',
        'Um chapéu pontudo (ou montanha íngreme) subindo e descendo num só traço — HE.',
        'Un pico de montaña apuntando al cielo en un solo trazo limpio — HE.',
      ),
      _BasicKanaDef(
        'ほ',
        'ho',
        'Just like は (ha), wearing an extra top Hat crossbar — "Ho-ho!"',
        'Igual ao は (ha), mas com um chapéu duplo em cima (dois traços horizontais) — "Ho-ho!"',
        'Igual que は (ha), pero con un techo extra arriba (dos barras horizontales) — "¡Ho-ho!"',
      ),
    ]),
    _RowDef('row_ma', 'M-row (ma–mo)', 'Fileira M (ma–mo)',
        'Fila M (ma–mo)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ま',
        'ma',
        'A tall ship Mast with two yardarms and a knotted rope loop at the bottom — MA.',
        'Um Mastro de navio com duas traves horizontais e uma corda em laço na base — MA.',
        'Un Mástil de barco con dos barras horizontales y un lazo de cuerda abajo — MA.',
      ),
      _BasicKanaDef(
        'み',
        'mi',
        'Looks just like a cursive number 21 — "Who just turned 21? Me!" (MI).',
        'Parece o número 21 cursivo (um 2 com laço + um 1 cortando) — "Quem fez 21? Mi!"',
        'Parece el número 21 en cursiva (un 2 con lazo y un 1 cruzado) — MI.',
      ),
      _BasicKanaDef(
        'む',
        'mu',
        'A cow snout curving around with a little tail sticking out saying "Moo!" (MU).',
        'O focinho redondo de uma vaca com um chifrinho ao lado dizendo "Muuu!" (MU).',
        'El hocico curvo de una vaca con un cuerno al lado diciendo "¡Muuu!" (MU).',
      ),
      _BasicKanaDef(
        'め',
        'me',
        'An oval Eye (Me in Japanese) — looks like ぬ without the final noodle loop.',
        'Um olho arredondado (Me = olho em japonês): parece ぬ, mas termina aberto sem lacinho.',
        'Un ojo ovalado (Me = ojo en japonés): parece ぬ, pero abierto sin lazo final.',
      ),
      _BasicKanaDef(
        'も',
        'mo',
        'A curved fish hook (し) crossed twice to catch More worms — MO.',
        'Um anzol (し) com duas iscas atravessadas para pescar Muito mais — MO.',
        'Un anzuelo (し) con dos barras cruzadas para atrapar Más peces — MO.',
      ),
    ]),
    _RowDef('row_ya', 'Y-row (ya–yo)', 'Fileira Y (ya–yo)',
        'Fila Y (ya–yo)', <_BasicKanaDef>[
      _BasicKanaDef(
        'や',
        'ya',
        'A horned Yak head in profile with two little ears/horns on top — YA.',
        'A cabeça de um Iaque (Yak) de perfil com a curva do focinho e dois chifrinhos — YA.',
        'La cabeza de un Yak de perfil con curva frontal y dos pequeños cuernos — YA.',
      ),
      _BasicKanaDef(
        'ゆ',
        'yu',
        'A graceful tropical fish swimming inside a circle with one vertical fin — YU.',
        'Um peixe estiloso desenhado num só traço redondo com uma barbatana vertical — YU.',
        'Un pez tropical dibujado en un círculo con una aleta vertical al centro — YU.',
      ),
      _BasicKanaDef(
        'よ',
        'yo',
        'A Yo-yo hanging straight down on a string from a finger, looping at the bottom — YO.',
        'Um Ioiô pendurado num fio reto com a rodinha girando no laço de baixo — YO.',
        'Un Yo-yo colgando de un hilo vertical con el aro girando abajo — YO.',
      ),
    ]),
    _RowDef('row_ra', 'R-row (ra–ro)', 'Fileira R (ra–ro)',
        'Fila R (ra–ro)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ら',
        'ra',
        'A sitting Rabbit with a tiny ear floating at the top and a round back — RA.',
        'Um coelho (Rabbit) sentado de lado: orelhinha solta em cima e costas redondas — RA.',
        'Un conejo (Rabbit) sentado de perfil: orejita arriba y espalda redonda — RA.',
      ),
      _BasicKanaDef(
        'り',
        'ri',
        'Two tall Reeds growing upright along a River bank, right stroke longer — RI.',
        'Dois juncos crescendo na beira de um Rio, com o traço da direita mais longo — RI.',
        'Dos juncos altos junto a la orilla de un Río, con el trazo derecho más largo — RI.',
      ),
      _BasicKanaDef(
        'る',
        'ru',
        'A number 3 holding a round Ruby gem curled inside its bottom tail — RU.',
        'Um número 3 segurando um Rubi (lacinho fechado) na ponta de baixo — RU.',
        'Un número 3 sosteniendo un Rubí (lazo cerrado) en su punta inferior — RU.',
      ),
      _BasicKanaDef(
        'れ',
        're',
        'A vertical pole with a runner kicking a leg outward to the right — Reaching (RE).',
        'Um poste reto à esquerda com uma perna chutando aberto para fora à direita — RE.',
        'Un poste vertical con una pierna pateando hacia afuera a la derecha — RE.',
      ),
      _BasicKanaDef(
        'ろ',
        'ro',
        'A plain number 3 curving down an open Road — like る, but with no ruby loop (RO).',
        'Um número 3 seguindo uma Rota aberta: igual ao る, mas sem o lacinho no final — RO.',
        'Un número 3 siguiendo una Ruta abierta: igual que る, pero sin lazo final — RO.',
      ),
    ]),
    _RowDef('row_wa', 'W & N (wa–n)', 'W e N (wa–n)',
        'W y N (wa–n)', <_BasicKanaDef>[
      _BasicKanaDef(
        'わ',
        'wa',
        'A white swan curling its neck smoothly inward beside a vertical post — WA.',
        'Um cisne (ou barriguinha redonda) fechando suavemente para dentro ao lado do poste — WA.',
        'Un cisne curvo cerrando suavemente hacia adentro junto al poste vertical — WA.',
      ),
      _BasicKanaDef(
        'を',
        'wo',
        'A stick figure balancing on a rolling wave shouting "Whoa!" (pronounced "o").',
        'Um surfista equilibrado sobre a curva de uma onda gritando "Uou!" (lido como "o").',
        'Un surfista equilibrado sobre la curva de una ola gritando "¡Whoa!" (se lee "o").',
      ),
      _BasicKanaDef(
        'ん',
        'n',
        'Looks just like a handwritten cursive lowercase letter "n" — N.',
        'É literalmente uma letra "n" cursiva feita à mão — impossível esquecer: N.',
        'Es literalmente una letra "n" manuscrita en cursiva — imposible olvidarla: N.',
      ),
    ]),
  ];

  static const List<_RowDef> _katakanaRows = <_RowDef>[
    _RowDef('row_a', 'Katakana Vowels (a–o)', 'Katakana Vogais (a–o)',
        'Katakana Vocales (a–o)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ア',
        'a',
        'A sharp triangular Axe blade chopping downward — A.',
        'A lâmina afiada de um machado (Axe) com cabo curvado — A.',
        'La hoja afilada de un hacha (Axe) con mango curvo hacia abajo — A.',
      ),
      _BasicKanaDef(
        'イ',
        'i',
        'An artist Easel standing on two slanted legs — "ee" (I).',
        'Um cavalete de pintura (Easel) apoiado em duas pernas retas — I.',
        'Un caballete de pintor inclinado sobre dos patas rectas — I.',
      ),
      _BasicKanaDef(
        'ウ',
        'u',
        'The crisp, angular twin of hiragana う with a pointed roof on top — U.',
        'A versão reta e geométrica do hiragana う, com um teto pontudo em cima — U.',
        'La versión geométrica y recta del hiragana う con techo puntiagudo — U.',
      ),
      _BasicKanaDef(
        'エ',
        'e',
        'A sturdy steel I-beam supporting an Elevator shaft — E.',
        'Uma viga de ferro em forma de "I" de Elevador — E.',
        'Una viga metálica en forma de "I" de Elevador — E.',
      ),
      _BasicKanaDef(
        'オ',
        'o',
        'An Opera dancer leaping with arms outstretched and one leg kicked left — O.',
        'Um bailarino de Ópera de braços abertos chutando a perna para a esquerda — O.',
        'Un bailarín de Ópera con brazos abiertos y una pierna pateando a la izquierda — O.',
      ),
    ]),
    _RowDef('row_ka', 'Katakana K-row (ka–ko)', 'Katakana Fileira K (ka–ko)',
        'Katakana Fila K (ka–ko)', <_BasicKanaDef>[
      _BasicKanaDef(
        'カ',
        'ka',
        'Sharp angular twin of hiragana か without the extra flying drop — KA.',
        'Gêmeo reto do hiragana か, sem o pontinho solto do lado — KA.',
        'Gemelo angular del hiragana か, sin la chispa lateral — KA.',
      ),
      _BasicKanaDef(
        'キ',
        'ki',
        'The upper skeleton of the hiragana Key き (two bars crossed by a shaft) — KI.',
        'A metade de cima da chave き (Key): duas traves cortadas pelo eixo — KI.',
        'La mitad superior de la llave き (Key): dos barras cruzadas por un eje — KI.',
      ),
      _BasicKanaDef(
        'ク',
        'ku',
        'A sharp hawk beak or chef hat angled cleanly to the left — KU.',
        'Um bico afiado de falcão (ou chapéu de Cuco) inclinado para a esquerda — KU.',
        'Un pico afilado de halcón inclinado hacia la izquierda — KU.',
      ),
      _BasicKanaDef(
        'ケ',
        'ke',
        'Literally resembles a stylized capital letter K leaning slightly — KE.',
        'Lembra uma letra K estilizada e aberta para a direita — KE.',
        'Parece una letra K estilizada y abierta hacia la derecha — KE.',
      ),
      _BasicKanaDef(
        'コ',
        'ko',
        'Two crisp right-angle Corners forming an open square bracket — KO.',
        'Dois Cantos retos formando um colchete aberto para a esquerda — KO.',
        'Dos esquinas rectas (Corners) formando un corchete abierto — KO.',
      ),
    ]),
    _RowDef('row_sa', 'Katakana S-row (sa–so)', 'Katakana Fileira S (sa–so)',
        'Katakana Fila S (sa–so)', <_BasicKanaDef>[
      _BasicKanaDef(
        'サ',
        'sa',
        'Two wooden stakes holding up a horizontal rail like a Saddle rack — SA.',
        'Duas estacas cruzando uma barra horizontal como uma cerca — SA.',
        'Dos postes verticales cruzando una barra horizontal como una cerca — SA.',
      ),
      _BasicKanaDef(
        'シ',
        'shi',
        'A smiling face looking UP-right: two flat dashes on the left, stroke sweeps UP — SHI.',
        'Rosto sorrindo olhando PARA CIMA: dois tracinhos deitados e curva subindo — SHI.',
        'Cara sonriendo mirando HACIA ARRIBA: dos guiones y trazo que sube — SHI.',
      ),
      _BasicKanaDef(
        'ス',
        'su',
        'A Skier racing downhill with two skis trailing behind — SU.',
        'Um esquiador descendo a montanha com a perna esticada atrás — SU.',
        'Un esquiador bajando la pendiente con el esquí extendido atrás — SU.',
      ),
      _BasicKanaDef(
        'セ',
        'se',
        'Sharp, minimalist twin of hiragana せ with just two crisp strokes — SE.',
        'Versão limpa e angular do hiragana せ em apenas dois traços — SE.',
        'Versión angular y limpia del hiragana せ en solo dos trazos — SE.',
      ),
      _BasicKanaDef(
        'ソ',
        'so',
        'One vertical drop and a long stroke falling DOWN-left (like a needle Sewing) — SO.',
        'Um pingo em pé e um traço descendo reto de cima para baixo — SO.',
        'Una gota vertical y un trazo largo bajando desde arriba — SO.',
      ),
    ]),
    _RowDef('row_ta', 'Katakana T-row (ta–to)', 'Katakana Fileira T (ta–to)',
        'Katakana Fila T (ta–to)', <_BasicKanaDef>[
      _BasicKanaDef(
        'タ',
        'ta',
        'Looks like ク wearing a small cross Tag inside the curve — TA.',
        'Igual ao ク, mas com um risquinho cortando por dentro como uma etiqueta (Tag) — TA.',
        'Igual que ク, pero con una pequeña barra interna como etiqueta (Tag) — TA.',
      ),
      _BasicKanaDef(
        'チ',
        'chi',
        'A Cheerleader standing under a slanted roof doing a sweeping kick — CHI.',
        'Um teto inclinado com uma barra no meio e a perna curvando para a esquerda — CHI.',
        'Un techo inclinado con barra central y pierna curva hacia la izquierda — CHI.',
      ),
      _BasicKanaDef(
        'ツ',
        'tsu',
        'Two upright drops looking DOWN-left as a big wave crashes down — TSU.',
        'Dois pingos em pé em cima e o traço descendo de cima para baixo — TSU.',
        'Dos gotas verticales arriba y el trazo cayendo desde arriba — TSU.',
      ),
      _BasicKanaDef(
        'テ',
        'te',
        'A tall Telephone pole with two crossbars at the top — TE.',
        'Um poste de Telefone com duas traves paralelas no topo — TE.',
        'Un poste de Teléfono con dos barras horizontales arriba — TE.',
      ),
      _BasicKanaDef(
        'ト',
        'to',
        'A straight Totem pole with one branch jutting out to the right — TO.',
        'Um Totem reto em pé com um único galho saindo para a direita — TO.',
        'Un Tótem vertical con una sola rama saliendo a la derecha — TO.',
      ),
    ]),
    _RowDef('row_na', 'Katakana N-row (na–no)', 'Katakana Fileira N (na–no)',
        'Katakana Fila N (na–no)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ナ',
        'na',
        'A slender cross curving softly left at the bottom (like the left side of な) — NA.',
        'Uma cruz elegante com a perna curvada à esquerda (igual ao começo de な) — NA.',
        'Una cruz estilizada con la base curva a la izquierda (como el inicio de な) — NA.',
      ),
      _BasicKanaDef(
        'ニ',
        'ni',
        'Two simple parallel horizontal bars — literally the kanji for two (Ni).',
        'Duas barras horizontais paralelas — exatamente o kanji do número dois (NI).',
        'Dos barras horizontales paralelas — literalmente el kanji del número dos (NI).',
      ),
      _BasicKanaDef(
        'ヌ',
        'nu',
        'Chopsticks crossing cleanly over a curved bowl of Noodles — NU.',
        'Dois hashis cruzando uma curva de macarrão (Noodles) — NU.',
        'Palillos cruzándose sobre una curva de fideos (Noodles) — NU.',
      ),
      _BasicKanaDef(
        'ネ',
        'ne',
        'A bird Nest resting on top of a tall tree branch — NE.',
        'Um Ninho apoiado no alto de um galho de árvore — NE.',
        'Un Nido apoyado sobre una rama alta de árbol — NE.',
      ),
      _BasicKanaDef(
        'ノ',
        'no',
        'Just the clean diagonal slash from inside a "No" sign — NO.',
        'Apenas o risco diagonal cortando a placa de "NO" (proibido) — NO.',
        'Solo la barra diagonal que cruza una señal de "NO" — NO.',
      ),
    ]),
    _RowDef('row_ha', 'Katakana H-row (ha–ho)', 'Katakana Fileira H (ha–ho)',
        'Katakana Fila H (ha–ho)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ハ',
        'ha',
        'Two diverging strokes forming a peaked roof or conical Hat (kanji 8) — HA.',
        'Dois traços abertos formando um telhado ou chapéu japonês (kanji 8) — HA.',
        'Dos trazos abiertos formando un tejado o sombrero cónico (kanji 8) — HA.',
      ),
      _BasicKanaDef(
        'ヒ',
        'hi',
        'A high-Heel shoe viewed in profile with a crossbar across the ankle — HI.',
        'Um salto alto (Heel) de perfil em L com um risco na lateral — HI.',
        'Un tacón (Heel) de perfil en L con una barra lateral — HI.',
      ),
      _BasicKanaDef(
        'フ',
        'fu',
        'One crisp angled corner like the edge of a Hood or Mt. Fuji slope — FU.',
        'Um canto reto que desce em curva como a encosta do Monte Fuji — FU.',
        'Una esquina recta que cae en curva como la ladera del Monte Fuji — FU.',
      ),
      _BasicKanaDef(
        'ヘ',
        'he',
        'Identical mountain peak shape to hiragana へ pointing to Heaven — HE.',
        'Exatamente a mesma montanha pontuda do hiragana へ — HE.',
        'Exactamente el mismo pico de montaña que el hiragana へ — HE.',
      ),
      _BasicKanaDef(
        'ホ',
        'ho',
        'A tall Holy cross glowing with two small sparks underneath — HO.',
        'Uma cruz alta com dois pontinhos brilhando nos cantos de baixo — HO.',
        'Una cruz vertical con dos destellos pequeños en la base — HO.',
      ),
    ]),
    _RowDef('row_ma', 'Katakana M-row (ma–mo)', 'Katakana Fileira M (ma–mo)',
        'Katakana Fila M (ma–mo)', <_BasicKanaDef>[
      _BasicKanaDef(
        'マ',
        'ma',
        'A graceful Manta ray wing gliding diagonally down to a point — MA.',
        'A asa triangular de uma arraia Manta apontando para baixo — MA.',
        'El ala angular de una Mantarraya apuntando hacia abajo — MA.',
      ),
      _BasicKanaDef(
        'ミ',
        'mi',
        'Three stacked diagonal Missile streaks flying across the sky — MI.',
        'Três riscos paralelos descendo em escadinha como marcas de garra — MI.',
        'Tres trazos diagonales paralelos en escalera — MI.',
      ),
      _BasicKanaDef(
        'ム',
        'mu',
        'An angled cow snout shaped like a sharp triangle saying "Moo!" — MU.',
        'Um triângulo aberto como o focinho geométrico de uma vaca ("Mu!") — MU.',
        'Un triángulo abierto como el hocico geométrico de una vaca ("¡Mu!") — MU.',
      ),
      _BasicKanaDef(
        'メ',
        'me',
        'A clean diagonal X slash across an eye (Me = eye) — ME.',
        'Um corte em X bem limpo (lembre de Me = olho com cicatriz) — ME.',
        'Un corte diagonal en X limpio sobre un ojo (Me = ojo) — ME.',
      ),
      _BasicKanaDef(
        'モ',
        'mo',
        'Angular twin of hiragana も with two horizontal bars on an L hook — MO.',
        'Gêmeo geométrico do hiragana も: duas barras horizontais cruzando o gancho — MO.',
        'Gemelo angular del hiragana も: dos barras horizontales sobre el gancho — MO.',
      ),
    ]),
    _RowDef('row_ya', 'Katakana Y-row (ya–yo)', 'Katakana Fileira Y (ya–yo)',
        'Katakana Fila Y (ya–yo)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ヤ',
        'ya',
        'Sharp angular twin of hiragana や in just two clean strokes — YA.',
        'Versão reta e simplificada do hiragana や em apenas dois traços — YA.',
        'Versión recta y simplificada del hiragana や en solo dos trazos — YA.',
      ),
      _BasicKanaDef(
        'ユ',
        'yu',
        'A U-boat periscope poking up from a flat ocean horizon — YU.',
        'Um periscópio quadrado emergindo sobre a linha reta do mar — YU.',
        'Un periscopio cuadrado saliendo sobre la línea horizontal del mar — YU.',
      ),
      _BasicKanaDef(
        'ヨ',
        'yo',
        'A crisp backward capital letter E shouting "Yo!" — YO.',
        'Uma letra "E" maiúscula virada ao contrário chamando "Yo!" — YO.',
        'Una letra "E" mayúscula al revés gritando "¡Yo!" — YO.',
      ),
    ]),
    _RowDef('row_ra', 'Katakana R-row (ra–ro)', 'Katakana Fileira R (ra–ro)',
        'Katakana Fila R (ra–ro)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ラ',
        'ra',
        'A flat lid hovering right above the curve of フ like a Ramen bowl — RA.',
        'Uma tampa reta em cima do フ, como uma tigela fechada de Ramen — RA.',
        'Una tapa recta sobre la curva de フ como un tazón de Ramen — RA.',
      ),
      _BasicKanaDef(
        'リ',
        'ri',
        'Straight twin of hiragana り — two upright River reeds — RI.',
        'Gêmeo reto do hiragana り: dois juncos na beira do Rio — RI.',
        'Gemelo recto del hiragana り: dos juncos verticales junto al Río — RI.',
      ),
      _BasicKanaDef(
        'ル',
        'ru',
        'Two curving tree Roots spreading left and right — RU.',
        'Duas Raízes fortes se abrindo uma para a esquerda e outra para a direita — RU.',
        'Dos Raíces firmes abriéndose hacia la izquierda y la derecha — RU.',
      ),
      _BasicKanaDef(
        'レ',
        're',
        'A crisp upward check-mark sweeping to the right like a Laser beam — RE.',
        'Um sinal de visto (check) subindo afiado para a direita — RE.',
        'Una marca de visto afilada subiendo hacia la derecha — RE.',
      ),
      _BasicKanaDef(
        'ロ',
        'ro',
        'A closed square box marking a city Road block (also the kanji for mouth) — RO.',
        'Um quadrado fechado como um quarteirão de Rota (também o kanji de boca) — RO.',
        'Un cuadrado cerrado como una manzana de Ruta (también el kanji de boca) — RO.',
      ),
    ]),
    _RowDef('row_wa', 'Katakana W & N (wa–n)', 'Katakana W e N (wa–n)',
        'Katakana W y N (wa–n)', <_BasicKanaDef>[
      _BasicKanaDef(
        'ワ',
        'wa',
        'A wide Wine glass rim curving down without a stem — WA.',
        'A borda aberta de uma taça curvando para baixo sem base — WA.',
        'El borde abierto de una copa curvándose abajo sin base — WA.',
      ),
      _BasicKanaDef(
        'ヲ',
        'wo',
        'Two horizontal wave crests stacked above a sweeping curve — WO.',
        'Duas linhas retas de onda empilhadas sobre uma curva — WO (lido "o").',
        'Dos líneas rectas de ola sobre una curva descendente — WO (se lee "o").',
      ),
      _BasicKanaDef(
        'ン',
        'n',
        'One flat dash on the left and a long stroke sweeping UP-right — N.',
        'Um tracinho deitado à esquerda e o traço principal subindo de baixo para cima — N.',
        'Un guión horizontal a la izquierda y el trazo largo subiendo hacia arriba — N.',
      ),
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

    final readingOf = <String, String>{
      for (final row in <_RowDef>[..._hiraganaRows, ..._katakanaRows])
        for (final def in row.chars) def.symbol: def.reading,
      for (final (symbol, reading) in <(String, String)>[
        ..._hiraganaDakuten,
        ..._katakanaDakuten,
      ])
        symbol: reading,
    };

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
          final glyphs = symbol.runes.map(String.fromCharCode).toList();
          items.add(
            StudyItem(
              id: id,
              language: 'ja',
              script: script,
              category: category,
              symbol: symbol,
              reading: reading,
              groupId: batchId,
              kanjiVgFile: _svgFileFor(glyphs.first),
              kanjiVgSmallFile:
                  glyphs.length > 1 ? _svgFileFor(glyphs.last) : null,
              mnemonics: category == 'yoon'
                  ? _yoonRelation(symbol, reading, readingOf)
                  : _dakutenRelation(symbol, reading, readingOf),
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
            titles: _derivedTitles(script, category, chunkIndex),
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
