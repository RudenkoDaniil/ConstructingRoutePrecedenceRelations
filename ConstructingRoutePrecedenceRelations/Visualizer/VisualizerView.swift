import SwiftUI
import Charts

struct VisualizerView: View {
    @StateObject private var vm = VisualizerViewModel()
    @State private var showingManualInput = false
    
    // MARK: - Colors (hex)
    private let primaryColor = Color(hex: "#4A90E2") // blue-ish accent
    private let secondaryColor = Color(hex: "#50E3C2") // secondary accent
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    
                    HStack(spacing: 16) {
                        actionButton("Generate Problem", action: { vm.generate() })
                        actionButton("Input Manually", action: { showingManualInput = true })
                        actionButton("Save Problem", action: { vm.saveCurrentProblem()
                            vm.loadSavedProblems()
                        },
                                     )
                        actionButton("Show Graphs", action: {
                                                vm.generateGraphs()
                                                vm.showGraphs.toggle()
                                            })
                    }
                    
                    parametersPanel
                    problemView
                    routeView
                    resultView
                    savedProblemsView
                    
                    Spacer()
                    
                    Text(vm.status)
                        .font(.custom("Roboto-Regular", size: 14))
                        .foregroundColor(.secondary)
                }
                .padding()
                .navigationTitle("Problem Visualizer")
                .onAppear {
                    vm.loadSavedProblems()
                }

                .fullScreenCover(isPresented: $showingManualInput) {
                    ManualInputView(vm: vm)
                }
                .fullScreenCover(isPresented: $vm.showGraphs) { GraphsView(vm: vm) }
            }
        }
    }
    
    // MARK: - Action Button (Uniform Style)
    private func actionButton(_ title: String, action: @escaping ()->Void, disabled: Bool = false) -> some View {
        Button(title, action: action)
            .font(.custom("Roboto-Medium", size: 16))
            .foregroundColor(.white)
            .frame(height: 44)
            .frame(maxWidth: .infinity)
            .background(primaryColor)
            .cornerRadius(12)
            .shadow(color: Color.black.opacity(0.2), radius: 4, x: 4, y: 4)
            .shadow(color: Color.white.opacity(0.7), radius: 4, x: -4, y: -4)
            .disabled(disabled)
    }
    
    // MARK: - Panels
    private var parametersPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Problem Parameters")
                .font(.custom("Roboto-Bold", size: 18))
            Stepper("n = \(vm.n)", value: $vm.n, in: 3...20)
                .neoStyle(fontName: "Roboto-Regular")
            HStack(spacing: 16) {
                
                Text("Density: \(String(format: "%.2f", vm.density))")
                    .font(.custom("Roboto-Regular", size: 14))
                Slider(value: $vm.density, in: 0...1)
                    .neoStyle()
                    .accentColor(primaryColor)
            }
            
            Stepper("maxTime = \(vm.maxTime)", value: $vm.maxTime, in: 10...200)
                .neoStyle(fontName: "Roboto-Regular")
        }
        .padding()
        .neoStyle()
    }
    
    private var problemView: some View {
        GroupBox {
            VStack(alignment: .leading) {
                if let p = vm.currentProblem {
                    Text("n = \(p.n)")
                    Text("Precedence pairs: \(p.P.map { "(\($0),\($1))" }.joined(separator: ", "))")
                        .font(.custom("Roboto-Bold", size: 12))
                    ScrollView(.horizontal) {
                        VStack(alignment: .leading) {
                            ForEach(0..<p.C.count, id: \.self) { i in
                                Text("C[\(i)] = \(p.C[i].map(String.init).joined(separator: ", "))")
                                    .font(.custom("Roboto-Bold", size: 12))
                            }
                        }
                    }
                } else {
                    Text("No problem generated yet.")
                }
            }
            .padding()
            .neoStyle()
        } label: {
            Text("Problem Data").font(.custom("Roboto-Bold", size: 16))
        }
    }
    
    private var routeView: some View {
        GroupBox {
            TabView {
                // MARK: - Greedy Route
                VStack {
                    GeometryReader { geo in
                        ZStack {
                            if let p = vm.currentProblem {
                                let positions = circularPositions(count: p.n + 2, in: geo.size)
                                // Precedence edges
                                ForEach(p.P, id: \.0) { pair in
                                    if let a = positions[pair.0], let b = positions[pair.1] {
                                        Path { path in
                                            path.move(to: a)
                                            path.addLine(to: b)
                                        }
                                        .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5]))
                                    }
                                }
                                // Greedy route
                                if vm.greedyRoute.count > 1 {
                                    drawRoute(vm.greedyRoute, positions: positions, color: .orange)
                                }
                                // Nodes
                                ForEach(0..<positions.count, id: \.self) { id in
                                    if let pos = positions[id] {
                                        Circle()
                                            .fill(nodeColor(id))
                                            .frame(width: 26, height: 26)
                                            .overlay(Text("\(id)").font(.custom("Roboto-Bold", size: 12)))
                                            .position(pos)
                                    }
                                }
                            } else {
                                Text("Generate problem first")
                                    .position(x: geo.size.width/2, y: geo.size.height/2)
                                    .font(.custom("Roboto-Regular", size: 14))
                            }
                        }
                    }
                    .frame(width: 250, height: 250)
                    .neoStyle()

                    // Download button
                    Button(action: { saveGraph(vm.greedyRoute, title: "Greedy Route") }) {
                        Label("Download Greedy", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }

                // MARK: - SA Route
                VStack {
                    GeometryReader { geo in
                        ZStack {
                            if let p = vm.currentProblem {
                                let positions = circularPositions(count: p.n + 2, in: geo.size)
                                // Precedence edges
                                ForEach(p.P, id: \.0) { pair in
                                    if let a = positions[pair.0], let b = positions[pair.1] {
                                        Path { path in
                                            path.move(to: a)
                                            path.addLine(to: b)
                                        }
                                        .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5]))
                                    }
                                }
                                // SA route
                                if vm.saRoute.count > 1 {
                                    drawRoute(vm.saRoute, positions: positions, color: primaryColor)
                                }
                                // Nodes
                                ForEach(0..<positions.count, id: \.self) { id in
                                    if let pos = positions[id] {
                                        Circle()
                                            .fill(nodeColor(id))
                                            .frame(width: 26, height: 26)
                                            .overlay(Text("\(id)").font(.custom("Roboto-Bold", size: 12)))
                                            .position(pos)
                                    }
                                }
                            } else {
                                Text("Generate problem first")
                                    .position(x: geo.size.width/2, y: geo.size.height/2)
                                    .font(.custom("Roboto-Regular", size: 14))
                            }
                        }
                    }
                    .frame(width: 250, height: 250)
                    .neoStyle()

                    // Download button
                    Button(action: { saveGraph(vm.saRoute, title: "SA Route") }) {
                        Label("Download SA", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(primaryColor)
                }
            }
            .frame(height: 370) // height to include download button
            .tabViewStyle(.page(indexDisplayMode: .never)) // snapping behavior
        } label: {
            Text("Visualization").font(.custom("Roboto-Bold", size: 16))
        }
    }

    // MARK: - Helper to save graph as image
    private func saveGraph(_ route: [Int], title: String) {
        guard let p = vm.currentProblem else { return }

        let renderSize = CGSize(width: 2000, height: 2000) // High-res
        let renderer = ImageRenderer(content:
            ZStack {
                Color.white // background
                let positions = circularPositions(count: p.n + 2, in: renderSize)

                // Precedence edges
                ForEach(p.P, id: \.0) { pair in
                    if let a = positions[pair.0], let b = positions[pair.1] {
                        Path { path in
                            path.move(to: a)
                            path.addLine(to: b)
                        }
                        .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 3, dash: [10]))
                    }
                }

                // Route
                if route.count > 1 {
                    drawRoute(route, positions: positions, color: route == vm.greedyRoute ? .orange : primaryColor)
                }

                // Nodes
                ForEach(0..<positions.count, id: \.self) { id in
                    if let pos = positions[id] {
                        Circle()
                            .fill(nodeColor(id))
                            .frame(width: 60, height: 60)
                            .overlay(Text("\(id)").font(.system(size: 32, weight: .bold)))
                            .position(pos)
                    }
                }
            }
            .frame(width: renderSize.width, height: renderSize.height)
        )

        if let uiImage = renderer.uiImage {
            UIImageWriteToSavedPhotosAlbum(uiImage, nil, nil, nil)
        }
    }

    
    private func drawRoute(_ route: [Int], positions: [Int: CGPoint], color: Color) -> some View {
        Path { path in
            for i in 0..<(route.count - 1) {
                if let a = positions[route[i]], let b = positions[route[i + 1]] {
                    if i == 0 { path.move(to: a) }
                    path.addLine(to: b)
                }
            }
        }
        .stroke(color, lineWidth: 3)
        .opacity(0.8)
    }
    
    private func nodeColor(_ id: Int) -> Color {
        id == 0 ? .green : primaryColor.opacity(0.6)
    }
    
    private func circularPositions(count: Int, in size: CGSize) -> [Int: CGPoint] {
        var positions: [Int: CGPoint] = [:]
        let radius = min(size.width, size.height)/2 - 40
        let center = CGPoint(x: size.width/2, y: size.height/2)
        for i in 0..<count {
            let angle = 2 * .pi * Double(i) / Double(count)
            positions[i] = CGPoint(x: center.x + CGFloat(cos(angle))*radius,
                                   y: center.y + CGFloat(sin(angle))*radius)
        }
        return positions
    }
    
    private var resultView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Results").font(.custom("Roboto-Bold", size: 18))
            HStack(spacing: 16) {
                actionButton("Run Greedy", action: { vm.runGreedy() })
                if let gCost = vm.greedyCost { Text("Greedy: \(gCost)").font(.custom("Roboto-Regular", size: 14)) }
                
                actionButton("Run SA", action: { vm.runSA() })
                if let sCost = vm.saCost { Text("SA: \(sCost)").font(.custom("Roboto-Regular", size: 14)) }
            }
            
            if let g = vm.greedyCost, let s = vm.saCost {
                let improvement = Double(g - s)/Double(g)*100
                Text(String(format: "Improvement: %.2f%%", improvement))
                    .foregroundColor(primaryColor)
                    .font(.custom("Roboto-Medium", size: 14))
            }
        }
        .padding()
        .neoStyle()
    }
    
    private var savedProblemsView: some View {
        GroupBox {
            ScrollView {
                VStack(spacing: 8) {
                    if vm.savedProblems.isEmpty {
                        VStack(spacing: 6) {
                            Image(systemName: "tray")
                                .font(.system(size: 24))
                                .foregroundColor(.secondary)
                            Text("No saved problems yet")
                                .font(.custom("Roboto-Regular", size: 15))
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 12)
                    } else {
                        ForEach(Array(vm.savedProblems.enumerated()), id: \.element.id) { idx, problem in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Problem \(idx + 1)")
                                        .font(.custom("Roboto-Medium", size: 16))
                                    Text("n = \(problem.n)")
                                        .font(.custom("Roboto-Regular", size: 14))
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Button {
                                    withAnimation {
                                        vm.deleteSavedProblem(at: idx)
                                    }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundColor(.red)
                                        .padding(6)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 12)
                            .background(Color("PrimaryAccent").opacity(0.05))
                            .cornerRadius(10)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                vm.loadSavedProblem(at: idx)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 250)
        } label: {
            Text("Saved Problems")
                .font(.custom("Roboto-Bold", size: 16))
        }
        .neoStyle()
    }


}


#Preview {
    VisualizerView()
}
