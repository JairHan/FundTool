import SwiftUI

enum FondDesign {
    static let panelRadius: CGFloat = 8
    static let panelPadding: CGFloat = 18

    static var positive: Color { .red }
    static var negative: Color { .green }
    static var panelFill: some ShapeStyle { .regularMaterial }
    static var quietFill: Color { Color.secondary.opacity(0.08) }
    static var separator: Color { Color.secondary.opacity(0.18) }

    static func valueColor(_ value: Double) -> Color {
        value >= 0 ? positive : negative
    }
}

struct PanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(FondDesign.panelPadding)
            .background(FondDesign.panelFill, in: RoundedRectangle(cornerRadius: FondDesign.panelRadius))
            .overlay {
                RoundedRectangle(cornerRadius: FondDesign.panelRadius)
                    .stroke(FondDesign.separator, lineWidth: 0.5)
            }
    }
}

extension View {
    func fondPanel() -> some View {
        modifier(PanelModifier())
    }
}

struct SectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}
