//
//  ExcerciseHubView.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/26/26.
//

import SwiftUI

struct ExerciseHubView: View {
    var body: some View {
        List {
            Section("In MemoryMate") {
                NavigationLink {
                    PhotoRecallView()
                } label: {
                    Label("Photo Recall", systemImage: "photo.on.rectangle")
                }
            }

            // ✅ NEW: Free Brain Games (self-hosted)
            Section("Free Brain Games") {
                NavigationLink {
                    FreeBrainGamesView()
                } label: {
                    Label("Free Brain Games", systemImage: "gamecontroller")
                }

                Text("Self-hosted cognitive games (no subscription).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Exercises")
    }
}

