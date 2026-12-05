//
//  ScriptStepRunner.swift
//  Mac Setup Buddy
//
//  Runs "script" setup steps safely.
//
//  Rules:
//  - Only files inside the allowlisted folder are run:
//      /Library/Management/MacSetupBuddy/scripts
//    (symlinks are resolved before the check).
//  - The script and the folder must be owned by root and must not be
//    writable by group or others, so a standard user cannot swap the script.
//  - The script must be a regular, executable file. It is executed directly
//    (its shebang decides the interpreter); it is never passed to `bash -c`.
//  - Inline `scriptContent` from a configuration is never executed.
//  - Every run has a timeout.
//

import Foundation

enum ScriptStepError: LocalizedError {
    case inlineScriptNotAllowed
    case missingScriptPath
    case outsideAllowedDirectory(String)
    case notFound(String)
    case insecure(String)

    var errorDescription: String? {
        switch self {
        case .inlineScriptNotAllowed:
            return "Inline scriptContent is not allowed. Deploy the script to \(ScriptStepRunner.allowedDirectory) and use scriptPath."
        case .missingScriptPath:
            return "The script step has no scriptPath."
        case .outsideAllowedDirectory(let path):
            return "\(path) is outside \(ScriptStepRunner.allowedDirectory)."
        case .notFound(let path):
            return "Script not found: \(path)"
        case .insecure(let reason):
            return "Refusing to run script: \(reason)"
        }
    }
}

enum ScriptStepRunner {
    static let allowedDirectory = "/Library/Management/MacSetupBuddy/scripts"

    /// Validate a script path. Returns the resolved path that may be executed.
    static func validatedScriptPath(for action: StepAction?) throws -> String {
        if let inline = action?.scriptContent, !inline.isEmpty {
            throw ScriptStepError.inlineScriptNotAllowed
        }
        guard let rawPath = action?.scriptPath, !rawPath.isEmpty else {
            throw ScriptStepError.missingScriptPath
        }

        let allowedRoot = URL(fileURLWithPath: allowedDirectory).resolvingSymlinksInPath().standardizedFileURL.path
        let resolved = URL(fileURLWithPath: rawPath).resolvingSymlinksInPath().standardizedFileURL.path

        guard resolved.hasPrefix(allowedRoot + "/") else {
            throw ScriptStepError.outsideAllowedDirectory(rawPath)
        }

        let fileManager = FileManager.default
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: resolved, isDirectory: &isDirectory), !isDirectory.boolValue else {
            throw ScriptStepError.notFound(rawPath)
        }

        try checkRootOwnedAndNotWritable(path: resolved, label: "script")
        try checkRootOwnedAndNotWritable(path: allowedRoot, label: "scripts folder")

        guard fileManager.isExecutableFile(atPath: resolved) else {
            throw ScriptStepError.insecure("\(rawPath) is not executable")
        }

        return resolved
    }

    /// Validate and run a script step.
    static func run(action: StepAction?, timeout: TimeInterval) async -> ProcessResult {
        let path: String
        do {
            path = try validatedScriptPath(for: action)
        } catch {
            return ProcessResult(exitCode: -1, output: "", timedOut: false, launchError: error.localizedDescription)
        }
        return await ProcessRunner.run(path, arguments: [], timeout: timeout)
    }

    private static func checkRootOwnedAndNotWritable(path: String, label: String) throws {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path) else {
            throw ScriptStepError.insecure("cannot read attributes of the \(label)")
        }

        let owner = (attributes[.ownerAccountID] as? NSNumber)?.intValue ?? -1
        guard owner == 0 else {
            throw ScriptStepError.insecure("the \(label) must be owned by root")
        }

        let permissions = (attributes[.posixPermissions] as? NSNumber)?.intValue ?? 0o777
        guard permissions & 0o022 == 0 else {
            throw ScriptStepError.insecure("the \(label) must not be writable by group or others")
        }
    }
}
