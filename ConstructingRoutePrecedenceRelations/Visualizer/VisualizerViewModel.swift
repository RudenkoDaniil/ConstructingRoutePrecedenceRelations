import SwiftUI
import Charts

struct GraphData: Identifiable {
    let id = UUID()
    let title: String
    let xValues: [Double]
    let yValuesGreedy: [Double]
    let yValuesSA: [Double]
}

@MainActor
class VisualizerViewModel: ObservableObject {
    @Published var currentProblem: ProblemInstance? = nil
    @Published var greedyRoute: [Int] = []
    @Published var greedyCost: Int? = nil
    @Published var saRoute: [Int] = []
    @Published var saCost: Int? = nil
    @Published var status: String = "Ready"
    
    // User parameters
    @Published var n: Int = 6
    @Published var density: Double = 0.3
    @Published var maxTime: Int = 50
    
    @Published var T0: Double = 1000
    @Published var alpha: Double = 0.99
    @Published var Tmin: Double = 0.1
    
    @Published var savedProblems: [ProblemInstance] = [] {
        didSet {
            saveProblemsToDefaults()
        }
    }
    
    @Published var graphData: [GraphData] = []
    @Published var showGraphs: Bool = false
    
    // MARK: - Init
    init() {
        loadSavedProblems()
    }
    
    // MARK: - Save/Load in UserDefaults
    private func saveProblemsToDefaults() {
        do {
            let encoded = try JSONEncoder().encode(savedProblems)
            UserDefaults.standard.set(encoded, forKey: "savedProblems")
            UserDefaults.standard.synchronize()
        } catch {
            print("❌ Failed to save problems:", error)
        }
    }
    
    func loadSavedProblems() {
        guard let data = UserDefaults.standard.data(forKey: "savedProblems") else { return }
        do {
            let decoded = try JSONDecoder().decode([ProblemInstance].self, from: data)
            savedProblems = decoded
        } catch {
            print("❌ Failed to load problems:", error)
        }
    }
    
    // MARK: - Save Current Problem
    func saveCurrentProblem() {
        guard let problem = currentProblem else {
            status = "No problem to save"
            return
        }
        
        // 👇 Уникнення дублікатів
        if savedProblems.contains(where: { $0.isEqual(to: problem) }) {
            status = "Problem already saved"
            return
        }
        
        savedProblems.append(problem)
        print(savedProblems)
        status = "Problem saved successfully ✅"
    }
    
    // MARK: - Delete
    func deleteSavedProblem(at index: Int) {
        guard savedProblems.indices.contains(index) else {
            status = "Invalid index for deletion"
            return
        }
        let deleted = savedProblems.remove(at: index)
        status = "Deleted problem with n=\(deleted.n)"
    }
    
    func inputProblemManually(n: Int, C: [[Int]], P: [(Int, Int)]) {
        currentProblem = ProblemInstance(n: n, C: C, P: P)
        status = "Manual problem input set"
    }
    
    func loadSavedProblem(at index: Int) {
            guard savedProblems.indices.contains(index) else { return }
            currentProblem = savedProblems[index]
            status = "Problem loaded"
        }
    
    // MARK: - Core Logic
    func generate() {
        currentProblem = generateProblem(n: n, density: density, maxTime: maxTime)
        greedyRoute = []
        saRoute = []
        greedyCost = nil
        saCost = nil
        status = "Problem generated"
    }
    
    func runGreedy() {
        guard let problem = currentProblem else { return }
        let (route, cost) = greedySolve(problem: problem)
        greedyRoute = route
        greedyCost = cost
        status = "Greedy done (CF=\(cost))"
    }
    
    func runSA() {
        guard let problem = currentProblem else { return }
        status = "Running simulated annealing..."
        Task {
            let (route, cost) = saSolve(problem: problem, T0: T0, alpha: alpha, Tmin: Tmin)
            saRoute = route
            saCost = cost
            status = "Simulated Annealing done (CF=\(cost))"
        }
    }
    
    // MARK: - Graph Generation
    func generateGraphs() {
        graphData.removeAll()
        let sortedProblems = savedProblems.sorted { $0.n < $1.n }
        guard !sortedProblems.isEmpty else { return }

        // 1️⃣ Relative improvement vs n
        let xN = sortedProblems.map { Double($0.n) }
        var yGreedy1: [Double] = []
        var ySA1: [Double] = []

        for p in sortedProblems {
            let (gRoute, gCost) = greedySolve(problem: p)
            let (saRoute, saCost) = saSolve(problem: p, T0: 1000, alpha: 0.99, Tmin: 0.1)
            yGreedy1.append(Double(gCost))
            ySA1.append(Double(saCost))
        }

        graphData.append(
            GraphData(
                title: "Відносне покращення Greedy vs SA",
                xValues: xN,
                yValuesGreedy: yGreedy1,
                yValuesSA: ySA1
            )
        )

        // 2️⃣ Average runtime vs n
        var yGreedyTime: [Double] = []
        var ySATime: [Double] = []

        for p in sortedProblems {
            let gTime = measureTime { _ = greedySolve(problem: p) }
            let saTime = measureTime { _ = saSolve(problem: p, T0: 1000, alpha: 0.99, Tmin: 0.1) }
            yGreedyTime.append(gTime)
            ySATime.append(saTime)
        }

        graphData.append(
            GraphData(
                title: "Середній час роботи від n",
                xValues: xN,
                yValuesGreedy: yGreedyTime,
                yValuesSA: ySATime
            )
        )

        // 3️⃣ Relative deviation per class
        let xClass = sortedProblems.indices.map { Double($0) }
        var yDeviation: [Double] = []

        for p in sortedProblems {
            let (gRoute, gCost) = greedySolve(problem: p)
            let (saRoute, saCost) = saSolve(problem: p, T0: 1000, alpha: 0.99, Tmin: 0.1)
            let deviation = Double(gCost - saCost) / Double(gCost) * 100
            yDeviation.append(deviation)
        }

        graphData.append(
            GraphData(
                title: "Середнє відносне відхилення за класами задач",
                xValues: xClass,
                yValuesGreedy: yDeviation,
                yValuesSA: Array(repeating: 0, count: xClass.count)
            )
        )

        // 4️⃣ Average cost vs alpha (example with 3 alpha values)
        let alphas = [0.5, 0.9, 0.99]
        var yAlpha: [Double] = []

        for alpha in alphas {
            var sum: Double = 0
            for p in sortedProblems {
                let (_, cost) = saSolve(problem: p, T0: 1000, alpha: alpha, Tmin: 0.1)
                sum += Double(cost)
            }
            yAlpha.append(sum / Double(sortedProblems.count))
        }

        graphData.append(
            GraphData(
                title: "Середня ЦФ від alpha",
                xValues: alphas.map { Double($0) },
                yValuesGreedy: yAlpha,
                yValuesSA: Array(repeating: 0, count: alphas.count)
            )
        )
    }

    
    // MARK: - Utility
    func measureTime(block: () -> Void) -> Double {
        let start = CFAbsoluteTimeGetCurrent()
        block()
        let end = CFAbsoluteTimeGetCurrent()
        return end - start
    }
}
