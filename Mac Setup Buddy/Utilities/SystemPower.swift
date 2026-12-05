//
//  SystemPower.swift
//  Mac Setup Buddy
//
//  Shut down / restart without `sudo` or "with administrator privileges".
//
//  - Running as root (Jamf policy / LaunchDaemon): call /sbin/shutdown directly.
//  - Running as the console user: ask System Events, which goes through the
//    normal loginwindow flow (apps get a chance to save, no password prompt).
//

import Foundation

enum SystemPowerAction {
    case shutDown
    case restart

    fileprivate var systemEventsCommand: String {
        switch self {
        case .shutDown: return "shut down"
        case .restart: return "restart"
        }
    }

    fileprivate var shutdownFlag: String {
        switch self {
        case .shutDown: return "-h"
        case .restart: return "-r"
        }
    }
}

enum SystemPower {
    /// Returns nil on success, or an error message to show the user.
    static func perform(_ action: SystemPowerAction) async -> String? {
        if geteuid() == 0 {
            let result = await ProcessRunner.run("/sbin/shutdown", arguments: [action.shutdownFlag, "now"], timeout: 30)
            return result.succeeded ? nil : "Could not \(action.systemEventsCommand): \(result.failureReason)"
        }

        let result = await ProcessRunner.run(
            "/usr/bin/osascript",
            arguments: ["-e", "tell application \"System Events\" to \(action.systemEventsCommand)"],
            timeout: 30
        )
        return result.succeeded ? nil : "Could not \(action.systemEventsCommand). Please use the Apple menu instead."
    }
}
