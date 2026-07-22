public enum ProcessDisplayName {
    /// Attempts to set the name macOS shows for the current process.
    ///
    /// The update relies on private Launch Services API, so it can fail.
    /// Callers should treat failure as nonfatal and keep running with the
    /// process's normal name.
    ///
    /// - Parameters:
    ///   - displayName: The name to show in macOS process lists.
    ///   - registrationRole: The Launch Services role to apply while registering
    ///     the process. The default leaves the process's bundle information unchanged.
    ///     If a background process unexpectedly appears in the Dock after using
    ///     `ProcessDisplayName`, use `.uiElement` or `.backgroundOnly`. Choose
    ///     `.uiElement` for background GUI apps and `.backgroundOnly` for truly
    ///     invisible background processes.
    /// - Returns: `true` if macOS accepted the display-name update.
    @discardableResult
    public static func set(
        _ displayName: String,
        registrationRole: RegistrationRole = .unchanged
    ) -> Bool {
        guard canAttemptSet(displayName) else {
            return false
        }

        return LaunchServicesDisplayName.set(
            displayName,
            registrationRole: registrationRole
        )
    }

    static func canAttemptSet(_ displayName: String) -> Bool {
        return !displayName.isEmpty && !displayName.utf8.contains(0)
    }
}
