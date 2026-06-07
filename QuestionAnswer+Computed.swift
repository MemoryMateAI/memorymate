//
//  QuestionAnswer+Computed.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/25/26.
//

import Foundation

extension QuestionAnswer {
    var lastAttempt: AnswerAttempt? {
        attempts.sorted(by: { $0.answeredAt > $1.answeredAt }).first
    }

    var attemptCount: Int {
        attempts.count
    }
}
