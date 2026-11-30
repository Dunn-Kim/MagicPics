import Foundation

/// One file in the batch and where it stands.
struct Job: Identifiable {
    enum Status {
        case waiting, working
        case done(Outcome)
        case failed(String)

        var isWaiting: Bool {
            if case .waiting = self { true } else { false }
        }

        var isFinished: Bool {
            switch self {
            case .waiting, .working: false
            case .done, .failed: true
            }
        }

        var saved: Int {
            if case let .done(.replaced(_, before, after)) = self { before - after } else { 0 }
        }
    }

    let id = UUID()
    let src: URL
    var status = Status.waiting
}
