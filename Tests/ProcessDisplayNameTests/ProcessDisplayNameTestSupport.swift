import AppKit
import Darwin
import Testing

enum ProcessDisplayNameTestSupport {
    static func uniqueDisplayName() -> String {
        return "PDN\(getpid())"
    }

    static func runningApplicationDisplayName(eventuallyMatching expectedDisplayName: String) async throws -> String? {
        var lastDisplayName: String?

        for _ in 0..<20 {
            let application = NSRunningApplication(processIdentifier: getpid())
            lastDisplayName = application?.localizedName

            if lastDisplayName == expectedDisplayName {
                return lastDisplayName
            }

            try await Task.sleep(for: .milliseconds(50))
        }

        return lastDisplayName
    }

    /// Waits for AppKit to report the expected activation policy for the test process.
    static func runningApplicationActivationPolicy(
        eventuallyMatching expectedPolicy: NSApplication.ActivationPolicy
    ) async throws -> NSApplication.ActivationPolicy? {
        var lastPolicy: NSApplication.ActivationPolicy?

        for _ in 0..<20 {
            let application = NSRunningApplication(processIdentifier: getpid())
            lastPolicy = application?.activationPolicy

            if lastPolicy == expectedPolicy {
                return lastPolicy
            }

            try await Task.sleep(for: .milliseconds(50))
        }

        return lastPolicy
    }

    static func currentThreadNameFromPthread() -> String {
        var buffer = [CChar](repeating: 0, count: 64)
        let result = pthread_getname_np(pthread_self(), &buffer, buffer.count)

        guard result == 0 else {
            return ""
        }

        return stringFromNullTerminatedBytes(buffer)
    }

    static func currentThreadNameFromMachThreadInfo() throws -> String {
        let thread = mach_thread_self()
        defer {
            mach_port_deallocate(mach_task_self_, thread)
        }

        var threadInfo = thread_extended_info()
        var wordCount = mach_msg_type_number_t(
            MemoryLayout<thread_extended_info>.stride / MemoryLayout<natural_t>.stride
        )

        let result = withUnsafeMutablePointer(to: &threadInfo) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(wordCount)) {
                thread_info(
                    thread,
                    thread_flavor_t(THREAD_EXTENDED_INFO),
                    $0,
                    &wordCount
                )
            }
        }

        try #require(result == KERN_SUCCESS)

        return withUnsafeBytes(of: threadInfo.pth_name) { bytes in
            let characters = Array(bytes.bindMemory(to: CChar.self))
            return stringFromNullTerminatedBytes(characters)
        }
    }

    fileprivate static func stringFromNullTerminatedBytes(_ bytes: [CChar]) -> String {
        let characters = bytes.prefix { $0 != 0 }
        let codeUnits = characters.map { UInt8(bitPattern: $0) }

        return String(decoding: codeUnits, as: UTF8.self)
    }
}
