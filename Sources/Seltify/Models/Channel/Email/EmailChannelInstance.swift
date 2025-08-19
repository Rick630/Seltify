import Foundation
import Vapor
import SwiftSMTP

// The configuration struct remains the same, no changes needed here.
struct EmailConfig: Codable {
    let hostname: String
    let port: Int
    let username: String
    let password: String
    let fromName: String?
    let toEmail: String

    enum CodingKeys: String, CodingKey {
        case hostname, port, username, password
        case fromName = "from_name"
        case toEmail = "to_email"
    }
}

// A custom error type to wrap any errors from the SMTP library for cleaner propagation.
enum SwiftSmtpError: Error, LocalizedError {
    case sendingFailed(String)

    var errorDescription: String? {
        switch self {
        case .sendingFailed(let reason):
            return "Failed to send email via SwiftSMTP: \(reason)"
        }
    }
}

// The final implementation of the email channel using Kitura/Swift-SMTP.
struct EmailChannelInstance: ChannelInstance {
    private let config: EmailConfig

    // The initializer is unchanged. It parses the JSON configuration string.
    init(config: String) {
        guard let data = config.data(using: .utf8),
              let emailConfig = try? JSONDecoder().decode(EmailConfig.self, from: data) else {
            fatalError("Invalid Email/SMTP configuration format")
        }
        self.config = emailConfig
    }

    // The 'send' method, fulfilling the ChannelInstance protocol.
    func send(req: Request, title: String, message: String) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            let smtp = SMTP(hostname: config.hostname, email: config.username, password: config.password, port: Int32(config.port))
            let from = Mail.User(name: config.username, email: config.fromName ?? "Selify")
            let to = Mail.User(name: config.toEmail, email: config.toEmail)
            let mail = Mail(from: from, to: [to], subject: title, text: message)
            smtp.send(mail) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }
}

