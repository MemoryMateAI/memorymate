//
//  ContentView.swift
//  MemoryMate
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    // Newest first
    @Query(sort: \Item.timestamp, order: .reverse)
    private var items: [Item]

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    ContentUnavailableView(
                        "No Memories Yet",
                        systemImage: "photo.on.rectangle",
                        description: Text("Tap + to add your first photo memory.")
                    )
                } else {
                    ForEach(items) { item in
                        NavigationLink {
                            MemoryDetailView(item: item)     // ✅ now in scope
                        } label: {
                            MemoryRowView(item: item)        // ✅ now in scope
                        }
                    }
                    .onDelete(perform: deleteItems)
                }
            }
            .navigationTitle("MemoryMate")
            .toolbar {
                //ToolbarItem(placement: .navigationBarTrailing) {
                //    EditButton()
                //}
                
                ToolbarItem(placement: .navigationBarLeading) {
                    NavigationLink {
                        ExerciseHubView()
                    } label: {
                        Label("Exercises", systemImage: "brain.head.profile")
                    }
                    .accessibilityLabel("Exercises")
                }

                // + opens PhotoRecallView
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink {
                        PhotoRecallView()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New Photo Recall")
                }
            }
        }
    }

    private func deleteItems(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(items[index])
            }
        }
    }
}

// MARK: - Row View (thumbnail + preview)
struct MemoryRowView: View {
    let item: Item

    var body: some View {
        HStack(spacing: 12) {
            // Thumbnail
            if let data = item.thumbnailJPEG,
               let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.secondarySystemFill))
                    .frame(width: 64, height: 64)
                    .overlay(Image(systemName: "photo"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.timestamp, format: .dateTime)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(item.aiDescription)
                    .font(.body)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Detail View (photo + recall questions + hidden description)
struct MemoryDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var item: Item

    @State private var showDescription = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // Photo
                if let data = item.thumbnailJPEG,
                   let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                // Timestamp
                Text(item.timestamp, format: .dateTime)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                // ✅ Toggle button
                Button {
                    withAnimation {
                        showDescription.toggle()
                    }
                } label: {
                    Label(
                        showDescription ? "Hide Description" : "Show Description",
                        systemImage: showDescription ? "eye.slash" : "eye"
                    )
                    .font(.subheadline)
                }
                .buttonStyle(.bordered)

                // ✅ AI Description (hidden by default)
                if showDescription {
                    Text(item.aiDescription)
                        .font(.body)
                        .transition(.opacity)
                }

                Divider().padding(.vertical, 8)

                // Recall questions
                Text("General Questions")
                    .font(.title3)
                    .bold()

                Text("Answer first. The description is hidden to help with recall.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ForEach(item.questions) { qa in
                    QuestionCheckRow(qa: qa)
                        .padding(.vertical, 6)
                }
            }
            .padding()
        }
        .navigationTitle("Memory")
        .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline)
    }
}

struct QuestionCheckRow: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var qa: QuestionAnswer

    @State private var draftAnswer: String = ""
    @State private var revealHistory = false
    @State private var showClearHistoryConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            Text(qa.question)
                .font(.headline)

            TextField("Your Answer Today", text: $draftAnswer, axis: .vertical)
                .textFieldStyle(.roundedBorder)

            HStack(spacing: 12) {
                Button("Save Today’s Answer") {
                    saveAttempt()
                }
                .buttonStyle(.bordered)
                .disabled(normalize(draftAnswer).isEmpty)

                Button(revealHistory ? "Hide Saved Answer" : "Reveal Saved Answer") {
                    withAnimation { revealHistory.toggle() }
                }
                .buttonStyle(.bordered)
            }

            if revealHistory {
                // Baseline
                if let baseline = qa.savedAnswer, !normalize(baseline).isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Saved baseline:")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Text(baseline)
                            .font(.callout)
                    }
                } else {
                    Text("No baseline answer saved yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                if let savedAt = qa.savedAt {
                    Text("Baseline set: \(savedAt, format: .dateTime)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Divider().padding(.vertical, 6)

                Text("Answer History")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if qa.attempts.isEmpty {
                    Text("No previous answers yet.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    // Newest first
                    ForEach(qa.attempts.sorted(by: { $0.answeredAt > $1.answeredAt })) { attempt in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(attempt.answeredAt, format: .dateTime)
                                .font(.caption2)
                                .foregroundStyle(.secondary)

                            Text(attempt.text)
                                .font(.callout)
                        }
                        .padding(.vertical, 4)
                    }
                }
                Button("Clear Answer History", role: .destructive) {
                    showClearHistoryConfirm = true
                }
                .buttonStyle(.bordered)
                .confirmationDialog(
                    "Clear all saved answer attempts for this question?",
                    isPresented: $showClearHistoryConfirm,
                    titleVisibility: .visible
                ) {
                    Button("Clear History", role: .destructive) {
                        clearAnswerHistory()
                    }
                    Button("Cancel", role: .cancel) { }
                }
            }
        }
        .onAppear {
            draftAnswer = ""
            revealHistory = false
        }
    }

    private func saveAttempt() {
        let trimmed = draftAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // Save latest convenience fields
        qa.currentAnswer = trimmed
        qa.answeredAt = Date()

        // Append to history (newest attempt)
        let attempt = AnswerAttempt(text: trimmed, answeredAt: Date())
        qa.attempts.append(attempt)

        do {
            try modelContext.save()
            // Optionally auto-reveal after saving
            revealHistory = true
        } catch {
            print("❌ Failed to save attempt:", error)
        }
    }

    private func matches(baseline: String, current: String) -> Bool {
        normalize(baseline) == normalize(current)
    }

    private func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
    private func clearAnswerHistory() {
        // Delete each child attempt object and clear the relationship array
        for attempt in qa.attempts {
            modelContext.delete(attempt)
        }
        qa.attempts.removeAll()

        // Also clear today's answer fields
        qa.currentAnswer = ""
        qa.answeredAt = nil

        do {
            try modelContext.save()        // persist deletions and field resets
        } catch {
            print("❌ Failed to clear history:", error)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [
                Item.self,
                QuestionAnswer.self,
                AnswerAttempt.self
            ]
        )
}
