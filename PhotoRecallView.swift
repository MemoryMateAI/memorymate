import SwiftUI
import PhotosUI
import SwiftData
import FirebaseAuth
import FirebaseStorage
import FirebaseFunctions
import UIKit

// ✅ VERSION B: Saves Item + General Questions (QuestionAnswer) + Baseline answers sheet
//
// REQUIREMENTS (your models must include these fields):
//   Item: timestamp, storagePath, aiDescription, thumbnailJPEG, questions: [QuestionAnswer]
//   QuestionAnswer: question, savedAnswer, currentAnswer, savedAt, answeredAt
//
// Your app must include a model container like:
//   .modelContainer(for: [Item.self, QuestionAnswer.self])

struct PhotoRecallView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var selectedItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var statusText: String = "Select a photo to get a memory-jogging description."
    @State private var isBusy = false
    @State private var descriptionText: String = ""

    // After saving, present a sheet to capture baseline answers
    @State private var savedItem: Item?
    @State private var showQuestionsSheet = false

    private let storage = Storage.storage()
    private let functions = Functions.functions(region: "us-central1")

    // General questions every memory gets
    private let generalQuestions: [String] = [
        "Who is in this photo?",
        "Where was this taken?",
        "What what were you doing when this photo was taken?",
        "When was this photo taken?",
        "What do you remember about this memory?"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {

                    // Preview / Placeholder
                    Group {
                        if let img = selectedImage {
                            Image(uiImage: img)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 320)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .shadow(radius: 4)
                        } else {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color(.secondarySystemFill))
                                .frame(height: 220)
                                .overlay(Text("No photo selected").foregroundStyle(.secondary))
                        }
                    }

                    // Choose Photo
                    PhotosPicker(selection: $selectedItem, matching: .images) {
                        Text("Choose Photo")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.blue.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(isBusy)

                    // Get Description
                    Button {
                        Task { await describeSelectedPhotoAndSave() }
                    } label: {
                        HStack(spacing: 10) {
                            if isBusy { ProgressView() }
                            Text(isBusy ? "Working…" : "Get Description")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.green.opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(selectedImage == nil || isBusy)

                    // Status
                    Text(statusText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // Result
                    if !descriptionText.isEmpty {
                        Text("MemoryMate says:")
                            .font(.headline)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(descriptionText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Spacer(minLength: 8)
                }
                .padding()
            }
            .navigationTitle("Photo Recall")
            .onChange(of: selectedItem) { _, _ in
                Task { await loadImageFromPicker() }
            }
            .task {
                await ensureSignedIn()
            }
            .sheet(isPresented: $showQuestionsSheet) {
                if let item = savedItem {
                    BaselineQuestionsSheet(item: item)
                }
            }
        }
    }

    // MARK: - Auth
    @MainActor
    private func ensureSignedIn() async {
        if let user = Auth.auth().currentUser {
            print("✅ Already signed in. UID:", user.uid)
            return
        }
        do {
            let result = try await Auth.auth().signInAnonymously()
            print("✅ Signed in anonymously. UID:", result.user.uid)
        } catch {
            statusText = "Auth error: \(error.localizedDescription)"
            print("❌ Auth error:", error)
        }
    }

    // MARK: - Picker
    @MainActor
    private func loadImageFromPicker() async {
        guard let item = selectedItem else { return }
        isBusy = true
        defer { isBusy = false }

        do {
            if let data = try await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                selectedImage = img
                descriptionText = ""
                statusText = "Ready to describe selected photo."
                print("✅ Photo loaded from picker. Bytes:", data.count)
            } else {
                statusText = "Could not load image."
            }
        } catch {
            statusText = "Picker error: \(error.localizedDescription)"
            print("❌ Picker error:", error)
        }
    }

    // MARK: - Upload + Function call + Save Item + Attach Questions
    @MainActor
    private func describeSelectedPhotoAndSave() async {
        await ensureSignedIn()

        guard let image = selectedImage else {
            statusText = "No photo selected."
            return
        }
        guard let uid = Auth.auth().currentUser?.uid else {
            statusText = "No user session."
            return
        }

        isBusy = true
        defer { isBusy = false }

        do {
            statusText = "Preparing photo…"

            // Downsample for upload
            let uploadImage = image.mm_downsample(maxDimension: 1600)
            guard let jpegData = uploadImage.jpegData(compressionQuality: 0.75) else {
                statusText = "Could not encode image."
                return
            }

            // Thumbnail for list
            let thumbImage = image.mm_downsample(maxDimension: 320)
            let thumbData = thumbImage.jpegData(compressionQuality: 0.7)

            statusText = "Uploading photo…"

            let photoId = UUID().uuidString
            let path = "users/\(uid)/photos/\(photoId).jpg"
            let ref = storage.reference(withPath: path)

            let meta = StorageMetadata()
            meta.contentType = "image/jpeg"
            _ = try await ref.putDataAsync(jpegData, metadata: meta)

            statusText = "Calling Memory AI…"

            // JSON-safe payload for callable function
            let payload: [String: Any] = [
                "storagePath": path,
                "mimeType": "image/jpeg",
                "prompt": "Describe this photo to help jog memory. Mention key visible details, possible setting, and add 2-3 gentle recall questions."
            ]

            // ✅ Timeout wrapper so the UI won't hang forever
            let result = try await callWithTimeout(seconds: 15) {
                try await functions.httpsCallable("describePhoto").call(payload)
            }

            guard
                let data = result.data as? [String: Any],
                let text = data["description"] as? String
            else {
                statusText = "Unexpected response format."
                return
            }

            // Update UI
            descriptionText = text
            statusText = "Saving memory…"

            // ✅ Create QuestionAnswer objects for this memory
            let qas: [QuestionAnswer] = generalQuestions.map {
                QuestionAnswer(question: $0)
            }

            // ✅ Create Item with questions (must match your Item initializer)
            let newItem = Item(
                timestamp: Date(),
                storagePath: path,
                aiDescription: text,
                thumbnailJPEG: thumbData,
                questions: qas
            )

            // Insert root; SwiftData persists relationship graph
            modelContext.insert(newItem)
            try? modelContext.save()

            statusText = "Saved ✅ Now answer baseline questions."

            // Show baseline sheet
            savedItem = newItem
            showQuestionsSheet = true

        } catch {
            let ns = error as NSError
            print("❌ describeSelectedPhotoAndSave error:", error)
            print("domain:", ns.domain, "code:", ns.code)
            print("userInfo:", ns.userInfo)
            statusText = "Error: \(ns.userInfo[NSLocalizedDescriptionKey] as? String ?? error.localizedDescription)"
        }
    }

    // MARK: - Timeout helper
    private func callWithTimeout<T>(
        seconds: UInt64,
        operation: @escaping () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(nanoseconds: seconds * 1_000_000_000)
                throw NSError(
                    domain: "MemoryMate",
                    code: -1,
                    userInfo: [NSLocalizedDescriptionKey: "AI request timed out"]
                )
            }
            let first = try await group.next()!
            group.cancelAll()
            return first
        }
    }
}

// MARK: - UIImage helper (REQUIRED)
import UIKit

extension UIImage {
    func mm_downsample(maxDimension: CGFloat) -> UIImage {
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return self }

        let scale = maxDimension / maxSide
        let newSize = CGSize(
            width: size.width * scale,
            height: size.height * scale
        )

        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            self.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

// MARK: - Baseline Questions Sheet (user sets “saved answers”)
struct BaselineQuestionsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let item: Item

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Answer these once. Next time you open this memory, you can answer again and MemoryMate will compare against your saved answers.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("General Questions") {
                    ForEach(item.questions) { qa in
                        BaselineAnswerRow(qa: qa)
                    }
                }
            }
            .navigationTitle("Baseline Answers")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        try? modelContext.save()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Baseline Answer Row (creation-time only)
struct BaselineAnswerRow: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var qa: QuestionAnswer

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            Text(qa.question)
                .font(.headline)

            TextField(
                "Saved answer (baseline)",
                text: Binding(
                    get: { qa.savedAnswer ?? "" },
                    set: { newValue in
                        qa.savedAnswer = newValue
                        qa.savedAt = Date()
                        try? modelContext.save()
                    }
                ),
                axis: .vertical
            )
            .textFieldStyle(.roundedBorder)
        }
        .padding(.vertical, 6)
    }
}

