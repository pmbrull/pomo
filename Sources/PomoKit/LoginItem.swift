import Foundation

/// The file in `~/Library/LaunchAgents` that makes macOS open pomo when somebody logs in.
///
/// The newer way, `SMAppService`, refuses an app without a paid Apple certificate, and pomo has none: it is
/// built on the Mac that installs it (ADR-0004).
public struct LoginItem: Equatable, Sendable {
    public let label: String
    public let executable: String

    public init(label: String, executable: String) {
        self.label = label
        self.executable = executable
    }

    public var fileName: String {
        "\(label).plist"
    }

    public func contents() throws -> Data {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .xml
        return try encoder.encode(LoginFile(label: label, programArguments: [executable]))
    }

    /// Whether this file opens this very copy of pomo, and not one that was moved or deleted since.
    public func matches(_ file: Data) -> Bool {
        let saved = try? PropertyListDecoder().decode(LoginFile.self, from: file)
        return saved?.label == label && saved?.programArguments == [executable]
    }
}

/// The names are macOS's, see `man launchd.plist`.
private struct LoginFile: Codable {
    let label: String
    let programArguments: [String]
    var runAtLoad = true
    var processType = "Interactive"
    var limitLoadToSessionType = "Aqua"

    enum CodingKeys: String, CodingKey {
        case label = "Label"
        case programArguments = "ProgramArguments"
        case runAtLoad = "RunAtLoad"
        case processType = "ProcessType"
        case limitLoadToSessionType = "LimitLoadToSessionType"
    }
}
