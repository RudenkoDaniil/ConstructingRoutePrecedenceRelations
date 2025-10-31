import SwiftUI
import Charts
import PhotosUI

struct GraphsView: View {
    @ObservedObject var vm: VisualizerViewModel
    @Environment(\.dismiss) var dismiss
    
    private let accentColor = Color(hex: "#4A90E2")
    private let bgColor = Color(.systemBackground)
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    ForEach(vm.graphData) { graph in
                        VStack(spacing: 16) {
                            // Title of the graph pair
                            Text(graph.title)
                                .font(.custom("Roboto-Bold", size: 20))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // Pair of charts side-by-side
                            ChartPairView(
                                title1: "Greedy",
                                x1: graph.xValues, y1: graph.yValuesGreedy,
                                title2: "Simulated Annealing",
                                x2: graph.xValues, y2: graph.yValuesSA,
                                accentColor: accentColor
                            )
                            
                            // Save button
                            Button(action: {
                                savePairAsImage(
                                    x1: graph.xValues,
                                    y1: graph.yValuesGreedy,
                                    x2: graph.xValues,
                                    y2: graph.yValuesSA,
                                    title: graph.title
                                )
                            }) {
                                Label("Save Pair to Gallery", systemImage: "square.and.arrow.down")
                                    .font(.custom("Roboto-Medium", size: 16))
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 10)
                                    .background(accentColor)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                                    .shadow(color: accentColor.opacity(0.4), radius: 4, x: 2, y: 2)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(bgColor)
                                .shadow(color: Color.black.opacity(0.15), radius: 6, x: 4, y: 4)
                                .shadow(color: Color.white.opacity(0.7), radius: 6, x: -4, y: -4)
                        )
                    }
                }
                .padding(20)
            }
            .navigationTitle("Graphs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .font(.custom("Roboto-Medium", size: 16))
                        .foregroundColor(accentColor)
                }
            }
            .background(bgColor.ignoresSafeArea())
        }
    }
    
    // MARK: - High-res image export
    private func savePairAsImage(x1: [Double], y1: [Double], x2: [Double], y2: [Double], title: String) {
        let renderSize = CGSize(width: 2400, height: 1300) // large resolution
        
        let renderer = ImageRenderer(content:
            VStack(spacing: 40) {
                Text(title)
                    .font(.system(size: 80, weight: .bold))
                    .padding(.top, 40)
                
                HStack(spacing: 60) {
                    SingleChartView(title: "Greedy", x: x1, y: y1, accentColor: accentColor)
                        .frame(width: renderSize.width/2 - 80, height: renderSize.height - 300)
                    SingleChartView(title: "Simulated Annealing", x: x2, y: y2, accentColor: accentColor.opacity(0.8))
                        .frame(width: renderSize.width/2 - 80, height: renderSize.height - 300)
                }
            }
            .frame(width: renderSize.width, height: renderSize.height)
            .background(Color.white)
        )
        
        if let uiImage = renderer.uiImage {
            UIImageWriteToSavedPhotosAlbum(uiImage, nil, nil, nil)
        }
    }
}

// MARK: - Pair of charts side-by-side
struct ChartPairView: View {
    let title1: String
    let x1: [Double]
    let y1: [Double]
    
    let title2: String
    let x2: [Double]
    let y2: [Double]
    
    var accentColor: Color
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            SingleChartView(title: title1, x: x1, y: y1, accentColor: accentColor)
            SingleChartView(title: title2, x: x2, y: y2, accentColor: accentColor.opacity(0.8))
        }
    }
}

// MARK: - Individual chart view
struct SingleChartView: View {
    let title: String
    let x: [Double]
    let y: [Double]
    var accentColor: Color
    
    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.custom("Roboto-Medium", size: 15))
                .foregroundColor(.secondary)
            
            Chart {
                ForEach(Array(x.enumerated()), id: \.0) { index, xVal in
                    LineMark(
                        x: .value("x", xVal),
                        y: .value("y", y[index])
                    )
                    .foregroundStyle(accentColor)
                    .interpolationMethod(.catmullRom)
                }
            }
            .chartYAxisLabel("Value", position: .leading)
            .chartXAxisLabel("Parameter")
            .padding(10)
            .frame(height: 220)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 2, y: 2)
                    .shadow(color: Color.white.opacity(0.6), radius: 4, x: -2, y: -2)
            )
        }
    }
}
