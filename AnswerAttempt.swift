//
//  AnswerAttempt.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/25/26.
//

import SwiftData
import Foundation

@Model
final class AnswerAttempt {
    var text: String
    var answeredAt: Date

    init(text: String, answeredAt: Date = .now) {
        self.text = text
        self.answeredAt = answeredAt
    }
}
