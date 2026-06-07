//
//  QuestionAnswer.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/25/26.
//

import Foundation
import SwiftData

@Model
final class QuestionAnswer {
    var question: String

    // Baseline (reference answer)
    var savedAnswer: String?
    var savedAt: Date?

    // Latest convenience fields (optional but useful)
    var currentAnswer: String?
    var answeredAt: Date?

    // ✅ NEW: full recall history
    @Relationship(deleteRule: .cascade)
    var attempts: [AnswerAttempt] = []

    init(question: String) {
        self.question = question
    }
}
