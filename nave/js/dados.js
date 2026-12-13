// ARCA-7 — dados do jogo: salas, regras, nomes e tipos de sinais.
// Unidades do mundo: metros. Plano do chão = XZ, Y para cima. Proa (frente) da nave = +X.

export const ALT_PAREDE = 1.7;   // paredes baixas (estilo "corte"), para ver dentro das salas de cima

// Corredor central que liga todas as salas
export const CORREDOR = { x0: -24, x1: 18, z0: -2, z1: 2 };

// Salas. porta = ponto da porta na parede; lado = parede onde fica a porta (n, s, l=leste/+x, o=oeste/-x)
// vagas = trabalhadores por nível; custo = peças para subir para o nível 2 e 3
export const SALAS = {
  ponte:    { nome: 'Ponte de Comando', x0: 18,  x1: 28,  z0: -7,  z1: 7,   porta: [18, 0],    lado: 'o', cor: 0x3aa8ff,
              trabalho: 'Operador', vagas: [2, 3, 4], energia: 2, custo: [30, 70],
              desc: 'Scanners de longo alcance. Mais operadores = mais sinais de socorro detectados.' },
  dorm:     { nome: 'Dormitórios',      x0: 0,   x1: 16,  z0: 2,   z1: 12,  porta: [8, 2],     lado: 's', cor: 0x8f7bff,
              trabalho: null, vagas: [0, 0, 0], energia: 1, custo: [25, 55], camas: [10, 20, 28],
              desc: 'Beliches da tripulação. Gente sem cama derruba a moral.' },
  refeit:   { nome: 'Refeitório',       x0: -11, x1: -2,  z0: 2,   z1: 12,  porta: [-6, 2],    lado: 's', cor: 0xffb347,
              trabalho: null, vagas: [0, 0, 0], energia: 1, custo: [20, 45], moral: [0, 8, 15],
              desc: 'Onde todos comem três vezes por dia. Melhorias aumentam a moral.' },
  enferm:   { nome: 'Enfermaria',       x0: -22, x1: -12, z0: 2,   z1: 12,  porta: [-17, 2],   lado: 's', cor: 0x4dffb8,
              trabalho: 'Médico', vagas: [1, 2, 3], energia: 1, custo: [25, 60],
              desc: 'Médicos recuperam a saúde de quem está ferido, faminto ou sem ar.' },
  hidro:    { nome: 'Hidroponia',       x0: 0,   x1: 10,  z0: -12, z1: -2,  porta: [5, -2],    lado: 'n', cor: 0xd46bff,
              trabalho: 'Agricultor', vagas: [3, 5, 7], energia: 3, custo: [30, 65],
              desc: 'Cultivo sob luz artificial. Cada agricultor produz comida todo dia.' },
  suporte:  { nome: 'Suporte de Vida',  x0: 11,  x1: 16,  z0: -12, z1: -2,  porta: [13.5, -2], lado: 'n', cor: 0x5ce1ff,
              trabalho: 'Técnico de O₂', vagas: [2, 3, 4], energia: 3, custo: [30, 65],
              desc: 'Recicladores de ar. Cada pessoa a bordo consome oxigênio.' },
  deposito: { nome: 'Depósito',         x0: -11, x1: -2,  z0: -12, z1: -2,  porta: [-6, -2],   lado: 'n', cor: 0xc8a165,
              trabalho: null, vagas: [0, 0, 0], energia: 1, custo: [20, 50], capComida: [60, 130, 220],
              desc: 'Guarda as rações. O nível define quanta comida cabe na nave.' },
  reator:   { nome: 'Reator',           x0: -22, x1: -12, z0: -12, z1: -2,  porta: [-17, -2],  lado: 'n', cor: 0xff7a2f,
              trabalho: 'Engenheiro', vagas: [2, 3, 4], energia: 0, custo: [35, 80],
              desc: 'Gera a energia da nave. Engenheiros também consertam avarias.' },
  hangar:   { nome: 'Hangar',           x0: -36, x1: -24, z0: -10, z1: 10,  porta: [-24, 0],   lado: 'l', cor: 0x7dffef,
              trabalho: 'Piloto', vagas: [1, 2, 3], energia: 2, custo: [35, 75],
              desc: 'Lançadeira de resgate. Precisa de um piloto para sair em missão.' },
};

export const ORDEM_SALAS = ['ponte', 'dorm', 'refeit', 'enferm', 'hidro', 'suporte', 'deposito', 'reator', 'hangar'];

// Cor do uniforme por função
export const COR_FUNCAO = {
  ocioso: 0x9aa3ad, oficina: 0xc8c8d8, ponte: 0x2f7dff, enferm: 0x2fe0a0, hidro: 0xa24dff, suporte: 0x2fc8ff, reator: 0xff6a1f, hangar: 0xffd23f, doca_min: 0xff9a1f, doca_guerra: 0xd8263a,
};
export const NOME_FUNCAO = {
  ocioso: 'Sem função', oficina: 'Mecânico', ponte: 'Operador', enferm: 'Médico', hidro: 'Agricultor', suporte: 'Técnico de O₂', reator: 'Engenheiro', hangar: 'Piloto', doca_min: 'Minerador', doca_guerra: 'Piloto de combate',
};

export const NOMES = ['Ana', 'Bruno', 'Carla', 'Diego', 'Elisa', 'Fábio', 'Gabi', 'Heitor', 'Iara', 'João', 'Kaio', 'Luna', 'Marcos', 'Nina',
  'Otávio', 'Paula', 'Quésia', 'Rafa', 'Sofia', 'Tiago', 'Úrsula', 'Vítor', 'Wagner', 'Xênia', 'Yuri', 'Zara', 'Akira', 'Bento', 'Cauã',
  'Dandara', 'Enzo', 'Flora', 'Guto', 'Helena', 'Igor', 'Jade', 'Kenji', 'Lara', 'Moana', 'Noah', 'Olga', 'Pietro', 'Raíssa', 'Samir',
  'Tainá', 'Ulisses', 'Valéria', 'Wesley', 'Yasmin', 'Zeca', 'Amara', 'Benício', 'Cecília', 'Davi', 'Esther', 'Felipe', 'Giulia', 'Hugo'];
export const SOBRENOMES = ['Silva', 'Souza', 'Okafor', 'Tanaka', 'Moreira', 'Costa', 'Ivanova', 'Ramos', 'Nakamura', 'Duarte', 'Ferraz',
  'Kowalski', 'Lima', 'Andrade', 'Mendes', 'Haddad', 'Rocha', 'Vieira', 'Oyelaran', 'Castro', 'Prado', 'Nunes'];
export const PELES = [0xf1c9a5, 0xe0ac69, 0xc68642, 0x8d5524, 0x5c3a21, 0xffdbac];
export const CABELOS = [0x1b1210, 0x3b2314, 0x6b3e1e, 0xc9a35b, 0xa83a1d, 0xdedede, 0x2a2a3a];

// Tipos de sinais de socorro que a ponte detecta
export const TIPOS_SINAL = [
  { id: 'capsula',  nome: 'Cápsula de fuga',     peso: 5, pessoas: [1, 3], comida: [0, 4],   pecas: [0, 6],   risco: [0.05, 0.14], dist: [45, 75] },
  { id: 'carg',     nome: 'Cargueiro à deriva',  peso: 3, pessoas: [0, 2], comida: [12, 30], pecas: [15, 35], risco: [0.14, 0.28], dist: [60, 95] },
  { id: 'estacao',  nome: 'Estação avariada',    peso: 2, pessoas: [3, 6], comida: [0, 10],  pecas: [5, 18],  risco: [0.24, 0.4],  dist: [70, 110] },
  { id: 'desconh',  nome: 'Sinal desconhecido',  peso: 1, pessoas: [0, 5], comida: [0, 25],  pecas: [0, 40],  risco: [0.3, 0.45],  dist: [80, 120] },
];

export const META_RESGATES = 40; // vitória: resgatar este número de pessoas
export const HORAS_POR_SEGUNDO = 0.5; // a 1x, 1 hora de jogo = 2 segundos reais
export const CHAVE_SAVE = 'arca7_salvamento_v1';

// ===================== EXPANSÃO: SALAS CONSTRUÍVEIS =====================
// Passagens no meio do corredor levam às alas de expansão (norte e sul), cada uma com um corredor externo e 4 lotes.
export const ZONAS = {
  corredor: { ...CORREDOR, eixo: 0 },
  pn: { x0: -2, x1: 0, z0: 2, z1: 14 },     // passagem norte
  ps: { x0: -2, x1: 0, z0: -14, z1: -2 },   // passagem sul
  cn: { x0: -23, x1: 16, z0: 14, z1: 17, eixo: 15.5 },   // corredor externo norte
  cs: { x0: -23, x1: 16, z0: -17, z1: -14, eixo: -15.5 }, // corredor externo sul
};
export const X_PASSAGEM = -1;

// Lotes de 9 x 9 m. Norte: porta no lado sul (z=17). Sul: porta no lado norte (z=-17).
export const LOTES = {};
[-18.5, -8.5, 1.5, 11.5].forEach((cx, i) => {
  LOTES['N' + (i + 1)] = { id: 'N' + (i + 1), x0: cx - 4.5, x1: cx + 4.5, z0: 17, z1: 26, porta: [cx, 17], lado: 's', zona: 'cn', norte: true };
  LOTES['S' + (i + 1)] = { id: 'S' + (i + 1), x0: cx - 4.5, x1: cx + 4.5, z0: -26, z1: -17, porta: [cx, -17], lado: 'n', zona: 'cs', norte: false };
});
export const HORAS_OBRA = 12;

// Tipos de sala que podem ser construídos nos lotes (podem ser repetidos)
export const TIPOS_MODULO = {
  hidro:    { nome: 'Estufa',            cor: 0xd46bff, trabalho: 'Agricultor', vagas: [3, 4, 5], energia: 3, preco: 45, custo: [30, 60],
              desc: 'Mais espaço de cultivo. Agricultores aqui produzem comida como na Hidroponia.' },
  suporte:  { nome: 'Reciclador de Ar',  cor: 0x5ce1ff, trabalho: 'Técnico de O₂', vagas: [2, 3, 4], energia: 3, preco: 45, custo: [30, 60],
              desc: 'Purificadores extras de oxigênio para uma tripulação maior.' },
  reator:   { nome: 'Gerador Auxiliar',  cor: 0xff7a2f, trabalho: 'Engenheiro', vagas: [2, 3, 3], energia: 0, preco: 55, custo: [35, 70],
              desc: 'Um reator compacto. Engenheiros aqui geram energia extra.' },
  dorm:     { nome: 'Alojamento',        cor: 0x8f7bff, trabalho: null, vagas: [0, 0, 0], energia: 1, preco: 35, custo: [25, 50], camas: [6, 12, 16],
              desc: 'Beliches extras para acomodar mais sobreviventes.' },
  deposito: { nome: 'Armazém',           cor: 0xc8a165, trabalho: null, vagas: [0, 0, 0], energia: 1, preco: 30, custo: [20, 45], capComida: [50, 100, 150],
              desc: 'Aumenta a quantidade de comida que a nave consegue guardar.' },
  enferm:   { nome: 'Clínica',           cor: 0x4dffb8, trabalho: 'Médico', vagas: [1, 2, 2], energia: 1, preco: 40, custo: [25, 55],
              desc: 'Leitos e médicos extras para tratar feridos.' },
  oficina:  { nome: 'Oficina',           cor: 0xc8c8d8, trabalho: 'Mecânico', vagas: [2, 3, 4], energia: 2, preco: 40, custo: [30, 60],
              desc: 'Mecânicos fabricam peças todo dia a partir de sucata.' },
  lazer:    { nome: 'Sala de Lazer',     cor: 0xff7ad9, trabalho: null, vagas: [0, 0, 0], energia: 1, preco: 35, custo: [25, 50], moral: [8, 13, 18],
              desc: 'Sofás, telão e jogos. Aumenta a moral e é onde a turma de folga se diverte.' },
  doca_min: { nome: 'Doca de Mineração', cor: 0xffa21f, trabalho: 'Minerador', vagas: [1, 2, 3], energia: 2, preco: 50, custo: [35, 70], nave: 'min',
              desc: 'Abriga uma nave de coleta e mineração. Os mineradores extraem peças de asteroides, gelo (O₂) de cometas e rações de destroços.' },
  doca_guerra: { nome: 'Hangar de Combate', cor: 0xff3b4e, trabalho: 'Piloto de combate', vagas: [1, 2, 3], energia: 3, preco: 70, custo: [45, 90], nave: 'guerra',
              desc: 'Abriga uma nave de guerra. Intercepta saqueadores antes que ataquem a ARCA e defende a nave quando estiver na doca.' },
};

// ===================== FROTA: MINERAÇÃO E COMBATE =====================
// Alvos de coleta/mineração que aparecem no radar. ganho = { pecas, o2, comida } por missão (multiplicado pela tripulação e nível)
export const TIPOS_MINA = [
  { id: 'metal',    nome: 'Asteroide metálico', peso: 5, ganho: { pecas: [14, 26] },               horas: 4, risco: [0.04, 0.1],  dist: [35, 70],  cor: 0xffb347 },
  { id: 'gelo',     nome: 'Cometa de gelo',     peso: 3, ganho: { o2: [18, 35], pecas: [2, 6] },  horas: 3, risco: [0.06, 0.14], dist: [45, 85],  cor: 0x7fe8ff },
  { id: 'destroco', nome: 'Campo de destroços', peso: 3, ganho: { comida: [10, 22], pecas: [6, 14] }, horas: 3, risco: [0.1, 0.2], dist: [40, 80], cor: 0xb8c0cc },
  { id: 'cristal',  nome: 'Veio de cristal',    peso: 1, ganho: { pecas: [30, 50] },               horas: 6, risco: [0.15, 0.28], dist: [70, 110], cor: 0xd46bff },
];
// Inimigos que se aproximam da ARCA. forca define a dificuldade; saque = o que roubam se atacarem
export const TIPOS_HOSTIL = [
  { id: 'drone',  nome: 'Drones de sucata',   peso: 4, forca: [1, 1.6], dist: [70, 100], horas: [14, 20], premio: [8, 16] },
  { id: 'saque',  nome: 'Saqueadores',        peso: 3, forca: [1.8, 2.8], dist: [80, 110], horas: [16, 24], premio: [16, 28] },
  { id: 'corsar', nome: 'Corsário pesado',    peso: 1, forca: [3, 4.2], dist: [90, 120], horas: [20, 28], premio: [30, 45] },
];
// Melhorias das naves da frota (cada nave tem as suas). custo = peças por nível (máx. 3 níveis)
export const UPGRADES_NAVE = {
  min: [
    { id: 'broca',   ico: '⛏', nome: 'Broca de plasma',   custo: [30, 55, 90], efeito: '+20% de carga por nível' },
    { id: 'motor',   ico: '🚀', nome: 'Motores de dobra',  custo: [25, 45, 75], efeito: 'Viagens 25% mais rápidas por nível' },
    { id: 'escudo',  ico: '🛡', nome: 'Casco reforçado',   custo: [25, 50, 80], efeito: '−25% de risco de acidente por nível' },
    { id: 'scanner', ico: '📡', nome: 'Scanner de longo alcance', custo: [20, 40, 70], efeito: 'Mais alvos no radar e eles duram mais' },
  ],
  guerra: [
    { id: 'canhoes',   ico: '💥', nome: 'Canhões pesados',   custo: [35, 65, 100], efeito: '+0,7 de poder de combate por nível' },
    { id: 'blindagem', ico: '🛡', nome: 'Blindagem',         custo: [30, 55, 90],  efeito: '+0,3 de poder e −30% de dano na derrota' },
    { id: 'motor',     ico: '🚀', nome: 'Pós-combustores',   custo: [25, 45, 75],  efeito: 'Chega 25% mais rápido e combate mais curto' },
    { id: 'mira',      ico: '🎯', nome: 'Torre de defesa',   custo: [30, 60, 95],  efeito: '+20% de força ao defender a ARCA por nível' },
  ],
};
