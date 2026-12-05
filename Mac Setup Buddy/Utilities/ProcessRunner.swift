//
//  ProcessRunner.swift
//  Mac Setup Buddy
//
//  Runs an external tool without blocking the main thread.
//
//  - Never goes through a shell: the executable and its arguments are passed
//    straight to Process, so nothing is re-parsed or interpolated.
//  - Output goes to a private temporary file instead of a Pipe, so a chatty
//    tool (for example `jamf policy`) can never dead-lock on a full pipe.
//  - Waits with a termination handler + continuation instead of
//    waitUntilExit(), so it is safe to await from the main actor.
//  - Enforces a timeout (SIGTERM, then SIGKILL after a grace period).
//
//  Do not pass secrets in `arguments`: argv is visible to every local user
//  through `ps`.
//

import Foundation

struct ProcessResult {
    let exitCode: Int32
    let output: String
    let timedOut: Bool
    let launchError: String?

    var succeeded: Bool {
        launchError == nil && !timedOut && exitCode == 0
    }

    /// Short, user-presentable reason for a failure.
    var failureReason: String {
        if let launchError { return launchError }
        if timedOut { return "Timed out" }
        return "Exited with code \(exitCode)"
    }
}

enum ProcessRunner {
    /// Seconds to wait after SIGTERM before sending SIGKILL.
    static let killGracePeriod: TimeInterval = 10

    static func run(
        _ executablePath: String,
        arguments: [String] = [],
        timeout: TimeInterval
    ) async -> ProcessResult {
        let fileManager = FileManager.default

        guard fileManager.isExecutableFile(atPath: executablePath) else {
            return ProcessResult(exitCode: -1, output: "", timedOut: false,
                                 launchError: "Executable not found: \(executablePath)")
        }

        let outputURL = fileManager.temporaryDirectory
            .appendingPathComponent("mac-setup-buddy-\(UUID().uuidString).log")
        guard fileManager.createFile(atPath: outputURL.path, contents: nil,
                                     attributes: [.posixPermissions: 0o600]),
              let outputHandle = try? FileHandle(forWritingTo: outputURL) else {
            return ProcessResult(exitCode: -1, output: "", timedOut: false,
                                 launchError: "Could not create a temporary output file")
        }
        defer {
            try? outputHandle.close()
            try? fileManager.removeItem(at: outputURL)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = outputHandle
        process.standardError = outputHandle

        let startedAt = Date()
        let safeTimeout = max(1, min(timeout, 24 * 60 * 60))
        var launchError: String?

        // Kill the process if it runs too long.
        let watchdog = Task {
            try? await Task.sleep(nanoseconds: UInt64(safeTimeout * 1_000_000_000))
            guard !Task.isCancelled, process.isRunning else { return }
            process.terminate()
            try? await Task.sleep(nanoseconds: UInt64(killGracePeriod * 1_000_000_000))
            if !Task.isCancelled, process.isRunning {
                kill(process.processIdentifier, SIGKILL)
            }
        }

        let exitCode: Int32 = await withCheckedContinuation { continuation in
            process.terminationHandler = { finished in
                continuation.resume(returning: finished.terminationStatus)
            }
            do {
                try process.run()
            } catch {
                process.terminationHandler = nil
                launchError = "Could not launch \(executablePath): \(error.localizedDescription)"
                continuation.resume(returning: -1)
            }
        }
        watchdog.cancel()

        let elapsed = Date().timeIntervalSince(startedAt)
        let timedOut = launchError == nil
            && process.terminationReason == .uncaughtSignal
            && elapsed >= safeTimeout

        try? outputHandle.synchronize()
        let data = (try? Data(contentsOf: outputURL)) ?? Data()
        let output = String(decoding: data, as: UTF8.self)

        return ProcessResult(exitCode: exitCode, output: output, timedOut: timedOut, launchError: launchError)
    }
}
