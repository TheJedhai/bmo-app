"""Gera ios/WidgetNucleo/Sources/WidgetNucleo/Desenhos.swift.

Os desenhos de pixel dos widgets do iPhone são os mesmos do app. Este script lê
os sprites dos arquivos Dart, para existir uma fonte só. Rode na raiz do
repositório sempre que mudar uma flor, um bicho ou um móvel no app:

    python3 tools/widgets/desenhos.py
"""

import re
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
TELINHA = RAIZ / "lib/features/telinha"
SAIDA = RAIZ / "ios/WidgetNucleo/Sources/WidgetNucleo/Desenhos.swift"

BICHOS = ["Balder", "Zuko", "Bartolomeu", "Nyako"]
POSES = ["frente", "frente_rabo", "pe", "senta", "lambe1"]


def linhas(trecho: str) -> list[str]:
    return re.findall(r"'([^']*)'", trecho)


def mapa(trecho: str) -> dict[str, list[str]]:
    """Lê `'nome': ['...', '...'], ...` de um pedaço de Dart."""
    return {nome: linhas(corpo) for nome, corpo in re.findall(r"'(\w+)': \[(.*?)\]", trecho, re.S)}


def entre(texto: str, inicio: str, fim: str) -> str:
    comeco = texto.index(inicio)
    return texto[comeco : texto.index(fim, comeco + len(inicio))]


def lista(texto: str, nome: str) -> list[str]:
    return linhas(re.search(rf"const {nome} = \[(.*?)\];", texto, re.S).group(1))


def swift_desenho(desenho: list[str], recuo: str) -> str:
    corpo = "\n".join(f'{recuo}    "{linha}",' for linha in desenho)
    return f"[\n{corpo}\n{recuo}]"


def swift_mapa(nome: str, desenhos: dict[str, list[str]], doc: str) -> str:
    itens = "\n".join(f'        "{k}": {swift_desenho(v, "        ")},' for k, v in desenhos.items())
    return f"    /// {doc}\n    static let {nome}: [String: [String]] = [\n{itens}\n    ]\n"


def main() -> None:
    sprites = (TELINHA / "pixel/sprites.dart").read_text(encoding="utf8")
    quadros = (TELINHA / "pixel/bichos_quadros.dart").read_text(encoding="utf8")
    casa = (TELINHA / "telas/pixel_casa_screen.dart").read_text(encoding="utf8")
    kit = (TELINHA / "widgets/pixel_kit.dart").read_text(encoding="utf8")

    flores = mapa(entre(sprites, "const kFlores", "const kOrdemFlores"))
    minis = [linhas(m) for m in re.findall(r"\[('.*?')\]", entre(sprites, "const kMini", "];"))]
    bichos = {}
    for nome in BICHOS:
        poses = mapa(entre(quadros, f"'{nome}': {{", "\n  },"))
        bichos |= {f"{nome}.{pose}": poses[pose] for pose in POSES if pose in poses}
    moveis = mapa(entre(casa, "const _moveis", "const _coresAcesas"))

    partes = [
        "// Gerado por tools/widgets/desenhos.py a partir dos sprites do app.",
        "// Não edite à mão: mude o desenho no Dart e gere de novo.",
        "",
        "/// Desenhos de pixel. Cada letra é uma cor de `Paleta`; `.` é vazio.",
        "enum Desenhos {",
        swift_mapa("flores", flores, "Flores dos hábitos. Sem sufixo: aberta. `M`: meio aberta. `B`: broto."),
        swift_mapa("bichos", bichos, "Bichos, na chave `Nome.pose`."),
        swift_mapa("moveisGrandes", moveis, "Móveis do cômodo que ocupa a casa inteira."),
        "    /// Florzinhas de enfeite do chão.",
        "    static let florzinhas: [[String]] = [",
        *[f'        {swift_desenho(m, "        ")},' for m in minis],
        "    ]",
        "",
        f'    static let sol = {swift_desenho(lista(sprites, "kSol"), "    ")}',
        "",
        f'    static let lua = {swift_desenho(lista(sprites, "kLua"), "    ")}',
        "",
        f'    static let nuvem = {swift_desenho(lista(sprites, "kNuvem"), "    ")}',
        "",
        f'    static let caixaVazia = {swift_desenho(lista(kit, "caixaVazia"), "    ")}',
        "",
        f'    static let caixaFeita = {swift_desenho(lista(kit, "caixaFeita"), "    ")}',
        "}",
        "",
    ]
    SAIDA.write_text("\n".join(partes), encoding="utf8")
    print(f"{SAIDA.relative_to(RAIZ)}: {len(flores)} flores, {len(bichos)} quadros de bicho, {len(moveis)} cômodos")


if __name__ == "__main__":
    main()
