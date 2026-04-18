import Foundation

/// Predefined Loli v2 tag system.
/// Source of truth: 01_Self/Goals/2026 Goals.md + loli-v2-feature-spec-2026-04-18.md

// MARK: - Ventures (primary only — one per session)

enum Venture: String, CaseIterable, Identifiable, Codable {
    case lilRoom = "lil-room"
    case sober = "sober"
    case polymarket = "polymarket"
    case tuc = "tuc"
    case averageLitt = "average-litt"
    case lifeOS = "life-os"
    case selfVenture = "self"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lilRoom: return "Lil Room"
        case .sober: return "Sober"
        case .polymarket: return "Polymarket"
        case .tuc: return "TUC"
        case .averageLitt: return "Average Litt"
        case .lifeOS: return "Life OS"
        case .selfVenture: return "Self"
        }
    }

    var emoji: String {
        switch self {
        case .lilRoom: return "📢"
        case .sober: return "🎬"
        case .polymarket: return "📊"
        case .tuc: return "🎯"
        case .averageLitt: return "✍️"
        case .lifeOS: return "🧠"
        case .selfVenture: return "💪"
        }
    }
}

// MARK: - Identities (K rate tracked per identity)

enum Identity: String, CaseIterable, Codable {
    case builder, athlete, creator

    var emoji: String {
        switch self {
        case .builder: return "🛠️"
        case .athlete: return "🏃"
        case .creator: return "🎨"
        }
    }

    var displayName: String {
        switch self {
        case .builder: return "Builder"
        case .athlete: return "Athlete"
        case .creator: return "Creator"
        }
    }
}

// MARK: - Trails (13 total, mapped to 3 identities + underlying capability X)

enum Trail: String, CaseIterable, Identifiable, Codable {
    // 🛠️ builder
    case revenue200k = "200k-annual-revenue"
    case retainers15k = "15k-monthly-retainers"
    case uaeCompany = "uae-company-registered"
    case sops = "delivery-sops-documented"

    // 🏃 athlete
    case weight70kg = "70kg"
    case bf12 = "12pct-body-fat"
    case ultra100k = "100km-ultra"
    case sub20_5k = "sub-20-5k"
    case sub60Hyrox = "sub-60-hyrox"

    // 🎨 creator
    case ig100k = "100k-instagram"
    case adidas = "adidas-sponsored"
    case djSet = "dj-live-set"
    case nycAccent = "master-nyc-accent"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .revenue200k: return "$200K revenue"
        case .retainers15k: return "$15K/mo retainers"
        case .uaeCompany: return "UAE company"
        case .sops: return "Delivery SOPs"
        case .weight70kg: return "70kg"
        case .bf12: return "12% body fat"
        case .ultra100k: return "100km ultra"
        case .sub20_5k: return "Sub-20 5K"
        case .sub60Hyrox: return "Sub-60 HYROX"
        case .ig100k: return "100K IG"
        case .adidas: return "Adidas sponsored"
        case .djSet: return "DJ live set"
        case .nycAccent: return "NYC accent"
        }
    }

    var identity: Identity {
        switch self {
        case .revenue200k, .retainers15k, .uaeCompany, .sops: return .builder
        case .weight70kg, .bf12, .ultra100k, .sub20_5k, .sub60Hyrox: return .athlete
        case .ig100k, .adidas, .djSet, .nycAccent: return .creator
        }
    }

    /// Underlying capability X this trail builds.
    var capability: String {
        switch self {
        case .revenue200k, .retainers15k, .sops: return "sales-delivery-muscle"
        case .uaeCompany: return "positioning-brand-thinking"
        case .weight70kg, .bf12: return "recovery-discipline"
        case .ultra100k, .sub20_5k: return "endurance-capacity"
        case .sub60Hyrox: return "strength-to-weight-ratio"
        case .ig100k: return "content-voice-muscle"
        case .adidas: return "brand-leverage"
        case .djSet: return "performance-skill"
        case .nycAccent: return "accent-speech-control"
        }
    }
}
