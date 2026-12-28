import AppKit
import SwiftUI

public enum Theme {
    public static let boardBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.082, green: 0.085, blue: 0.094, alpha: 1.0)
            : NSColor(red: 0.925, green: 0.930, blue: 0.941, alpha: 1.0)
    })

    public static let columnBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.114, green: 0.118, blue: 0.130, alpha: 0.94)
            : NSColor(red: 0.886, green: 0.892, blue: 0.906, alpha: 0.78)
    })

    public static let columnDropHighlight = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.155, green: 0.161, blue: 0.178, alpha: 0.96)
            : NSColor(red: 0.845, green: 0.855, blue: 0.875, alpha: 0.88)
    })

    public static let cardBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.149, green: 0.154, blue: 0.170, alpha: 1.0)
            : NSColor(red: 0.988, green: 0.990, blue: 0.994, alpha: 1.0)
    })

    public static let cardHoverBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.174, green: 0.180, blue: 0.198, alpha: 1.0)
            : NSColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
    })

    public static let controlBackground = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.155, green: 0.160, blue: 0.176, alpha: 1.0)
            : NSColor(red: 0.968, green: 0.971, blue: 0.978, alpha: 0.95)
    })

    public static let prominentButtonFill = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.88, green: 0.89, blue: 0.91, alpha: 1.0)
            : NSColor(red: 0.18, green: 0.19, blue: 0.22, alpha: 1.0)
    })

    public static let prominentButtonText = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor(red: 0.08, green: 0.09, blue: 0.10, alpha: 1.0)
            : NSColor(red: 0.98, green: 0.985, blue: 0.99, alpha: 1.0)
    })

    public static let hairlineBorder = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor.white.withAlphaComponent(0.085)
            : NSColor.black.withAlphaComponent(0.085)
    })

    public static let cardShadow = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            ? NSColor.black.withAlphaComponent(0.36)
            : NSColor.black.withAlphaComponent(0.055)
    })

    public static let springAnimation = Animation.spring(response: 0.28, dampingFraction: 0.84)
    public static let snappyAnimation = Animation.snappy(duration: 0.22)
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b: Double
        if cleaned.count == 6 {
            r = Double((int >> 16) & 0xFF) / 255.0
            g = Double((int >> 8) & 0xFF) / 255.0
            b = Double(int & 0xFF) / 255.0
        } else {
            r = 0.34
            g = 0.36
            b = 0.40
        }
        self.init(red: r, green: g, blue: b)
    }
}

struct PriorityPillView: View {
    let priority: TaskPriority
    var compact: Bool = false
    var iconOnly: Bool = false

    var body: some View {
        HStack(spacing: 3.5) {
            Image(systemName: priority.symbolName)
                .font(.system(size: compact ? 8.5 : 9.5, weight: .bold))
                .foregroundStyle(priority.tintColor)
            if !iconOnly {
                Text(priority.title)
                    .font(.system(size: compact ? 10.5 : 11, weight: .medium))
                    .foregroundStyle(priority == .high ? priority.tintColor : Color.secondary)
                    .lineLimit(1)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, iconOnly ? 5.5 : (compact ? 6.5 : 7.5))
        .padding(.vertical, compact ? 3 : 3.5)
        .background(
            Capsule()
                .fill(priority == .high ? priority.tintColor.opacity(0.11) : Color.primary.opacity(0.055))
        )
        .overlay(
            Capsule()
                .strokeBorder(priority == .high ? priority.tintColor.opacity(0.22) : Theme.hairlineBorder, lineWidth: 0.5)
        )
        .help("Priority: \(priority.title)")
    }
}

struct TagChipView: View {
    let tag: String
    var removable: Bool = false
    var onRemove: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            Text("#\(tag)")
                .font(.system(size: 10.5, weight: .medium))
                .lineLimit(1)
            if removable, let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 7)
        .padding(.vertical, 2.5)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(Color.primary.opacity(0.055))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Theme.hairlineBorder, lineWidth: 0.5)
        )
    }
}

struct DueDateBadgeView: View {
    let date: Date
    let status: DueDateStatus

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }()

    private var tint: Color {
        switch status {
        case .overdue: return Color(red: 0.78, green: 0.36, blue: 0.36)
        case .today: return Color(red: 0.66, green: 0.55, blue: 0.34)
        case .upcoming, .none: return .secondary
        }
    }

    private var label: String {
        switch status {
        case .today: return "Today"
        case .overdue, .upcoming, .none: return Self.formatter.string(from: date)
        }
    }

    var body: some View {
        HStack(spacing: 3.5) {
            Image(systemName: status == .overdue ? "exclamationmark.circle.fill" : "calendar")
                .font(.system(size: 9.5, weight: .medium))
            Text(label)
                .font(.system(size: 10.5, weight: status == .overdue || status == .today ? .semibold : .medium))
                .monospacedDigit()
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .foregroundStyle(tint)
        .padding(.horizontal, 6)
        .padding(.vertical, 2.5)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(status == .overdue || status == .today ? tint.opacity(0.11) : Color.primary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(status == .overdue || status == .today ? tint.opacity(0.20) : Theme.hairlineBorder, lineWidth: 0.5)
        )
    }
}

struct MarkdownPreviewView: View {
    let markdown: String

    var body: some View {
        if markdown.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Text("No notes yet.")
                .font(.system(size: 13))
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(markdown.components(separatedBy: .newlines).enumerated()), id: \.offset) { _, rawLine in
                    let trimmed = rawLine.trimmingCharacters(in: .whitespaces)
                    if trimmed.isEmpty {
                        Spacer().frame(height: 2)
                    } else if trimmed.hasPrefix("### ") {
                        inlineMarkdown(String(trimmed.dropFirst(4)))
                            .font(.system(size: 13.5, weight: .semibold))
                    } else if trimmed.hasPrefix("## ") {
                        inlineMarkdown(String(trimmed.dropFirst(3)))
                            .font(.system(size: 14.5, weight: .semibold))
                    } else if trimmed.hasPrefix("# ") {
                        inlineMarkdown(String(trimmed.dropFirst(2)))
                            .font(.system(size: 16, weight: .bold))
                    } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Text("•")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                            inlineMarkdown(String(trimmed.dropFirst(2)))
                                .font(.system(size: 13))
                        }
                    } else {
                        inlineMarkdown(trimmed)
                            .font(.system(size: 13))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
        }
    }

    private func inlineMarkdown(_ text: String) -> Text {
        if let attributed = try? AttributedString(
            markdown: text,
            options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(text)
    }
}

struct PillButtonStyle: ButtonStyle {
    var prominent: Bool = false
    var tint: Color = .accentColor

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, 10.5)
            .padding(.vertical, 5.5)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        prominent
                            ? Theme.prominentButtonFill.opacity(configuration.isPressed ? 0.85 : 1.0)
                            : Theme.controlBackground.opacity(configuration.isPressed ? 0.72 : 1.0)
                    )
            )
            .foregroundStyle(prominent ? Theme.prominentButtonText : Color.primary)
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(prominent ? Color.white.opacity(0.12) : Theme.hairlineBorder, lineWidth: 1)
            )
            .shadow(color: prominent ? Theme.cardShadow : Color.clear, radius: 2, y: 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
