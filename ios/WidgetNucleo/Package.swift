// swift-tools-version:5.9
import PackageDescription

// Parte dos widgets que não depende do iPhone: desenho, céu, agenda e hábitos.
// O alvo WidgetExtension do Xcode compila estes mesmos arquivos direto; o
// pacote existe para testar a lógica sem simulador: `swift test`.
let package = Package(
    name: "WidgetNucleo",
    targets: [
        .target(name: "WidgetNucleo"),
        .testTarget(name: "WidgetNucleoTests", dependencies: ["WidgetNucleo"]),
    ]
)
