import SwiftUI

// MARK: - Hard Block Shadow

/// The signature brutalist "offset solid block" shadow — not a soft drop shadow.
/// Offset by (4, 4) at full size, (2, 2) at small size. Pure ink, zero blur.
struct HardShadow: ViewModifier {
    let offset: CGFloat

    func body(content: Content) -> some View {
        content
            .shadow(color: Theme.ink, radius: 0, x: offset, y: offset)
    }
}

extension View {
    /// Full 4px block shadow — for main section containers, primary buttons.
    func hardShadow() -> some View {
        modifier(HardShadow(offset: 4))
    }

    /// Small 2px block shadow — for internal cards, chips, sub-buttons.
    func hardShadowSm() -> some View {
        modifier(HardShadow(offset: 2))
    }
}

// MARK: - Brutalist Card

/// Standard card: 2px ink border, zero radius, 4px block shadow, cream-surface fill.
struct BrutalistCard: ViewModifier {
    var fill: Color = Theme.surfaceContainer
    var borderWidth: CGFloat = Theme.borderStd
    var shadowOffset: CGFloat = 4
    var padding: CGFloat = Theme.s4

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(fill)
            .overlay(
                Rectangle()
                    .stroke(Theme.ink, lineWidth: borderWidth)
            )
            .shadow(color: Theme.ink, radius: 0, x: shadowOffset, y: shadowOffset)
    }
}

extension View {
    /// Default brutalist card — 2px border, 4px block shadow, surface-container fill.
    func brutalistCard(
        fill: Color = Theme.surfaceContainer,
        border: CGFloat = Theme.borderStd,
        shadow: CGFloat = 4,
        padding: CGFloat = Theme.s4
    ) -> some View {
        modifier(BrutalistCard(
            fill: fill,
            borderWidth: border,
            shadowOffset: shadow,
            padding: padding
        ))
    }
}

// MARK: - Brutalist Border (no shadow, just the stroke)

struct BrutalistBorder: ViewModifier {
    var width: CGFloat = Theme.borderStd
    var color: Color = Theme.ink

    func body(content: Content) -> some View {
        content.overlay(
            Rectangle().stroke(color, lineWidth: width)
        )
    }
}

extension View {
    func brutalistBorder(width: CGFloat = Theme.borderStd, color: Color = Theme.ink) -> some View {
        modifier(BrutalistBorder(width: width, color: color))
    }
}

// MARK: - Hazard Stripes

/// Diagonal warning stripes — used on critical-state strips.
/// Two color variants: yellow-on-ink (standard warning) and red-on-ink (critical).
struct HazardStripes: View {
    enum Variant { case yellow, red }

    let variant: Variant
    var stripeWidth: CGFloat = 10

    var primaryColor: Color {
        variant == .yellow ? Theme.yellow : Theme.red
    }

    var body: some View {
        GeometryReader { geo in
            Canvas { ctx, size in
                let w = size.width
                let h = size.height
                // Background (primary color)
                ctx.fill(
                    Path(CGRect(origin: .zero, size: size)),
                    with: .color(primaryColor)
                )
                // Diagonal ink stripes
                let diagonal = (w + h) / stripeWidth
                for i in stride(from: -Int(h / stripeWidth), through: Int(diagonal) + 2, by: 2) {
                    let x0 = CGFloat(i) * stripeWidth
                    var path = Path()
                    path.move(to: CGPoint(x: x0, y: 0))
                    path.addLine(to: CGPoint(x: x0 + h, y: h))
                    path.addLine(to: CGPoint(x: x0 + h + stripeWidth, y: h))
                    path.addLine(to: CGPoint(x: x0 + stripeWidth, y: 0))
                    path.closeSubpath()
                    ctx.fill(path, with: .color(Theme.ink))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - Engraved Badge

/// Small tag/badge sits nested inside cards — uppercase, 2px border, tinted fill.
/// "engraved" implies it's slotted into the card header.
struct EngravedBadge: View {
    let label: String
    var fill: Color = Theme.pink
    var fontSize: CGFloat = 10

    var body: some View {
        Text(label.uppercased())
            .font(Theme.vt323(fontSize + 2))
            .tracking(2)
            .foregroundColor(Theme.ink)
            .padding(.horizontal, Theme.s2)
            .padding(.vertical, 2)
            .background(fill)
            .brutalistBorder(width: 2)
    }
}

// MARK: - Brutalist Button

/// Primary CTA (yellow) or secondary (cream/mint). Hard border + block shadow.
/// On press, shifts 2px right + down, shadow disappears — simulates a physical press.
struct BrutalistButton: ViewModifier {
    enum Variant { case primary, secondary, mint, ghost }

    let variant: Variant
    @State private var pressed = false

    var fill: Color {
        switch variant {
        case .primary: return Theme.yellow
        case .secondary: return Theme.surfaceVariant
        case .mint: return Theme.mint
        case .ghost: return Theme.surfaceContainer
        }
    }

    func body(content: Content) -> some View {
        content
            .foregroundColor(Theme.ink)
            .padding(.horizontal, Theme.s4)
            .padding(.vertical, Theme.s3)
            .background(fill)
            .brutalistBorder(width: Theme.borderHeavy)
            .shadow(color: Theme.ink, radius: 0,
                    x: pressed ? 0 : 4,
                    y: pressed ? 0 : 4)
            .offset(x: pressed ? 2 : 0, y: pressed ? 2 : 0)
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        withAnimation(.easeOut(duration: 0.06)) { pressed = true }
                    }
                    .onEnded { _ in
                        withAnimation(.easeOut(duration: 0.08)) { pressed = false }
                    }
            )
    }
}

extension View {
    func brutalistButton(_ variant: BrutalistButton.Variant = .primary) -> some View {
        modifier(BrutalistButton(variant: variant))
    }
}

// MARK: - Noise Overlay

/// 2-5% noise grain — phosphor/CRT texture across the UI.
/// Applied at the root of each surface.
struct NoiseOverlay: View {
    var opacity: Double = 0.04

    var body: some View {
        Canvas { ctx, size in
            let dotCount = Int((size.width * size.height) / 12)
            for _ in 0..<dotCount {
                let x = CGFloat.random(in: 0..<size.width)
                let y = CGFloat.random(in: 0..<size.height)
                let path = Path(ellipseIn: CGRect(x: x, y: y, width: 1, height: 1))
                ctx.fill(path, with: .color(Theme.ink.opacity(opacity)))
            }
        }
        .allowsHitTesting(false)
    }
}
