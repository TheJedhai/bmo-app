/// Cores do estilo Pixel. As letras são as mesmas de `kScenePalette`, em
/// lib/features/telinha/telinha_colors.dart; mudou lá, muda aqui.
enum Paleta {
    static let cores: [Character: UInt32] = [
        "n": grafite, // terra
        "L": creme, // linha do chão
        "m": 0x5B50B8,
        "d": 0x2FA377,
        "g": verde,
        "k": 0x8F5A4B,
        "t": 0xF0B98D,
        "c": 0xC9C2F2,
        "o": coral,
        "p": 0xFF8FB1,
        "v": 0xA896FF,
        "b": 0x7CCBFF,
        "y": amarelo,
        "w": creme,
        "x": tinta,
        "a": 0xA3A1B5,
        "A": 0x6F6D84,
        "B": 0x26222F,
        // Só dos widgets.
        "N": 0x565071, // Bartolomeu à noite: o preto dele some no céu escuro
        "O": 0xD9674A, // telha
        "C": 0x83847C, // contorno da caixinha
        "q": 0x343F47, // parede apagada
        "Q": 0x4B555C, // piso apagado
        "E": 0x8A6414, // parede acesa quando o iPhone pinta os textos de branco
        "1": 0xFF9B7B, // almofada
        "2": 0x4A3F9C, // móveis apagados
        "M": 0x6A5FC4,
        "R": 0x3A3180,
    ]

    static let grafite: UInt32 = 0x1E2A33
    static let creme: UInt32 = 0xFFF1D6
    static let cremeSuave: UInt32 = 0xD3CEBF
    static let apagado: UInt32 = 0xB9B4A6
    static let tinta: UInt32 = 0x14112F
    static let verde: UInt32 = 0x6BE39A
    static let amarelo: UInt32 = 0xFFD25E
    static let coral: UInt32 = 0xFF7A59
    static let perigo: UInt32 = 0xFF9B8A
    static let azul: UInt32 = 0x7CCBFF
}
