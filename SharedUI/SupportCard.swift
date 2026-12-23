import CoreImage.CIFilterBuiltins
import SwiftUI

/// Klikací karta s QR kódem na Ko-fi, stejný design jako banner na GitHubu.
struct SupportCard: View {
    private static let url = URL(string: "https://ko-fi.com/martinfilip")!
    private static let yellow = Color(red: 1, green: 0.698, blue: 0.118)
    private static let dark = Color(red: 0.063, green: 0.075, blue: 0.094)

    private static let code: CGImage? = {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(url.absoluteString.utf8)
        filter.correctionLevel = "L"
        guard let image = filter.outputImage else { return nil }
        return CIContext().createCGImage(image, from: image.extent)
    }()

    var body: some View {
        VStack(spacing: 12) {
            card
            Link(destination: URL(string: "https://github.com/Berwiin/ios_dictation_advance")!) {
                Label(L("Pomůže i hvězdička na GitHubu.", "A star on GitHub helps too."), systemImage: "star.fill")
                    .font(.footnote)
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity)
    }

    private var card: some View {
        Link(destination: Self.url) {
            VStack(spacing: 14) {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("Tenhle projekt běží na kafe", "This project runs on coffee"))
                            .font(.headline).foregroundStyle(Self.yellow)
                        Text(L("Je zdarma pro všechny. Jestli ti šetří psaní, kup mi jedno.",
                               "Free for everyone. If it saves you typing, buy me one."))
                            .font(.subheadline).foregroundStyle(Color(red: 0.773, green: 0.824, blue: 0.878))
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if let code = Self.code {
                        Image(decorative: code, scale: 1)
                            .interpolation(.none)
                            .resizable()
                            .frame(width: 92, height: 92)
                            .padding(7)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                HStack(spacing: 8) {
                    Image(systemName: "cup.and.saucer.fill")
                    Text(L("Podpoř mě", "Support Me")).fontWeight(.bold)
                    Spacer(minLength: 4)
                    Text(verbatim: "ko-fi.com/martinfilip").font(.footnote.weight(.semibold))
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(Self.dark)
                .padding(12)
                .background(Self.yellow, in: RoundedRectangle(cornerRadius: 8))
            }
            .padding(16)
            .background(Color(red: 0.086, green: 0.106, blue: 0.149), in: RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
