import SwiftUI

struct MatrixCInputView: View {
    @Binding var text: String
    var placeholder: String = ""
    var fontName: String = "Roboto-Regular"
    var textColor: Color = .primary
    var placeholderColor: Color = .gray

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextEditor(text: $text)
                .font(.custom(fontName, size: 14))
                .foregroundColor(textColor)
                .frame(height: 150)
                .neoStyle(fontName: fontName)
                .overlay(
                    Group {
                        if text.isEmpty {
                            Text(placeholder)
                                .foregroundColor(placeholderColor)
                                .padding(8)
                                .font(.custom(fontName, size: 14))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                )

            Text("Enter rows separated by newline, numbers separated by space")
                .font(.custom("Roboto-Regular", size: 12))
                .foregroundColor(.secondary)
        }
    }
}
