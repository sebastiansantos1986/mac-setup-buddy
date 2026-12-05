//
//  JamfPolicyRunner.swift
//  Mac Setup Buddy
//
//  Runs Jamf Pro policies and reports their real result.
//
//  - Finds the jamf binary (/usr/local/bin/jamf or /usr/local/jamf/bin/jamf,
//    or an explicit override).
//  - Runs `jamf policy -event <trigger>` or `jamf policy -id <id>`.
//  - Waits for the real exit status, with a timeout.
//  - Treats "No policies were found" as a failure, because a missing trigger
//    means the Mac did not get the software it needs.
//  - `jamf policy` must run as root. If Mac Setup Buddy is not root, the
//    policy fails with a clear reason instead of pretending to succeed.
//

import Foundation

/// What to run: a custom event trigger or a policy ID.
/// In --policies strings and setupSteps, a trigger of the form "id:123"
/// runs policy ID 123; anything else is treated as a custom event.
enum JamfPolicyTarget {
    case event(String)
    case id(String)

    static let idPrefix = "id:"

    init(trigger: String) {
        let trimmed = trigger.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix(JamfPolicyTarget.idPrefix) {
            self = .id(String(trimmed.dropFirst(JamfPolicyTarget.idPrefix.count)))
        } else {
            self = .event(trimmed)
        }
    }

    var arguments: [String] {
        switch self {
        case .event(let name): return ["policy", "-event", name]
        case .id(let id): return ["policy", "-id", id]
        }
    }

    /// Returns an error message if the value is not safe to pass to jamf.
    var validationError: String? {
        switch self {
        case .event(let name):
            if name.isEmpty { return "Empty policy trigger" }
            if name.hasPrefix("-") { return "Invalid policy trigger: \(name)" }
            return nil
        case .id(let id):
            if id.isEmpty || !id.allSatisfy({ $0.isASCII && $0.isNumber }) {
                return "Invalid policy ID: \(id)"
            }
            return nil
        }
    }

    var displayName: String {
        switch self {
        case .event(let name): return "event \"\(name)\""
        case .id(let id): return "policy ID \(id)"
        }
    }
}

enum JamfPolicyRunner {
    static let candidatePaths = [
        "/usr/local/bin/jamf",
        "/usr/local/jamf/bin/jamf"
    ]

    /// The jamf binary to use, or nil when Jamf is not installed.
    static func locateBinary(preferred: String? = nil) -> String? {
        let fileManager = FileManager.default
        if let preferred, !preferred.isEmpty {
            return fileManager.isExecutableFile(atPath: preferred) ? preferred : nil
        }
        return candidatePaths.first { fileManager.isExecutableFile(atPath: $0) }
    }

    static func run(
        _ target: JamfPolicyTarget,
        binaryPath: String? = nil,
        timeout: TimeInterval
    ) async -> ProcessResult {
        if let validationError = target.validationError {
            return failure(validationError)
        }
        guard let jamf = locateBinary(preferred: binaryPath) else {
            return failure("The jamf binary was not found. Is this Mac enrolled in Jamf Pro?")
        }
        guard geteuid() == 0 else {
            return failure("Jamf policies must run as root. Launch Mac Setup Buddy from a Jamf policy, or use -enableLogMonitor with a root script.")
        }

        print("[Jamf] Running \(target.displayName)")
        let result = await ProcessRunner.run(jamf, arguments: target.arguments, timeout: timeout)

        if result.succeeded && result.output.contains("No policies were found") {
            return ProcessResult(exitCode: 1, output: result.output, timedOut: false,
                                 launchError: "No Jamf policy is scoped to \(target.displayName)")
        }
        print("[Jamf] \(target.displayName) finished: \(result.succeeded ? "success" : result.failureReason)")
        return result
    }

    private static func failure(_ message: String) -> ProcessResult {
        ProcessResult(exitCode: -1, output: "", timedOut: false, launchError: message)
    }
}
