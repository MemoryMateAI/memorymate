//
//  CogniFitPickerView.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/26/26.
//

import SwiftUI

struct CogniFitActivity: Identifiable {
    let id = UUID()
    let title: String
    let mode: String        // "assessmentMode" | "trainingMode" | "gameMode"
    let key: String         // activityKey
}

struct CogniFitPickerView: View {
    // Starter examples; replace keys later with CogniFit catalog values if desired
    private let activities: [CogniFitActivity] = [
        .init(title: "Mahjong (Game)", mode: "gameMode", key: "MAHJONG"),
        .init(title: "Daily Training", mode: "trainingMode", key: "DAILY_TRAINING"),
        .init(title: "Cognitive Assessment", mode: "assessmentMode", key: "COGNITIVE_ASSESSMENT")
    ]

    var body: some View {
        List(activities) { a in
            NavigationLink {
                CogniFitWebContainerView(activityMode: a.mode, activityKey: a.key)
            } label: {
                Text(a.title)
            }
        }
        .navigationTitle("CogniFit")
    }
}
