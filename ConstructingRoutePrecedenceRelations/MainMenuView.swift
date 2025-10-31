//
//  MainMenuView.swift
//  EchoesoftheLostCrown
//
//  Created by Даниил on 29.10.2025.
//

import SwiftUI

struct MainMenuView: View {
    @State private var selectedView: MenuSelection? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("Головне меню")
                    .font(.largeTitle)
                    .bold()
                
                NavigationLink("🗺 Відкрити ContentView",
                               value: MenuSelection.contentView)
                    .buttonStyle(.borderedProminent)

                NavigationLink("💻 Відкрити TerminalWorks",
                               value: MenuSelection.terminalView)
                    .buttonStyle(.borderedProminent)
            }
            .navigationDestination(for: MenuSelection.self) { selection in
                switch selection {
                case .contentView:
                    VisualizerView()
                case .terminalView:
                    TerminalWorks()
                }
            }
            .padding()
        }
    }
}

enum MenuSelection: Hashable {
    case contentView
    case terminalView
}

#Preview {
    MainMenuView()
}
