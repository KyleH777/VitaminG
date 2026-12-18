import Foundation

// MARK: - AppLinks

/// Public web pages the app links to. Always build URLs with `URL(string:)` + `if let`.
enum AppLinks {
    static let privacyPolicyURLString = "https://kyleh777.github.io/VitaminG/privacy.html"
    static let termsURLString = "https://kyleh777.github.io/VitaminG/terms.html"

    /// The one support / contact / report inbox. Use this everywhere an address is shown or mailed.
    static let supportEmail = "VitaminG.info@gmail.com"
}
