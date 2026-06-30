public enum ProcessDisplayName {
    /// Attempts to set the name macOS shows for the current process.
    ///
    /// The update relies on private Launch Services API, so it can fail.
    /// Callers should treat failure as nonfatal and keep running with the
    /// process's normal name.
    ///
    /// - Parameter displayName: The name to show in macOS process lists.
    /// - Returns: `true` if macOS accepted the display-name update.
    @discardableResult
    public static func set(_ displayName: String) -> Bool {
        guard canAttemptSet(displayName) else {
            return false
        }

        return LaunchServicesDisplayName.set(displayName)
    }

    static func canAttemptSet(_ displayName: String) -> Bool {
        return !displayName.isEmpty && !displayName.utf8.contains(0)
    }
}
