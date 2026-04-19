import SwiftUI

/// Ishu design system — Analog Terminal / neo-brutalist.
/// Cream base, mint/yellow primary accents, hard borders, hard block-shadows.
/// Two fixed fonts: VT323 for all UI, emoji for all icons (no SVG).
enum Theme {

    // MARK: Palette

    /// Cream base — background of every surface. The "aged paper / CRT glow" field.
    static let bg = Color(red: 254/255, green: 252/255, blue: 207/255)       // #FEFCCF

    /// Mint green — primary container. Active chips, HOLDING, positive state, section banners.
    static let mint = Color(red: 152/255, green: 251/255, blue: 152/255)     // #98FB98
    static let mintSoft = Color(red: 150/255, green: 249/255, blue: 150/255) // #96F996

    /// Yellow — secondary container. Block countdown (2-4 day urgency), CTA buttons, SLIPPING.
    static let yellow = Color(red: 252/255, green: 212/255, blue: 0/255)     // #FCD400

    /// Hazard orange — distracted state, medium intensity markers.
    static let orange = Color(red: 249/255, green: 115/255, blue: 22/255)    // #F97316

    /// Soft pink — tertiary accents, tags, "human" highlights.
    static let pink = Color(red: 236/255, green: 186/255, blue: 186/255)     // #ECBABA

    /// Error red — critical state, DORMANT, urgent countdown, leak log.
    static let red = Color(red: 186/255, green: 26/255, blue: 26/255)        // #BA1A1A

    /// Ink (near-black) — all borders, body text, primary UI ink.
    static let ink = Color(red: 29/255, green: 29/255, blue: 3/255)          // #1D1D03

    /// White — input fields, recessed surfaces within cream.
    static let white = Color.white

    /// Surface containers (subtle variations on cream for mechanical stacking).
    static let surfaceContainer = Color(red: 242/255, green: 240/255, blue: 196/255)     // #F2F0C4
    static let surfaceContainerHigh = Color(red: 236/255, green: 234/255, blue: 190/255) // #ECEABE
    static let surfaceVariant = Color(red: 230/255, green: 229/255, blue: 185/255)       // #E6E5B9

    /// Secondary ink (muted).
    static let inkMuted = Color(red: 29/255, green: 29/255, blue: 3/255).opacity(0.6)

    // MARK: Detox phase colors (for 21-LED strip)

    static let phaseWithdrawal = red
    static let phaseRestabilize = orange
    static let phaseRecalibrate = yellow
    static let phaseConsolidate = mint
    static let phaseSustained = Color(red: 60/255, green: 120/255, blue: 255/255) // deep blue

    // MARK: Identity accents

    /// Builder — purple.
    static let idBuilder = Color(red: 122/255, green: 79/255, blue: 207/255)
    /// Lover — pink (deeper than the surface pink).
    static let idLover = Color(red: 214/255, green: 47/255, blue: 133/255)
    /// Athlete — cyan.
    static let idAthlete = Color(red: 20/255, green: 136/255, blue: 197/255)

    // MARK: Typography

    /// VT323 — the locked font for everything in the app.
    static let font = "VT323-Regular"

    static func vt323(_ size: CGFloat) -> Font {
        .custom(font, size: size)
    }

    // MARK: Radii

    /// Brutalist rule: zero corners on everything except the mascot pills.
    static let r0: CGFloat = 0
    static let rMascotPill: CGFloat = 999 // only for the mascot housing

    // MARK: Borders

    /// Standard internal border — 2px.
    static let borderStd: CGFloat = 2
    /// Heavy section border — 4px.
    static let borderHeavy: CGFloat = 4

    // MARK: Spacing rhythm (4/8/12/16/20/24/32)

    static let s1: CGFloat = 4
    static let s2: CGFloat = 8
    static let s3: CGFloat = 12
    static let s4: CGFloat = 16
    static let s5: CGFloat = 20
    static let s6: CGFloat = 24
    static let s7: CGFloat = 32
}
