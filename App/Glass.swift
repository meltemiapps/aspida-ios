import SwiftUI

/// Liquid Glass on iOS 26 and later, with a material fallback on iOS 18–25.
extension View {
    @ViewBuilder
    func aspidaGlass(cornerRadius: CGFloat = 26) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }

    @ViewBuilder
    func aspidaGlassCircle(tint: Color?) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint).interactive(), in: .circle)
            } else {
                self.glassEffect(.regular.interactive(), in: .circle)
            }
        } else {
            self.background(
                Circle().fill(.ultraThinMaterial)
                    .overlay(Circle().fill((tint ?? .clear).opacity(0.35)))
            )
        }
    }
}

enum AspidaStyle {
    static let accent = Color(red: 0.23, green: 0.84, blue: 0.63)
    static let ink = Color(red: 0.04, green: 0.06, blue: 0.12)
}

/// Soft colour fields behind the glass, as in the design demo.
struct AspidaBackground: View {
    var connected: Bool

    var body: some View {
        ZStack {
            AspidaStyle.ink
            orb(connected ? AspidaStyle.accent.opacity(0.55) : Color(red: 0.35, green: 0.43, blue: 1).opacity(0.45),
                size: 440, x: -110, y: -260)
            orb(connected ? AspidaStyle.accent.opacity(0.35) : Color(red: 0.78, green: 0.31, blue: 1).opacity(0.35),
                size: 400, x: 160, y: 120)
            orb(Color(red: 1, green: 0.55, blue: 0.31).opacity(0.30), size: 320, x: -120, y: 360)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: connected)
    }

    private func orb(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color, .clear], center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .offset(x: x, y: y)
    }
}
