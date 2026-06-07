//
//  FreeBrainGamesView.swift
//  MemoryMate
//
//  Created by Jectofer Ramirez on 2/26/26.
//

import SwiftUI

struct BrainGame: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
    let icon: String
}

struct FreeBrainGamesView: View {
    // Example free brain games; swap URLs as preferred for your audience
    private let games: [BrainGame] = [
        BrainGame(
            title: "Sudoku",
            url: URL(string: "https://sudoku.com")!,
            icon: "square.grid.3x3"
        ),
        BrainGame(
            title: "2048",
            url: URL(string: "https://play2048.co")!,
            icon: "number.square"
        ),
        BrainGame(
            title: "Minesweeper",
            url: URL(string: "https://minesweeper.online")!,
            icon: "exclamationmark.triangle"
        ),
        BrainGame(
            title: "Solitaire",
            url: URL(string: "https://www.solitr.com/")!,
            icon: "suit.spade.fill"
        ),
        BrainGame(
            title: "Hearts",
            url: URL(string: "https://cardgames.io/hearts/")!,
            icon: "suit.heart.fill"
        ),
        BrainGame(
            title: "Blackjack",
            url: URL(string: "https://www.247blackjack.com/")!,
            icon: "suit.club"
        ),
        BrainGame(
            title: "Verbal Memory",
            url: URL(string: "https://www.humanbenchmark.com/tests/verbal-memory")!,
            icon: "text.book.closed"
        )
    ]

    var body: some View {
        List(games) { game in
            NavigationLink {
                URLWebView(url: game.url)
                    .navigationTitle(game.title)
            } label: {
                Label(game.title, systemImage: game.icon)
            }
        }
        .navigationTitle("Free Brain Games")
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        FreeBrainGamesView()
    }
}
#endif

