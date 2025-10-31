import SwiftUI

struct NeoStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.2), radius: 4, x: 4, y: 4)
                    .shadow(color: Color.white.opacity(0.7), radius: 4, x: -4, y: -4)
            )
    }
}

extension View {
    func neoStyle() -> some View {
        modifier(NeoStyle())
    }
}

extension View {
    func neoStyle(fontName: String = "Roboto-Regular", size: CGFloat = 14) -> some View {
        self
            .font(.custom(fontName, size: size))
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.2), radius: 4, x: 4, y: 4)
                    .shadow(color: Color.white.opacity(0.7), radius: 4, x: -4, y: -4)
            )
    }
}
