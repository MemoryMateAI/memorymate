import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    var storagePath: String
    var aiDescription: String
    var thumbnailJPEG: Data?   // optional small thumbnail for list UI

    // ✅ New: General Questions & Answers
    @Relationship(deleteRule: .cascade)
    var questions: [QuestionAnswer]

    init(
        timestamp: Date = Date(),
        storagePath: String = "",
        aiDescription: String = "",
        thumbnailJPEG: Data? = nil,
        questions: [QuestionAnswer] = []
    ) {
        self.timestamp = timestamp
        self.storagePath = storagePath
        self.aiDescription = aiDescription
        self.thumbnailJPEG = thumbnailJPEG
        self.questions = questions
    }
}
