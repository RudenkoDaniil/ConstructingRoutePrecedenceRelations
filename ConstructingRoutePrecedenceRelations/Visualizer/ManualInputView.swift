import SwiftUI

struct ManualInputView: View {
    @ObservedObject var vm: VisualizerViewModel
    @Environment(\.dismiss) var dismiss

    @State private var nStr = ""
    @State private var CText = ""
    @State private var PText = ""

    // Colors
    private let primaryColor = Color(hex: "#4A90E2")
    private let secondaryColor = Color(hex: "#50E3C2")

    var body: some View {
        NavigationStack {
            Form {
                Section("n") {
                    TextField("Enter n (example: 4)", text: $nStr)
                        .keyboardType(.numberPad)
                        .neoStyle(fontName: "Roboto-Regular")
                }

                Section("Matrix C") {
                    MatrixCInputView(
                        text: $CText,
                        placeholder:
"""
0 2 9 10 7 4
2 0 6 4 3 8
9 6 0 8 5 3
10 4 8 0 2 6
7 3 5 2 0 1
4 8 3 6 1 0
""",
                        fontName: "Roboto-Bold",
                        textColor: .primary,
                        placeholderColor: .gray.opacity(0.5)
                    )
                }

                Section("Pairs P") {
                    PairsPInputView(
                        text: $PText,
                        placeholder:
"""
0 2
1 3
4 5
""",
                        fontName: "Roboto-Bold",
                        textColor: .primary,
                        placeholderColor: .gray.opacity(0.5)
                    )
                }
            }
            .navigationTitle("Manual Input")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add Problem") { addProblem() }
                        .disabled(nStr.isEmpty || CText.isEmpty)
                        .neoStyle(fontName: "Roboto-Medium")
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .neoStyle(fontName: "Roboto-Medium")
                }
            }
        }
    }

    private func addProblem() {
        guard let n = Int(nStr) else { return }

        let CRows = CText
            .split(separator: "\n")
            .map { $0.split(separator: " ").compactMap { Int($0) } }
        guard CRows.count == n + 2, CRows.allSatisfy({ $0.count == n + 2 }) else { return }

        let Pairs = PText
            .split(separator: "\n")
            .compactMap { line -> (Int, Int)? in
                let nums = line.split(separator: " ").compactMap { Int($0) }
                return nums.count == 2 ? (nums[0], nums[1]) : nil
            }

        vm.inputProblemManually(n: n, C: CRows, P: Pairs)
        dismiss()
    }
}
