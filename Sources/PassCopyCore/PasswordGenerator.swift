import Foundation

public enum PasswordGenerator {
    public static let symbols = "!@#$%^&*-_=+?"
    static let lowercase = "abcdefghijklmnopqrstuvwxyz"
    static let uppercase = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
    static let digits = "0123456789"
    public static let lengthRange = 8...64

    public static func generate(length: Int = 20, includeSymbols: Bool = true) -> String {
        var rng = SystemRandomNumberGenerator()
        return generate(length: length, includeSymbols: includeSymbols, using: &rng)
    }

    /// Guarantees at least one character of each enabled class, then shuffles.
    public static func generate<R: RandomNumberGenerator>(length: Int, includeSymbols: Bool, using rng: inout R) -> String {
        let n = min(max(length, lengthRange.lowerBound), lengthRange.upperBound)
        let classes = [lowercase, uppercase, digits] + (includeSymbols ? [symbols] : [])
        let all = Array(classes.joined())
        var chars = classes.map { $0.randomElement(using: &rng)! }
        while chars.count < n { chars.append(all.randomElement(using: &rng)!) }
        chars.shuffle(using: &rng)
        return String(chars)
    }
}
