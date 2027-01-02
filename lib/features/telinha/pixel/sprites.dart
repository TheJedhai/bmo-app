// Sprites da Home Pixel, copiados do quadro "App na telinha" (versão Pixel).
// Cada letra é uma cor de [kScenePalette] (telinha_colors.dart); `.` é vazio.
// O sufixo B é o botão fechado: hábito ainda não feito hoje. Nada murcha.
// O sufixo M é a flor meio aberta: hábito de várias vezes, já começado.

const kFlores = <String, List<String>>{
  'tulipa': ['..o...o..', '..oo.oo..', '..ooooo..', '..opooo..', '..opooo..', '..ooooo..', '...ooo...', '....g....', '....g....', '.d..g....', '.dd.g..d.', '..ddg.dd.', '...dgdd..', '....g....', '....g....'],
  'tulipaB': ['.........', '.........', '.........', '....o....', '...ooo...', '...ooo...', '...ggg...', '....g....', '....g....', '.d..g....', '.dd.g..d.', '..ddg.dd.', '...dgdd..', '....g....', '....g....'],
  'sol': ['....yyy....', '.yy.yyy.yy.', '.yyyoooyyy.', '..yoooooy..', 'yyyokokoyyy', 'yyyoooooyyy', '..yokkkoy..', '.yyyoooyyy.', '.yy.yyy.yy.', '....yyy....', '.....g.....', '.....g.....', '.dd..g.....', '..dddg..dd.', '.....gddd..', '.....g.....', '.....g.....', '.....g.....'],
  'solB': ['...........', '...........', '...........', '.....y.....', '....yyy....', '....yyy....', '...gyyyg...', '...ggggg...', '....ggg....', '.....g.....', '.....g.....', '.....g.....', '.dd..g.....', '..dddg..dd.', '.....gddd..', '.....g.....', '.....g.....', '.....g.....'],
  'pom': ['..vvvvv..', '.vvbvvbv.', 'vvvvbvvvv', 'vbvvvvvbv', 'vvvbvbvvv', 'vbvvvvvbv', '.vvbvbvv.', '..vvvvv..', '....g....', '....g..d.', '.d..g.dd.', '.dd.gdd..', '..ddg....', '....g....', '....g....'],
  'pomB': ['.........', '.........', '.........', '....v....', '...vvv...', '...vbv...', '...gvg...', '....g....', '....g....', '....g..d.', '.d..g.dd.', '.dd.gdd..', '..ddg....', '....g....', '....g....'],
  'cacto': ['...p.p...', '..ppypp..', '...ppp...', '...ggg...', '...ggd...', '.g.gwd...', '.g.ggd.g.', '.g.ggd.g.', '.gggwdgg.', '...ggd...', '...ggd...', '..ooooo..', '..ooooo..', '...kkk...'],
  'tulipaM': ['.........', '.........', '...o.o...', '...ooo...', '..oopoo..', '..oopoo..', '...ooo...', '....g....', '....g....', '.d..g....', '.dd.g..d.', '..ddg.dd.', '...dgdd..', '....g....', '....g....'],
  'solM': ['...........', '...........', '.....y.....', '...yyyyy...', '...yoooy...', '..yyokoyy..', '...yoooy...', '...yyyyy...', '.....y.....', '.....g.....', '.....g.....', '.....g.....', '.dd..g.....', '..dddg..dd.', '.....gddd..', '.....g.....', '.....g.....', '.....g.....'],
  'pomM': ['.........', '.........', '...vvv...', '..vvbvv..', '..vbvvv..', '..vvvbv..', '...vvv...', '....g....', '....g....', '....g..d.', '.d..g.dd.', '.dd.gdd..', '..ddg....', '....g....', '....g....'],
  'cactoM': ['.........', '...ppp...', '...pyp...', '...ggg...', '...ggd...', '.g.gwd...', '.g.ggd.g.', '.g.ggd.g.', '.gggwdgg.', '...ggd...', '...ggd...', '..ooooo..', '..ooooo..', '...kkk...'],
  'cactoB': ['.........', '.........', '....p....', '...ggg...', '...ggd...', '.g.gwd...', '.g.ggd.g.', '.g.ggd.g.', '.gggwdgg.', '...ggd...', '...ggd...', '..ooooo..', '..ooooo..', '...kkk...'],
};

/// Ordem das plantas no jardim: o 1º hábito vira tulipa, o 2º girassol...
const kOrdemFlores = ['tulipa', 'sol', 'pom', 'cacto'];

const kBichos = <String, List<String>>{
  'gato': ['c.....c....', 'cc...cc....', 'ccccccc....', 'cxcccxc....', 'cccpccc..c.', '.ccccc....c', '.cccccc...c', '.ccccccc..c', '.cccccccc.c', '.ccccccccc.', '.cc.cc.cc..'],
  'cao1': ['..ttttt....', '.kttttttk..', 'kkttttttkk.', 'kktxttxtkk.', 'kkttttttkk.', '.kttxxttk..', '..twwwwt..t', '..tttttt.tt', '..twwwttttt', '..twwwtttt.', '..twwwtttt.', '..tt.tt.tt.'],
  'cao2': ['..kkkkk....', '.wkkwwkkw..', 'wwkkwwkkww.', 'wwkxwwxkww.', 'wwkwwwwkww.', '.wwwxxwww..', '..wwwwww..k', '..kwwwkk.kk', '..kwwwkkkkk', '..kwwwkkkk.', '..kwwwkkkk.', '..kk.kk.kk.'],
};

const kBochecha = ['.ppppp.', 'ppppppp', 'ppppppp', '.ppppp.'];

// Só no computador: casinha, lua, florzinhas e os lugares do jardim.
const kCasa = ['.............kkk........', '..........oooookk.......', '........ooooooooo.......', '......ooooooooooooo.....', '....ooooooooooooooooo...', '..ooooooooooooooooooooo.', 'ooooooooooooooooooooooo.', '..tttttttttttttttttttt..', '..tttttttttttttttttttt..', '..ttjjjjjtttttkkkkkttt..', '..ttjjjjjttttkkkkkkktt..', '..ttjjjjjttttkkkkkkktt..', '..ttttttttttkkkkkkkktt..', '..ttttttttttttkkkkkktt..', '..tttttttttttkkkkkyktt..', '..tttttttttttkkkkkkktt..', '..tttttttttttkkkkkkktt..'];
const kLua = ['..wwww..', '.wwwwww.', 'wwww....', 'www.....', 'www.....', 'wwww....', '.wwwwww.', '..wwww..'];
const kMini = [
  ['.p.', 'pyp', '.p.', '.g.', '.g.'],
  ['.b.', 'bwb', '.b.', '.g.', '.g.'],
  ['.w.', 'wyw', '.w.', '.g.', '.g.'],
  ['y.y', '.y.', '.g.', '.g.'],
];
/// Caixa de correio com a bandeirinha abaixada (nenhuma notícia para ler).
const kCorreioBaixo = ['..............', '..yyyyyyy.....', '.yyyyyyyyy....', 'yyyyyyyyyyy...', 'yywwwwwyyyyooo', 'yywxxxwyyyy.oo', 'yywwwwwyyyy...', 'yyyyyyyyyyy...', 'kkkkkkkkkkk...', '....kkk.......', '....kkk.......', '....kkk.......', '....kkk.......'];
const kSol = ['....y....', '.y..y..y.', '..yyyyy..', '..yyyyy..', 'yyyyyyyyy', '..yyyyy..', '..yyyyy..', '.y..y..y.', '....y....'];
const kNuvem = ['...wwww...', '.wwwwwwww.', 'wwwwwwwwww'];
const kCorreio = ['............oo', '..yyyyyyy...oo', '.yyyyyyyyy..o.', 'yyyyyyyyyyy.o.', 'yywwwwwyyyyoo.', 'yywxxxwyyyy...', 'yywwwwwyyyy...', 'yyyyyyyyyyy...', 'kkkkkkkkkkk...', '....kkk.......', '....kkk.......', '....kkk.......', '....kkk.......'];
const kCavalete = ['.......k.......', '.kkkkkkkkkkkkk.', '.kbbbbbbbbbbbk.', '.kbbbbbbbyybbk.', '.kbbbbbbbyybbk.', '.kbbbgbbbbbbbk.', '.kbbgggbbbgbbk.', '.kbgggggbgggbk.', '.kgggggggggggk.', '.kkkkkkkkkkkkk.', '....k..k..k....', '...k...k...k...', '..k....k....k..'];
const kComputador = ['.vvvvvvvvvvvvv.', 'vvvvvvvvvvvvvvv', 'vvxxxxxxxxxxxvv', 'vvxgxxxxxxxxxvv', 'vvxxgxxxxxxxxvv', 'vvxgxxgggxxxxvv', 'vvxxxxxxxxxxxvv', 'vvvvvvvvvvvvvvv', '.vvvvvvvvvvvvv.', '.....mmmmm.....', '..ccccccccccc..', '.cccccccccccccc'];
/// Caixa com um mais: o lugar Mais do iPhone, que abre Galeria e Caderno.
const kMais = ['..rrrrrrrrrr..', '.rvvvvvvvvvvr.', 'rvvvvvwwvvvvvr', 'rvvvvvwwvvvvvr', 'rvvvvvwwvvvvvr', 'rvvwwwwwwwwvvr', 'rvvwwwwwwwwvvr', 'rvvvvvwwvvvvvr', 'rvvvvvwwvvvvvr', 'rvvvvvwwvvvvvr', '.rvvvvvvvvvvr.', '..rrrrrrrrrr..'];
const kBau = ['..kkkkkkkkkkk..', '.ktttttttttttk.', 'ktttttttttttttk', 'ktttttyyytttttk', 'kkkkkkyxykkkkkk', 'ktttttyxytttttk', 'ktttttyyytttttk', 'ktttttttttttttk', 'ktttttttttttttk', 'ktttttttttttttk', 'kkkkkkkkkkkkkkk'];
/// Caderno de espiral do caderno de pesquisa (lugar do jardim).
const kCaderno = ['..c.c.c.c.c.c..', '.oxoxoxoxoxoxo.', '.owwwwwwwwwwwo.', '.owvvvvvvvvwwo.', '.owwwwwwwwwwwo.', '.owvvvvvvvwwwo.', '.owwwwwwwwwwwo.', '.owvvvvvvvvwwo.', '.owwwwwwwwwyyo.', '.owvvvvvwwwyyo.', '.ooooooooooooo.'];

/// Ícones de pixel (`#` = pintado).
const kIcones = <String, List<String>>{
  'sino': ['....##....', '...####...', '..######..', '..######..', '..######..', '.########.', '##########', '..........', '....##....'],
  'ajustes': ['###.######', '###.######', '..........', '######.###', '######.###', '..........', '##.#######', '##.#######'],
  'cal': ['..#....#..', '##########', '##########', '#........#', '#.##..##.#', '#........#', '#.##..##.#', '#........#', '##########'],
  'luz': ['...####...', '..######..', '.########.', '.########.', '.########.', '..######..', '...####...', '..........', '...####...', '...####...', '....##....'],
  'inicio': ['####...####', '#..#...#..#', '#..#...#..#', '####...####', '...........', '##.......##', '.##.....##.', '..#######..'],
  // Florzinha dos hábitos.
  'habitos': ['...###...', '..#####..', '..##.##..', '..#####..', '...###...', '....#....', '.##.#.##.', '..###.#..', '....##...', '....#....'],
  'missoes': ['.........##', '........###', '.......###.', '......###..', '##...###...', '###.###....', '.#####.....', '..###......', '...#.......'],
  'mic': ['...###...', '...###...', '...###...', '#..###..#', '#..###..#', '##.....##', '.##...##.', '..#####..', '....#....', '..#####..'],
  'chat': ['.#########.', '###########', '##.##.##.##', '###########', '###########', '.#########.', '..###......', '..##.......', '..#........'],
  'noticias': ['###########', '#.........#', '#.###.###.#', '#.###.....#', '#.###.###.#', '#.........#', '#.#######.#', '#.........#', '###########'],
  'casa': ['.....#.....', '....###....', '...#####...', '..#######..', '.#########.', '###########', '.###...###.', '.###...###.', '.###...###.', '.###...###.'],
  'coding': ['..#.....#..', '.##..#..##.', '##...#...##', '#...##....#', '##..#....##', '.##.#...##.', '..#.....#..'],
  'cofre': ['.#########.', '###########', '###########', '###.....###', '####.#.####', '####...####', '###########', '###########'],
  'mais': ['....###....', '....###....', '....###....', '###########', '###########', '###########', '....###....', '....###....', '....###....'],
  'marca': ['..........', '.........#', '........##', '.......##.', '#.....##..', '##...##...', '.##.##....', '..###.....', '...#......'],
};
