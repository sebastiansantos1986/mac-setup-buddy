//
//  LocalAccountCreator.swift
//  Mac Setup Buddy
//
//  Creates the local macOS account after the user has signed in.
//
//  Security model:
//  - The password is handed to OpenDirectory in-process
//    (ODRecord.changePassword). It is never placed in a command string,
//    in argv, in AppleScript source, or in a log line.
//  - Account creation needs root. Mac Setup Buddy is expected to be launched
//    as root by a Jamf policy or a LaunchDaemon. If it is not running as
//    root, account creation fails closed with a clear error instead of
//    prompting for an admin password through AppleScript.
//  - Accounts are created as standard users unless the configuration
//    explicitly asks for an admin account.
//
//  Remaining step (documented in the README): move this into a privileged
//  helper registered with SMAppService.daemon and talk to it over XPC, so the
//  UI itself no longer needs to run as root. The secure token for FileVault is
//  granted at first login through the MDM Bootstrap Token.
//

import Foundation
import OpenDirectory

enum LocalAccountError: LocalizedError {
    case notRunningAsRoot
    case invalidUsername(String)
    case emptyPassword
    case accountExists(String)
    case directoryError(String)
    case homeDirectoryFailed(String)

    var errorDescription: String? {
        switch self {
        case .notRunningAsRoot:
            return "Local account creation requires Mac Setup Buddy to run as root (launch it from a Jamf policy or LaunchDaemon)."
        case .invalidUsername(let name):
            return "\"\(name)\" is not a valid local account name."
        case .emptyPassword:
            return "A password is required to create the local account."
        case .accountExists(let name):
            return "A local account named \"\(name)\" already exists. Please contact IT support."
        case .directoryError(let message):
            return "Could not create the local account: \(message)"
        case .homeDirectoryFailed(let message):
            return "The account was created, but its home folder could not be prepared: \(message)"
        }
    }
}

enum LocalAccountCreator {

    /// Derive a local short name from an email address or IdP login.
    /// "sebastian.santos@example.com" -> "sebastian.santos"
    static func shortName(from login: String) -> String {
        let base = login.split(separator: "@").first.map(String.init) ?? login
        return base.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// macOS short names: start with a letter or underscore, then letters,
    /// digits, '.', '_' or '-'; at most 32 characters.
    static func isValidShortName(_ name: String) -> Bool {
        name.range(of: "^[a-z_][a-z0-9._-]{0,31}$", options: .regularExpression) != nil
    }

    static func createAccount(
        login: String,
        fullName: String,
        password: String,
        accountType: UserCreationConfig.AccountType,
        shell: String = "/bin/zsh"
    ) async throws -> String {
        guard geteuid() == 0 else { throw LocalAccountError.notRunningAsRoot }

        let name = shortName(from: login)
        guard isValidShortName(name) else { throw LocalAccountError.invalidUsername(name) }
        guard !password.isEmpty else { throw LocalAccountError.emptyPassword }

        let node: ODNode
        do {
            node = try ODNode(session: ODSession.default(), type: ODNodeType(kODNodeTypeLocalNodes))
        } catch {
            throw LocalAccountError.directoryError(error.localizedDescription)
        }

        if (try? node.record(withRecordType: kODRecordTypeUsers, name: name, attributes: nil)) != nil {
            throw LocalAccountError.accountExists(name)
        }

        let uid = try await nextAvailableUID()
        let home = "/Users/\(name)"
        let displayName = fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? name : fullName

        let attributes: [AnyHashable: Any] = [
            kODAttributeTypeFullName: [displayName],
            kODAttributeTypeUniqueID: [String(uid)],
            kODAttributeTypePrimaryGroupID: ["20"],   // staff
            kODAttributeTypeUserShell: [shell],
            kODAttributeTypeNFSHomeDirectory: [home]
        ]

        let record: ODRecord
        do {
            record = try node.createRecord(withRecordType: kODRecordTypeUsers, name: name, attributes: attributes)
        } catch {
            throw LocalAccountError.directoryError(error.localizedDescription)
        }

        do {
            // Root may set the initial password on the local node without the old one.
            try record.changePassword(nil, toPassword: password)

            if accountType == .admin {
                let adminGroup = try node.record(withRecordType: kODRecordTypeGroups, name: "admin", attributes: nil)
                try adminGroup.addMemberRecord(record)
                try adminGroup.synchronize()
            }

            try record.synchronize()
        } catch {
            // Do not leave a half-configured account behind.
            try? record.delete()
            throw LocalAccountError.directoryError(error.localizedDescription)
        }

        let homeResult = await ProcessRunner.run("/usr/sbin/createhomedir", arguments: ["-c", "-u", name], timeout: 120)
        guard homeResult.succeeded else {
            throw LocalAccountError.homeDirectoryFailed(homeResult.failureReason)
        }

        print("[LocalAccount] Created \(accountType.rawValue) account: \(name)")
        return name
    }

    /// First free UID at or above 501, read from the local directory.
    private static func nextAvailableUID() async throws -> Int {
        let result = await ProcessRunner.run("/usr/bin/dscl", arguments: [".", "-list", "/Users", "UniqueID"], timeout: 30)
        guard result.succeeded else {
            throw LocalAccountError.directoryError("Could not read existing user IDs (\(result.failureReason))")
        }

        let used = Set(result.output
            .split(separator: "\n")
            .compactMap { line in line.split(separator: " ", omittingEmptySubsequences: true).last.flatMap { Int($0) } })

        var candidate = 501
        while used.contains(candidate) { candidate += 1 }
        return candidate
    }
}
