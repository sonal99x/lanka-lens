import SwiftUI

/// Single full-screen experience, designed for the Siri Remote focus engine.
struct GameView: View {
    @State private var game = GameViewModel(
        shuffle: !CommandLine.arguments.contains("-uiTesting")
    )

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.20, blue: 0.15),
                                    Color(red: 0.02, green: 0.07, blue: 0.10)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: 40) {
                Text("Quiz Night")
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Scoreboard(players: game.players, activeIndex: game.phase == .lobby ? nil : game.turn)

                switch game.phase {
                case .lobby:
                    LobbyView(game: game).transition(.opacity.combined(with: .scale))
                case .asking, .reveal:
                    QuestionView(game: game).transition(.opacity.combined(with: .move(edge: .trailing)))
                case .finished:
                    ResultView(game: game).transition(.opacity.combined(with: .scale))
                }
            }
            .padding(60)
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: game.phase)
    }
}

// MARK: - Scoreboard

private struct Scoreboard: View {
    let players: [Player]
    let activeIndex: Int?

    var body: some View {
        HStack(spacing: 32) {
            ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
                VStack(spacing: 6) {
                    Text(player.name).font(.title3.weight(.semibold))
                    Text("\(player.score)")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 36).padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(index == activeIndex ? Color.orange.opacity(0.85) : Color.white.opacity(0.12))
                )
                .scaleEffect(index == activeIndex ? 1.08 : 1)
                .accessibilityElement(children: .combine)
            }
        }
        .animation(.spring, value: activeIndex)
    }
}

// MARK: - Lobby

private struct LobbyView: View {
    let game: GameViewModel

    var body: some View {
        VStack(spacing: 32) {
            Text("Pass the Siri Remote around. Highest score wins!")
                .font(.title2)
                .foregroundStyle(.white.opacity(0.8))

            Button("Start game") { game.start() }
                .accessibilityIdentifier("startButton")

            HStack(spacing: 24) {
                Button("Add player") { game.addPlayer() }
                    .disabled(!game.canAddPlayer)
                    .accessibilityIdentifier("addPlayer")
                Button("Remove player") { game.removePlayer() }
                    .disabled(!game.canRemovePlayer)
            }
        }
    }
}

// MARK: - Question

private struct QuestionView: View {
    let game: GameViewModel

    var body: some View {
        if let question = game.currentQuestion {
            VStack(spacing: 36) {
                Text("\(game.currentPlayer.name), your turn")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.orange)

                Text(question.text)
                    .font(.system(size: 44, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 32), GridItem(.flexible(), spacing: 32)],
                          spacing: 32) {
                    ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                        if game.phase == .asking {
                            Button { game.answer(index) } label: {
                                optionLabel(option)
                            }
                            .buttonStyle(.card)
                            .accessibilityIdentifier("option\(index)")
                        } else {
                            optionLabel(option)
                                .background(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .fill(revealColor(for: index, correct: question.correct))
                                )
                        }
                    }
                }

                if game.phase == .reveal {
                    Button(game.questionIndex + 1 >= game.questions.count ? "See results" : "Next question") {
                        game.next()
                    }
                    .accessibilityIdentifier("nextButton")
                }
            }
        }
    }

    private func optionLabel(_ text: String) -> some View {
        Text(text)
            .font(.title2.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 90)
            .padding(.horizontal, 12)
    }

    private func revealColor(for index: Int, correct: Int) -> Color {
        if index == correct { return .green.opacity(0.75) }
        if index == game.picked { return .red.opacity(0.75) }
        return .white.opacity(0.1)
    }
}

// MARK: - Results

private struct ResultView: View {
    let game: GameViewModel

    var body: some View {
        VStack(spacing: 28) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 110))
                .foregroundStyle(.yellow)
                .symbolEffect(.bounce)
            Text(game.winners.count == 1
                 ? "\(game.winners[0].name) wins!"
                 : "It's a tie: \(game.winners.map(\.name).joined(separator: " & "))")
                .font(.system(size: 52, weight: .bold))
                .foregroundStyle(.white)
            Button("Play again") { game.restart() }
                .accessibilityIdentifier("playAgain")
        }
    }
}
