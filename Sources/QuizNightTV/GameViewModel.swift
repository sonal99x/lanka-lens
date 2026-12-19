import Foundation
import Observation

/// Game state machine for Quiz Night: lobby, asking, reveal, finished.
/// Players take turns holding the Siri Remote ("pass the remote").
@MainActor
@Observable
final class GameViewModel {
    enum Phase { case lobby, asking, reveal, finished }

    static let maxPlayers = 4
    static let roundLength = 6

    var players: [Player] = [Player(name: "Player 1"), Player(name: "Player 2")]
    private(set) var phase: Phase = .lobby
    private(set) var questions: [Question] = []
    private(set) var questionIndex = 0
    private(set) var turn = 0
    private(set) var picked: Int?

    private let shuffle: Bool

    init(shuffle: Bool = true) {
        self.shuffle = shuffle
    }

    var currentQuestion: Question? {
        questions.indices.contains(questionIndex) ? questions[questionIndex] : nil
    }

    var currentPlayer: Player { players[turn] }
    var canAddPlayer: Bool { players.count < Self.maxPlayers }
    var canRemovePlayer: Bool { players.count > 1 }

    var winners: [Player] {
        let best = players.map(\.score).max() ?? 0
        return players.filter { $0.score == best }
    }

    func addPlayer() {
        guard canAddPlayer else { return }
        players.append(Player(name: "Player \(players.count + 1)"))
    }

    func removePlayer() {
        guard canRemovePlayer else { return }
        players.removeLast()
    }

    func start() {
        for index in players.indices { players[index].score = 0 }
        let pool = shuffle ? QuestionBank.all.shuffled() : QuestionBank.all
        questions = Array(pool.prefix(Self.roundLength))
        questionIndex = 0
        turn = 0
        picked = nil
        phase = .asking
    }

    func answer(_ option: Int) {
        guard phase == .asking, let question = currentQuestion else { return }
        picked = option
        if option == question.correct { players[turn].score += 10 }
        phase = .reveal
    }

    func next() {
        guard phase == .reveal else { return }
        picked = nil
        questionIndex += 1
        turn = (turn + 1) % players.count
        phase = questionIndex >= questions.count ? .finished : .asking
    }

    func restart() {
        phase = .lobby
    }
}
