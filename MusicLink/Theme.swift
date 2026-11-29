import SwiftUI

enum Theme {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.047)
    static let surface = Color.white.opacity(0.045)
    static let stroke = Color.white.opacity(0.09)
    static let textPrimary = Color(red: 0.96, green: 0.97, blue: 0.96)
    static let textSecondary = Color(red: 0.64, green: 0.67, blue: 0.65)
    static let textTertiary = Color(red: 0.47, green: 0.5, blue: 0.48)
    static let accent = Color(red: 0.34, green: 0.89, blue: 0.62)
    static let accentDeep = Color(red: 0.12, green: 0.62, blue: 0.42)
    static let youtube = Color(red: 0.95, green: 0.31, blue: 0.31)
}

struct GlassCard: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Theme.stroke, lineWidth: 1)
                    )
            )
    }
}

extension View {
    func glassCard(padding: CGFloat = 16) -> some View {
        modifier(GlassCard(padding: padding))
    }
}

struct Pill: View {
    let text: String
    let systemImage: String?
    var tint: Color = Theme.textSecondary

    init(_ text: String, systemImage: String? = nil, tint: Color = Theme.textSecondary) {
        self.text = text
        self.systemImage = systemImage
        self.tint = tint
    }

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage).font(.system(size: 10, weight: .semibold))
            }
            Text(text).font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Capsule().fill(tint.opacity(0.10)))
        .overlay(Capsule().stroke(tint.opacity(0.22), lineWidth: 1))
    }
}

struct PillFlow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        let width = maxWidth.isFinite ? maxWidth : max(0, x - spacing)
        return CGSize(width: width, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

struct ActionButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(filled ? Color(red: 0.02, green: 0.09, blue: 0.06) : Theme.textPrimary)
            .padding(.horizontal, filled ? 18 : 10)
            .padding(.vertical, filled ? 13 : 11)
            .frame(maxWidth: filled ? .infinity : nil)
            .background {
                if filled {
                    Capsule().fill(
                        LinearGradient(
                            colors: [Theme.accent, Color(red: 0.72, green: 0.95, blue: 0.55)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                } else {
                    Capsule().fill(Color.white.opacity(0.06))
                        .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
                }
            }
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}