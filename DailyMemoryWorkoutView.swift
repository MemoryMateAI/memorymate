//
//  DailyMemoryWorkoutView.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/25/26.
//

import SwiftUI
import SwiftData

struct DailyMemoryWorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Item.timestamp, order: .reverse)
    private var items: [Item]

    // MARK: - Workout State
    @State private var workoutItems: [Item] = []
    @State private var currentIndex: Int = 0
    @State private var draftAnswer: String = ""
    @State private var completed: Bool = false

    private let workoutCount = 3   // number of memories per workout

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                // MARK: - Header
                VStack(spacing: 4) {
                    Text("Daily Memory Workout")
                        .font(.title2)
                        .bold()

                    Text("A 3‑minute recall exercise")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top)

                // MARK: - Progress
                if !completed {
                    ProgressView(
                        value: Double(currentIndex + 1),
                        total: Double(workoutItems.count)
                    )
                    .padding(.horizontal)

                    Text("Memory \(currentIndex + 1) of \(workoutItems.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                // MARK: - Workout Content
                if completed {
                    completionView
                } else if let item = currentItem {
                    workoutCard(for: item)
                } else {
                    Text("No memories available yet.")
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        // dismiss if presented modally
                    }
                }
            }
            .onAppear {
                prepareWorkout()
            }
        }
    }

    // MARK: - Current Item
    private var currentItem: Item? {
        guard currentIndex < workoutItems.count else { return nil }
        return workoutItems[currentIndex]
    }

    // MARK: - Workout Card
    private func workoutCard(for item: Item) -> some View {
        VStack(alignment: .leading, spacing: 16) {

            // Photo
            if let data = item.thumbnailJPEG,
               let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }

            // Question (use first question for now)
            if let question = item.questions.first {
                Text(question.question)
                    .font(.headline)

                TextField(
                    "Your Answer Today",
                    text: $draftAnswer,
                    axis: .vertical
                )
                .textFieldStyle(.roundedBorder)
            }

            HStack {
                Button("Submit Answer") {
                    saveAnswerAndAdvance()
                }
                .buttonStyle(.borderedProminent)
                .disabled(draftAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button("Skip") {
                    advance()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - Completion View
    private var completionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "brain.head.profile")
                .font(.system(size: 48))
                .foregroundStyle(.green)

            Text("Workout Complete!")
                .font(.title2)
                .bold()

            Text("Nice job showing up for your memory today.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
    }

    // MARK: - Logic
    private func prepareWorkout() {
        workoutItems = Array(items.prefix(workoutCount))
        currentIndex = 0
        completed = workoutItems.isEmpty
    }

    private func saveAnswerAndAdvance() {
        guard let item = currentItem,
              let question = item.questions.first else {
            advance()
            return
        }

        let trimmed = draftAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Save as attempt (if you added AnswerAttempt)
        question.currentAnswer = trimmed
        question.answeredAt = Date()

        try? modelContext.save()

        advance()
    }

    private func advance() {
        draftAnswer = ""
        currentIndex += 1

        if currentIndex >= workoutItems.count {
            completed = true
        }
    }
}
