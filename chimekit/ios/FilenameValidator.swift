import Foundation

enum FilenameValidator {
    struct Result {
        let isOk: Bool
        let message: String

        static let ok = Result(isOk: true, message: "Looks good.")
    }

    /// Tesla manual allows: a–z / A–Z / 0–9 / . / - / _
    static func validate(_ name: String) -> Result {
        guard !name.isEmpty else { return Result(isOk: false, message: "Enter a filename.") }

        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-")
        if name.unicodeScalars.allSatisfy({ allowed.contains($0) }) {
            return .ok
        }
        return Result(isOk: false, message: "Use only letters, numbers, . - _")
    }
}
