import SwiftUI

// MARK: - Duration Chip

/// Brutalist duration chip — "15", "25", "60", "CUSTOM".
/// Active state: mint-green fill + heavy border + shadow.
/// Inactive: surface-variant fill + std border.
struct DurationChip: View {
    let label: String
    let isActive: Bool
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            Text(label.uppercased())
                .font(Theme.vt323(15))
                .tracking(1.5)
                .foregroundColor(Theme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.s2)
                .background(isActive ? Theme.mint : Theme.surfaceVariant)
                .brutalistBorder(width: isActive ? Theme.borderHeavy : Theme.borderStd)
                .shadow(
                    color: Theme.ink,
                    radius: 0,
                    x: isActive ? 2 : 0,
                    y: isActive ? 2 : 0
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 21-LED Detox Strip

/// 21 phase-colored LED dots. Current day pulses.
/// Days 1-3 red (withdrawal), 4-7 orange, 8-14 yellow, 15-21 mint green.
/// Past day N = sustained — all 21 fill green.
struct LedStrip21: View {
    let currentDay: Int
    let dotSize: CGFloat
    let gap: CGFloat

    init(currentDay: Int, dotSize: CGFloat = 4, gap: CGFloat = 1) {
        self.currentDay = currentDay
        self.dotSize = dotSize
        self.gap = gap
    }

    var body: some View {
        HStack(spacing: gap) {
            ForEach(1...21, id: \.self) { day in
                RoundedRectangle(cornerRadius: 1)
                    .fill(color(for: day))
                    .frame(width: dotSize, height: dotSize * 1.4)
                    .opacity(day <= currentDay ? 1 : 0.2)
                    .overlay(
                        day == currentDay ? pulseOverlay : nil
                    )
            }
        }
    }

    private func color(for day: Int) -> Color {
        if day > 21 { return Theme.phaseSustained }
        switch day {
        case 1...3: return Theme.phaseWithdrawal
        case 4...7: return Theme.phaseRestabilize
        case 8...14: return Theme.phaseRecalibrate
        case 15...21: return Theme.phaseConsolidate
        default: return Theme.surfaceVariant
        }
    }

    @State private var pulse: Bool = false

    @ViewBuilder
    private var pulseOverlay: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color.white)
            .opacity(pulse ? 0.5 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
    }
}

// MARK: - K-Rate Row

/// Single identity row — emoji name + progress bar + count + status pill + trend delta.
/// Example: [🛠 BUILDER] [======== 85%] [6/7] [✓ HOLDING] [▲ +2]
struct KRateRow: View {
    enum Status { case holding, slipping, dormant }

    let emoji: String
    let name: String
    let count: Int
    let max: Int
    let identityColor: Color
    let trendDelta: Int       // +N, -N, 0 (flat)

    var status: Status {
        if count == 0 { return .dormant }
        if count <= 2 { return .slipping }
        return .holding
    }

    var statusLabel: String {
        switch status {
        case .holding: return "✓ HOLDING"
        case .slipping: return "SLIPPING"
        case .dormant: return "⚠ DORMANT"
        }
    }

    var statusColor: Color {
        switch status {
        case .holding: return Theme.mint
        case .slipping: return Theme.yellow
        case .dormant: return Theme.red
        }
    }

    var trendIcon: String {
        if trendDelta > 0 { return "▲ +\(trendDelta)" }
        if trendDelta < 0 { return "▼ \(trendDelta)" }
        return "▬"
    }

    var trendColor: Color {
        if trendDelta > 0 { return Theme.mint }
        if trendDelta < 0 { return Theme.red }
        return Theme.inkMuted
    }

    var body: some View {
        HStack(spacing: Theme.s3) {
            HStack(spacing: Theme.s1) {
                Text(emoji)
                    .font(.system(size: 14))
                Text(name.uppercased())
                    .font(Theme.vt323(14))
                    .tracking(1.5)
                    .foregroundColor(identityColor)
            }
            .frame(width: 120, alignment: .leading)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Theme.ink)
                        .frame(height: 10)
                    Rectangle()
                        .fill(statusColor)
                        .frame(width: max > 0
                               ? geo.size.width * CGFloat(count) / CGFloat(max)
                               : 0,
                               height: 10)
                }
            }
            .frame(height: 10)
            .brutalistBorder(width: 2)

            Text("\(count)/\(max)")
                .font(Theme.vt323(14))
                .foregroundColor(Theme.ink)
                .frame(width: 38, alignment: .trailing)

            // Status pill
            Text(statusLabel)
                .font(Theme.vt323(11))
                .tracking(1.5)
                .foregroundColor(Theme.ink)
                .padding(.horizontal, Theme.s2)
                .padding(.vertical, 2)
                .background(statusColor)
                .brutalistBorder(width: 2)

            // Trend delta
            Text(trendIcon)
                .font(Theme.vt323(12))
                .foregroundColor(trendColor)
                .frame(width: 42, alignment: .trailing)
        }
    }
}

// MARK: - Block Countdown Banner

/// Full-width banner that sits above the Active Block card.
/// Color by urgency: mint (>4 days), yellow (2-4 days), red (<2 days).
/// When <2 days, hazard stripes on the edges.
struct BlockCountdownBanner: View {
    let blockName: String   // e.g. "BLOCK 1 · MAKE IT REAL"
    let daysLeft: Int

    var bgColor: Color {
        if daysLeft < 2 { return Theme.red }
        if daysLeft <= 4 { return Theme.yellow }
        return Theme.mint
    }

    var textColor: Color {
        daysLeft < 2 ? Color.white : Theme.ink
    }

    var body: some View {
        HStack {
            Text(blockName.uppercased())
                .font(Theme.vt323(16))
                .tracking(2)
                .foregroundColor(textColor)

            Spacer()

            Text("\(daysLeft) \(daysLeft == 1 ? "DAY" : "DAYS") LEFT")
                .font(Theme.vt323(22))
                .tracking(1.5)
                .foregroundColor(textColor)
        }
        .padding(.horizontal, Theme.s4)
        .padding(.vertical, Theme.s3)
        .background(bgColor)
        .brutalistBorder(width: Theme.borderHeavy)
        .hardShadow()
    }
}

// MARK: - Stat Tile

/// Small numeric tile — "SESSIONS · 3", "FOCUSED · 125m".
struct StatTile: View {
    let label: String
    let value: String
    var valueColor: Color = Theme.ink
    var accent: Color = Theme.mint

    var body: some View {
        VStack(spacing: Theme.s1) {
            Text(value)
                .font(Theme.vt323(28))
                .foregroundColor(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label.uppercased())
                .font(Theme.vt323(11))
                .tracking(1.5)
                .foregroundColor(Theme.inkMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Theme.s3)
        .padding(.horizontal, Theme.s2)
        .background(Theme.surfaceContainer)
        .overlay(
            Rectangle()
                .frame(width: 28, height: 3)
                .foregroundColor(accent)
                .offset(y: -1),
            alignment: .top
        )
        .brutalistBorder(width: Theme.borderStd)
        .hardShadowSm()
    }
}

// MARK: - Brutalist Dropdown

/// A brutalist-styled dropdown replacing native Menu.
/// Shows a button with selected label; on click, opens a list of items below.
/// Click an item to select + close. Click button again to close without change.
struct BrutalistDropdown: View {
    struct Item: Identifiable {
        let id: String
        let emoji: String
        let label: String
    }

    enum Alignment { case leading, trailing }

    let placeholder: String              // "▾ VENTURE" when nothing selected
    let items: [Item]
    let includeNone: Bool                // true = add "— none —" at top
    let selectedId: String?              // current selection
    let onSelect: (String?) -> Void
    var alignment: Alignment = .leading  // .trailing anchors list to right edge of button, grows leftward

    @State private var isOpen: Bool = false

    private var displayLabel: String {
        if let id = selectedId, let item = items.first(where: { $0.id == id }) {
            return "\(item.emoji) \(item.label)"
        }
        return placeholder
    }

    private var isSelected: Bool { selectedId != nil }

    var body: some View {
        VStack(
            alignment: alignment == .leading ? .leading : .trailing,
            spacing: 4
        ) {
            Button {
                withAnimation(.easeOut(duration: 0.12)) { isOpen.toggle() }
            } label: {
                HStack(spacing: Theme.s1) {
                    Text(displayLabel)
                        .font(Theme.vt323(14))
                        .tracking(1)
                        .foregroundColor(Theme.ink)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(isOpen ? "▴" : "▾")
                        .font(Theme.vt323(12))
                        .foregroundColor(Theme.inkMuted)
                }
                .padding(.horizontal, Theme.s2)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .background(
                    Rectangle()
                        .fill(isSelected ? Theme.mint : Theme.surfaceContainer)
                        .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                        .shadow(color: Theme.ink, radius: 0, x: -2, y: 2)
                )
            }
            .buttonStyle(.plain)

            // Dropdown list is INLINE — participates in layout when open, so the
            // parent HStack/VStack grows to contain it. No whitespace when closed.
            if isOpen {
                dropdownList
            }
        }
    }

    private var dropdownList: some View {
        VStack(alignment: .leading, spacing: 0) {
            if includeNone {
                dropdownRow(id: nil, label: "— none —", emoji: "")
                Rectangle()
                    .fill(Theme.ink)
                    .frame(height: 1)
            }
            ForEach(items) { item in
                dropdownRow(id: item.id, label: item.label, emoji: item.emoji)
            }
        }
        .frame(minWidth: 160)
        // Shadow + border + fill all on the background layer only,
        // so inner row text doesn't render ghost copies.
        .background(
            Rectangle()
                .fill(Theme.white)
                .overlay(Rectangle().stroke(Theme.ink, lineWidth: Theme.borderStd))
                .shadow(color: Theme.ink, radius: 0, x: -3, y: 3)
        )
    }

    @ViewBuilder
    private func dropdownRow(id: String?, label: String, emoji: String) -> some View {
        Button {
            onSelect(id)
            withAnimation(.easeOut(duration: 0.1)) { isOpen = false }
        } label: {
            HStack(spacing: Theme.s2) {
                if !emoji.isEmpty {
                    Text(emoji).font(.system(size: 13))
                }
                Text(label)
                    .font(Theme.vt323(14))
                    .foregroundColor(Theme.ink)
                    .lineLimit(1)
                Spacer()
                if selectedId == id {
                    Text("✓")
                        .font(Theme.vt323(12))
                        .foregroundColor(Theme.ink)
                }
            }
            .padding(.horizontal, Theme.s2)
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                selectedId == id ? Theme.mint.opacity(0.4) : Color.clear
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Brutalist Section Header

/// Mint-filled label with ink border + block shadow. Used for "SECTION N: ..." headers.
struct SectionHeader: View {
    let text: String
    var fill: Color = Theme.mint

    var body: some View {
        Text(text.uppercased())
            .font(Theme.vt323(18))
            .tracking(2)
            .foregroundColor(Theme.ink)
            .padding(.horizontal, Theme.s3)
            .padding(.vertical, Theme.s2)
            .background(fill)
            .brutalistBorder(width: Theme.borderStd)
            .hardShadow()
    }
}
