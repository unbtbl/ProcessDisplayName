extension ProcessDisplayName {
    /// The Launch Services role to apply while registering the current process.
    public enum RegistrationRole: Sendable {
        /// Uses the current process's bundle information without changing its role.
        case unchanged

        /// Registers the process as a UI element that can show windows without appearing in the Dock.
        case uiElement

        /// Registers the process as background-only, without Dock or normal user-interface activation.
        case backgroundOnly
    }
}
