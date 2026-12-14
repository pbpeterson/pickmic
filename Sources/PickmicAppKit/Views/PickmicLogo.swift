import SwiftUI
import PickmicDesign

/// The Pickmic app logo, drawn in code. Figma component "Logo" (32 x 32 art, scales to any square).
public struct PickmicLogo: View {
    // Art coordinates from the Figma "Logo" component. The art box is 32 x 32.
    private enum Art {
        static let side: CGFloat = 32
        static let cornerRadius: CGFloat = 7.5
        static let pill = CGRect(x: 12, y: 6, width: 8, height: 13)
        static let pillRadius: CGFloat = 4
        static let arcCenter = CGPoint(x: 16, y: 15)
        static let arcRadius: CGFloat = 7.5
        static let stemTop = CGPoint(x: 16, y: 22.5)
        static let stemBottom = CGPoint(x: 16, y: 26)
        static let lineWidth: CGFloat = 2
        /// Bezier constant for a quarter circle.
        static let kappa: CGFloat = 0.5522847498
        static let gradientTop = Color(hex: 0x5AC8FA)
        static let gradientBottom = Color(hex: 0x0A84FF)
    }

    public init() {}

    public var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / Art.side
            context.scaleBy(x: scale, y: scale)

            let box = CGRect(x: 0, y: 0, width: Art.side, height: Art.side)
            context.fill(
                Path(roundedRect: box, cornerRadius: Art.cornerRadius, style: .continuous),
                with: .linearGradient(
                    Gradient(colors: [Art.gradientTop, Art.gradientBottom]),
                    startPoint: CGPoint(x: Art.side / 2, y: 0),
                    endPoint: CGPoint(x: Art.side / 2, y: Art.side)
                )
            )

            context.fill(
                Path(roundedRect: Art.pill, cornerRadius: Art.pillRadius),
                with: .color(PK.Colors.textOnBrand)
            )

            let style = StrokeStyle(lineWidth: Art.lineWidth, lineCap: .round, lineJoin: .round)
            context.stroke(Self.arc, with: .color(PK.Colors.textOnBrand), style: style)
            context.stroke(Self.stem, with: .color(PK.Colors.textOnBrand), style: style)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// Lower half circle from (8.5, 15) to (23.5, 15).
    private static var arc: Path {
        let c = Art.arcCenter
        let r = Art.arcRadius
        let k = r * Art.kappa
        var path = Path()
        path.move(to: CGPoint(x: c.x - r, y: c.y))
        path.addCurve(
            to: CGPoint(x: c.x, y: c.y + r),
            control1: CGPoint(x: c.x - r, y: c.y + k),
            control2: CGPoint(x: c.x - k, y: c.y + r)
        )
        path.addCurve(
            to: CGPoint(x: c.x + r, y: c.y),
            control1: CGPoint(x: c.x + k, y: c.y + r),
            control2: CGPoint(x: c.x + r, y: c.y + k)
        )
        return path
    }

    private static var stem: Path {
        var path = Path()
        path.move(to: Art.stemTop)
        path.addLine(to: Art.stemBottom)
        return path
    }
}
