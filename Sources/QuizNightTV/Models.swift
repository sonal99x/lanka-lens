import Foundation

struct Player: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var score = 0
}

struct Question: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let options: [String]
    let correct: Int
}

/// Sri Lanka trivia used by the prototype.
enum QuestionBank {
    static let all: [Question] = [
        Question(text: "What is the administrative capital of Sri Lanka?",
                 options: ["Sri Jayawardenepura Kotte", "Colombo", "Kandy", "Galle"], correct: 0),
        Question(text: "Which is the highest mountain in Sri Lanka?",
                 options: ["Pidurutalagala", "Adam's Peak", "Knuckles", "Hakgala"], correct: 0),
        Question(text: "Which ancient rock fortress is a UNESCO World Heritage Site?",
                 options: ["Yapahuwa", "Polonnaruwa", "Sigiriya", "Dambulla"], correct: 2),
        Question(text: "What is the national flower of Sri Lanka?",
                 options: ["Rose", "Jasmine", "Orchid", "Blue water lily"], correct: 3),
        Question(text: "In which year did Sri Lanka gain independence?",
                 options: ["1945", "1948", "1956", "1972"], correct: 1),
        Question(text: "Which hill-country town is nicknamed \"Little England\"?",
                 options: ["Ella", "Nuwara Eliya", "Kandy", "Badulla"], correct: 1),
        Question(text: "Where is the Temple of the Tooth Relic?",
                 options: ["Anuradhapura", "Galle", "Kandy", "Jaffna"], correct: 2),
        Question(text: "Which sport is the national sport of Sri Lanka?",
                 options: ["Cricket", "Volleyball", "Elle", "Rugby"], correct: 1)
    ]
}
