import CoreGraphics
import SwiftUI
import WidgetKit

/// Área do widget medida em pontos do desenho original (a menor medida do
/// iPhone) e ampliada por igual nos aparelhos maiores.
struct Palco<Conteudo: View>: View {
    let largura: CGFloat
    let altura: CGFloat
    @ViewBuilder let conteudo: (_ escala: CGFloat) -> Conteudo

    var body: some View {
        GeometryReader { area in
            let escala = max(area.size.width / largura, area.size.height / altura)
            ZStack(alignment: .topLeading) { conteudo(escala) }
                .frame(width: largura * escala, height: altura * escala, alignment: .topLeading)
                .position(x: area.size.width / 2, y: area.size.height / 2)
        }
    }
}

/// Desenha uma grade de pixels.
struct PixelImagem: View {
    /// Lado de um pixel do desenho, em pontos.
    static let celula: CGFloat = 3

    let grade: PixelGrade
    var celula = PixelImagem.celula
    let escala: CGFloat

    var body: some View {
        if let imagem = grade.imagem() {
            Image(decorative: imagem, scale: 1)
                .resizable()
                .interpolation(.none)
                .semTingir()
                .frame(
                    width: CGFloat(grade.largura) * celula * escala,
                    height: CGFloat(grade.altura) * celula * escala
                )
        }
    }
}

private extension Image {
    /// Com ícones transparentes ou tingidos o iPhone pinta tudo de branco; o
    /// desenho fica com as cores dele.
    @ViewBuilder
    func semTingir() -> some View {
        if #available(iOS 18.0, *) {
            widgetAccentedRenderingMode(.fullColor)
        } else {
            self
        }
    }
}

private extension PixelGrade {
    /// Três pixels de imagem por célula: pequeno na memória, e sem borrão mesmo
    /// que o sistema resolva suavizar ao ampliar.
    func imagem() -> CGImage? {
        let lado = 3
        guard let bytes = CGDataProvider(data: Data(rgba(lado: lado)) as CFData) else { return nil }
        return CGImage(
            width: largura * lado,
            height: altura * lado,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: largura * lado * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: bytes,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

/// Plaquinha de aviso: sem conexão, ou um toque que não deu certo.
struct Placa: View {
    let texto: String
    let escala: CGFloat

    var body: some View {
        Text(texto)
            .font(.corpo(11 * escala))
            .foregroundStyle(Color(rgb: Paleta.tinta))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 5 * escala)
            .frame(height: 17 * escala)
            .background(Color(rgb: Paleta.creme), in: RoundedRectangle(cornerRadius: 6 * escala))
    }
}

extension Color {
    init(rgb: UInt32) {
        self.init(
            red: Double(rgb >> 16 & 0xFF) / 255,
            green: Double(rgb >> 8 & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255
        )
    }
}

/// O tamanho acompanha o widget, que não cresce com o ajuste de texto do
/// iPhone; por isso `fixedSize`.
extension Font {
    static func pixel(_ tamanho: CGFloat) -> Font {
        .custom("Jersey15-Regular", fixedSize: tamanho)
    }

    static func corpo(_ tamanho: CGFloat) -> Font {
        .custom("Figtree-SemiBold", fixedSize: tamanho)
    }
}
