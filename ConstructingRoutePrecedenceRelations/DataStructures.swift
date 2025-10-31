import Foundation

// MARK: - Data Structures

struct ProblemInstance: Codable, Equatable, Identifiable {
    let id: UUID = UUID()      // stable ID for SwiftUI List
    let n: Int
    let C: [[Int]]
    let P: [(Int, Int)]

    // MARK: - Equatable
    static func == (lhs: ProblemInstance, rhs: ProblemInstance) -> Bool {
        return lhs.n == rhs.n &&
               lhs.C == rhs.C &&
               lhs.P.map { [$0.0, $0.1] } == rhs.P.map { [$0.0, $0.1] }
    }

    // MARK: - Codable
    enum CodingKeys: String, CodingKey {
        case n, C, P
    }

    init(n: Int, C: [[Int]], P: [(Int, Int)]) {
        self.n = n
        self.C = C
        self.P = P
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        n = try container.decode(Int.self, forKey: .n)
        C = try container.decode([[Int]].self, forKey: .C)
        let pairs = try container.decode([[Int]].self, forKey: .P)
        P = pairs.map { ($0[0], $0[1]) }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(n, forKey: .n)
        try container.encode(C, forKey: .C)
        try container.encode(P.map { [$0.0, $0.1] }, forKey: .P)
    }

    // MARK: - Logic
    func isValidSuccessor(current: Int, candidate: Int, visited: Set<Int>) -> Bool {
        for (pred, succ) in P {
            if succ == candidate && !visited.contains(pred) {
                return false
            }
        }
        return true
    }

    func calculateCost(route: [Int]) -> Int {
        var cost = 0
        for i in 0..<(route.count - 1) {
            cost += C[route[i]][route[i + 1]]
        }
        return cost
    }

    func isValidRoute(route: [Int]) -> Bool {
        let visited = Set(route[1..<route.count - 1]) // exclude start and end
        if visited.count != n { return false }
        for (pred, succ) in P {
            guard let predIndex = route.firstIndex(of: pred),
                  let succIndex = route.firstIndex(of: succ),
                  predIndex < succIndex else {
                return false
            }
        }
        return true
    }
    
    func isEqual(to other: ProblemInstance) -> Bool {
        return n == other.n &&
               C == other.C &&
               P.count == other.P.count &&
               zip(P, other.P).allSatisfy { $0.0 == $1.0 && $0.1 == $1.1 }
    }
}



// MARK: - Generator

func generateProblem(n: Int, density: Double, maxTime: Int) -> ProblemInstance {
    // Generate cost matrix
    var C = Array(repeating: Array(repeating: 0, count: n+2), count: n+2)
    for i in 0...n+1 {
        for j in 0...n+1 {
            if i != j {
                C[i][j] = Int.random(in: 1...maxTime)
            }
        }
    }

    // Generate precedence graph without cycles
    var graph: [Int: [Int]] = [:]
    for k in 1...n {
        graph[k] = []
    }

    let maxPairs = Double(n * (n - 1) / 2)
    let numPairs = Int(density * maxPairs)
    var attempts = 0
    let maxAttempts = numPairs * 10

    while graph.values.reduce(0, { $0 + $1.count }) < numPairs && attempts < maxAttempts {
        let i = Int.random(in: 1...n)
        let j = Int.random(in: 1...n)
        if i != j && !graph[i, default: []].contains(j) {
            graph[i, default: []].append(j)
            // Check for cycle
            if hasPath(graph: graph, start: j, end: i) {
                graph[i]?.removeAll { $0 == j }
            }
            attempts += 1
        }
    }

    // Convert graph to pairs
    var P: [(Int, Int)] = []
    for (u, neighbors) in graph {
        for v in neighbors {
            P.append((u, v))
        }
    }

    return ProblemInstance(n: n, C: C, P: P)
}

func hasPath(graph: [Int: [Int]], start: Int, end: Int) -> Bool {
    var visited = Set<Int>()
    var stack = [start]
    while !stack.isEmpty {
        let current = stack.removeLast()
        if current == end { return true }
        if !visited.contains(current) {
            visited.insert(current)
            if let neighbors = graph[current] {
                stack.append(contentsOf: neighbors)
            }
        }
    }
    return false
}

// MARK: - Greedy Algorithm

func greedySolve(problem: ProblemInstance) -> ([Int], Int) {
    let n = problem.n
    var route = [0] // Start from 0
    var visited = Set([0])
    var unvisited = Set(1...n)

    while !unvisited.isEmpty {
        var minCost = Int.max
        var next = -1
        for candidate in unvisited {
            if problem.isValidSuccessor(current: route.last!, candidate: candidate, visited: visited) {
                let cost = problem.C[route.last!][candidate]
                if cost < minCost {
                    minCost = cost
                    next = candidate
                }
            }
        }
        if next == -1 { break }
        route.append(next)
        visited.insert(next)
        unvisited.remove(next)
    }

    route.append(n+1)  // End
    let cost = problem.calculateCost(route: route)
    return (route, cost)
}

// MARK: - Simulated Annealing

func saSolve(problem: ProblemInstance,
             T0: Double = 1000.0,
             alpha: Double = 0.99,
             Tmin: Double = 0.1,
             innerIterations: Int = 100,
             noImproveLimit: Int = 100) -> ([Int], Int) {

    var currentRoute = [0] + Array(1...problem.n).shuffled() + [problem.n + 1]
    while !problem.isValidRoute(route: currentRoute) {
        currentRoute = [0] + Array(1...problem.n).shuffled() + [problem.n + 1]
    }
    var currentCost = problem.calculateCost(route: currentRoute)
    var bestRoute = currentRoute
    var bestCost = currentCost

    var T = T0
    var noImprove = 0

    while T > Tmin && noImprove < noImproveLimit {
        for _ in 0..<innerIterations {
            var newRoute = currentRoute
            let idx1 = Int.random(in: 1...(problem.n))
            let idx2 = Int.random(in: 1...(problem.n))
            if idx1 != idx2 {
                newRoute.swapAt(idx1, idx2)
                if problem.isValidRoute(route: newRoute) {
                    let newCost = problem.calculateCost(route: newRoute)
                    let delta = Double(newCost - currentCost)
                    if delta < 0 || Double.random(in: 0..<1) < exp(-delta / T) {
                        currentRoute = newRoute
                        currentCost = newCost
                        if currentCost < bestCost {
                            bestRoute = currentRoute
                            bestCost = currentCost
                            noImprove = 0
                        }
                    }
                }
            }
        }
        T *= alpha
        noImprove += 1
    }
    return (bestRoute, bestCost)
}

// MARK: - Experiment Functions

func runExperiment1(classes: [(Int, Double, Int)], params: [Double]) -> [[String: Any]] {
    var results: [[String: Any]] = []
    for (n, density, maxTime) in classes {
        for param in params {
            var sumCF = 0.0
            var sumTime = 0.0
            let numRuns = 30
            for _ in 0..<numRuns {
                let problem = generateProblem(n: n, density: density, maxTime: maxTime)
                let start = Date()
                let (_, cf) = saSolve(problem: problem, Tmin: param)
                let time = Date().timeIntervalSince(start)
                sumCF += Double(cf)
                sumTime += time
            }
            results.append([
                "n": n,
                "density": density,
                "maxTime": maxTime,
                "param": param,
                "avgCF": sumCF / Double(numRuns),
                "avgTime": sumTime / Double(numRuns)
            ])
        }
    }
    return results
}

func runExperiment2(n: Int = 10, classes: [(Double, Int)]) -> [[String: Any]] {
    var results: [[String: Any]] = []
    for (density, maxTime) in classes {
        var sumDev = 0.0
        let numRuns = 30
        for _ in 0..<numRuns {
            let problem = generateProblem(n: n, density: density, maxTime: maxTime)
            let (_, cfGreedy) = greedySolve(problem: problem)
            let (_, cfSA) = saSolve(problem: problem)
            let dev = (Double(cfGreedy) - Double(cfSA)) / Double(cfGreedy) * 100
            sumDev += dev
        }
        results.append([
            "density": density,
            "maxTime": maxTime,
            "avgDev": sumDev / Double(numRuns)
        ])
    }
    return results
}

func runExperiment3(density: Double = 0.3, maxTime: Int = 50, nValues: [Int]) -> [[String: Any]] {
    var results: [[String: Any]] = []
    for n in nValues {
        var sumCFG = 0.0, sumTimeG = 0.0, sumCFSA = 0.0, sumTimeSA = 0.0
        let numRuns = 30
        for _ in 0..<numRuns {
            let problem = generateProblem(n: n, density: density, maxTime: maxTime)
            var start = Date()
            let (_, cfG) = greedySolve(problem: problem)
            let timeG = Date().timeIntervalSince(start)
            start = Date()
            let (_, cfSA) = saSolve(problem: problem)
            let timeSA = Date().timeIntervalSince(start)
            sumCFG += Double(cfG)
            sumTimeG += timeG
            sumCFSA += Double(cfSA)
            sumTimeSA += timeSA
        }
        results.append([
            "n": n,
            "avgCFG": sumCFG / Double(numRuns),
            "avgTimeG": sumTimeG / Double(numRuns),
            "avgCFSA": sumCFSA / Double(numRuns),
            "avgTimeSA": sumTimeSA / Double(numRuns)
        ])
    }
    return results
}

// MARK: - CSV Saving

func saveCSV(results: [[String: Any]], filename: String) {
    guard let first = results.first else { return }
    let keys = Array(first.keys)
    var csvString = keys.joined(separator: ",") + "\n"
    for row in results {
        let values = keys.map { String(describing: row[$0] ?? "") }
        csvString += values.joined(separator: ",") + "\n"
    }
    let url = FileManager.default.currentDirectoryPath + "/" + filename
    try? csvString.write(toFile: url, atomically: true, encoding: .utf8)
    print("Saved to \(url)")
}

// MARK: - Menu System

func mainMenu() {
    while true {
        print("""
        Головне меню:
        1. Ввести дані задачі
        2. Розв'язати ІЗ
        3. Провести експерименти
        4. Вивести дані задачі
        0. Вихід
        Вибір:
        """, terminator: "")
        guard let input = readLine(), let choice = Int(input) else { continue }
        switch choice {
            case 1: inputProblem()
            case 2: solveProblem()
            case 3: runExperiments()
            case 4: printProblem(currentProblem)
            case 0: return
            default: print("Невірний вибір")
        }
    }
}

var currentProblem: ProblemInstance?

// MARK: - Input

func inputProblem() {
    print("Підменю вводу даних:")
    print("1. Вручну")
    print("2. Генерація випадково")
    print("3. З файлу")
    print("0. Повернутися")
    guard let input = readLine(), let choice = Int(input) else { return }

    switch choice {
        case 1:
            print("Введіть n: ", terminator: "")
            guard let nStr = readLine(), let n = Int(nStr) else { return }

            var C: [[Int]] = []
            print("Введіть матрицю C ((n+2) рядків по (n+2) чисел):")
            for _ in 0..<(n+2) {
                guard let rowStr = readLine() else { return }
                let row = rowStr.split(separator: " ").compactMap { Int($0) }
                if row.count != n+2 {
                    print("Помилка"); return
                }
                C.append(row)
            }

            var P: [(Int, Int)] = []
            print("Введіть кількість пар P: ", terminator: "")
            guard let pCountStr = readLine(), let pCount = Int(pCountStr) else { return }
            for _ in 0..<pCount {
                print("Пара (i j): ", terminator: "")
                guard let pairStr = readLine() else { return }
                let pair = pairStr.split(separator: " ").compactMap { Int($0) }
                if pair.count == 2 { P.append((pair[0], pair[1])) }
            }

            currentProblem = ProblemInstance(n: n, C: C, P: P)

        case 2:
            print("Введіть n (default 6): ", terminator: "")
            let n = Int(readLine() ?? "6") ?? 6
            print("Введіть density (default 0.3): ", terminator: "")
            let density = Double(readLine() ?? "0.3") ?? 0.3
            print("Введіть max_time (default 50): ", terminator: "")
            let maxTime = Int(readLine() ?? "50") ?? 50
            currentProblem = generateProblem(n: n, density: density, maxTime: maxTime)

        case 3:
            print("Введіть ім'я файлу: ", terminator: "")
            guard let filename = readLine() else { return }
            print("Завантажено з \(filename)")

        default:
            break
    }
}

// MARK: - Solve & Experiments

func solveProblem() {
    guard let problem = currentProblem else {
        print("Задача не задана"); return
    }
    let (_, cfG) = greedySolve(problem: problem)
    let (_, cfSA) = saSolve(problem: problem)
    print("Жадібний: ЦФ = \(cfG)")
    print("SA: ЦФ = \(cfSA)")
    let dev = (Double(cfG - cfSA) / Double(cfG)) * 100
    print("Покращення: \(dev)%")
}

func runExperiments() {
    print("Підменю експериментів:")
    print("1. Експеримент 1 (завершення SA)")
    print("2. Експеримент 2 (вплив параметрів задачі)")
    print("3. Експеримент 3 (вплив n)")
    print("0. Повернутися")
    guard let input = readLine(), let choice = Int(input) else { return }

    switch choice {
        case 1:
            let classes = [(5, 0.3, 50), (10, 0.3, 50)]
            let params = [0.01, 0.1, 1.0]
            let results = runExperiment1(classes: classes, params: params)
            saveCSV(results: results, filename: "exp1.csv")

        case 2:
            let classes = [(0.1, 10), (0.3, 50)]
            let results = runExperiment2(classes: classes)
            saveCSV(results: results, filename: "exp2.csv")

        case 3:
            let nValues = [5, 10]
            let results = runExperiment3(nValues: nValues)
            saveCSV(results: results, filename: "exp3.csv")

        default:
            break
    }
}

func printProblem(_ problem: ProblemInstance?) {
    guard let problem = problem else {
        print("Задача не задана"); return
    }
    print("n: \(problem.n)")
    print("C: \(problem.C)")
    print("P: \(problem.P)")
}

