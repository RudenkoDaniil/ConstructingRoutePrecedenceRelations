import SwiftUI

struct TerminalWorks: View {
    @State private var output: String = "=== Головне меню ===\n"
    @State private var currentProblem: ProblemInstance? = nil
    @State private var isProcessing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView {
                Text(output)
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.green)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .frame(maxHeight: 300)
            .background(Color.black)
            .cornerRadius(10)

            Divider().background(Color.green)

            VStack(alignment: .leading, spacing: 8) {
                Button("1️⃣  Ввести дані задачі (рандомно)") { inputProblemRandom() }
                    .buttonStyle(TerminalButton())
                Button("2️⃣  Розв'язати ІЗ") { solveProblemUI() }
                    .buttonStyle(TerminalButton())
                Button("3️⃣  Провести експерименти") { runExperimentsUI() }
                    .buttonStyle(TerminalButton())
                Button("4️⃣  Вивести дані задачі") { printProblemUI() }
                    .buttonStyle(TerminalButton())
                Button("🧹  Очистити термінал") { output = "" }
                    .buttonStyle(TerminalButton())
            }

            Spacer()
        }
        .padding()
        .background(Color.black.edgesIgnoringSafeArea(.all))
    }

    // MARK: - UI Logic Wrappers

    private func append(_ text: String) {
        output += text + "\n"
    }

    private func inputProblemRandom() {
        append("→ Генеруємо задачу...")
        currentProblem = generateProblem(n: 6, density: 0.3, maxTime: 50)
        append("✅ Задачу згенеровано з n=6, density=0.3, maxTime=50")
    }

    private func solveProblemUI() {
        guard let problem = currentProblem else {
            append("⚠️ Спочатку потрібно ввести дані задачі")
            return
        }
        append("🔄 Розв'язуємо задачу...")
        isProcessing = true
        DispatchQueue.global(qos: .userInitiated).async {
            let (_, cfG) = greedySolve(problem: problem)
            let (_, cfSA) = saSolve(problem: problem)
            let dev = (Double(cfG - cfSA) / Double(cfG)) * 100
            let text = """
            --- Результати ---
            Жадібний: ЦФ = \(cfG)
            SA: ЦФ = \(cfSA)
            Покращення: \(String(format: "%.2f", dev))%
            -------------------
            """
            DispatchQueue.main.async {
                append(text)
                isProcessing = false
            }
        }
    }

    private func runExperimentsUI() {
        append("🧪 Запускаємо експерименти (коротка версія)...")
        let classes = [(5, 0.3, 50)]
        let params = [0.1]
        let results = runExperiment1(classes: classes, params: params)
        if let first = results.first {
            append("📊 Експеримент завершено:")
            append(first.map { "\($0.key): \($0.value)" }.joined(separator: ", "))
        } else {
            append("⚠️ Не вдалося отримати результати.")
        }
    }

    private func printProblemUI() {
        guard let problem = currentProblem else {
            append("⚠️ Задача не задана")
            return
        }
        append("🧾 Поточна задача:")
        append("n = \(problem.n)")
        append("C = \(problem.C)")
        append("P = \(problem.P)")
    }
}

// MARK: - Button Style

struct TerminalButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .monospaced))
            .foregroundColor(.green)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(configuration.isPressed ? Color.green.opacity(0.2) : Color.black)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.green, lineWidth: 1))
            .cornerRadius(4)
    }
}


#Preview {
    TerminalWorks()
} 
