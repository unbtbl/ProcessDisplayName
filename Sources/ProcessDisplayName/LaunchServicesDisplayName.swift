import CoreFoundation
import Darwin
import Foundation

enum LaunchServicesDisplayName {
    private typealias GetCurrentApplicationASNFunction = @convention(c) () -> CFTypeRef?
    private typealias SetApplicationInformationItemFunction = @convention(c) (
        Int32,
        CFTypeRef,
        CFString,
        CFString,
        UnsafeMutablePointer<CFDictionary?>?
    ) -> OSStatus
    private typealias ApplicationCheckInFunction = @convention(c) (
        Int32,
        CFDictionary?
    ) -> CFDictionary?
    private typealias SetLaunchServicesConnectionStatusFunction = @convention(c) (
        UInt64,
        UnsafeMutableRawPointer?
    ) -> Void

    private static let applicationServicesPath =
        "/System/Library/Frameworks/ApplicationServices.framework/Versions/Current/ApplicationServices"
    private static let launchServicesBundleIdentifier = "com.apple.LaunchServices"
    private static let launchServicesSessionID: Int32 = -2
    private static let threadNameUTF8ByteLimit = 63

    /// Attempts to update the current process's display name and registration role.
    static func set(
        _ displayName: String,
        registrationRole: ProcessDisplayName.RegistrationRole
    ) -> Bool {
        guard let applicationServices = ApplicationServicesLibrary(path: applicationServicesPath) else {
            return false
        }

        return withExtendedLifetime(applicationServices) {
            setDisplayName(displayName, registrationRole: registrationRole)
        }
    }

    /// Applies the requested name and registration role through Launch Services.
    private static func setDisplayName(
        _ displayName: String,
        registrationRole: ProcessDisplayName.RegistrationRole
    ) -> Bool {
        guard
            let launchServicesBundle = CFBundleGetBundleWithIdentifier(
                makeCFString(launchServicesBundleIdentifier)
            ),
            let getCurrentApplicationASN: GetCurrentApplicationASNFunction = function(
                named: "_LSGetCurrentApplicationASN",
                in: launchServicesBundle
            ),
            let setApplicationInformationItem: SetApplicationInformationItemFunction = function(
                named: "_LSSetApplicationInformationItem",
                in: launchServicesBundle
            ),
            let applicationCheckIn: ApplicationCheckInFunction = function(
                named: "_LSApplicationCheckIn",
                in: launchServicesBundle
            ),
            let setConnectionStatus: SetLaunchServicesConnectionStatusFunction = function(
                named: "_LSSetApplicationLaunchServicesServerConnectionStatus",
                in: launchServicesBundle
            ),
            let displayNameKey = displayNameKey(in: launchServicesBundle)
        else {
            return false
        }

        guard
            let bundleInformation = CFBundleGetInfoDictionary(CFBundleGetMainBundle()),
            let registrationInformation = registrationInformation(
                from: bundleInformation,
                applying: registrationRole
            )
        else {
            return false
        }

        setConnectionStatus(0, nil)
        _ = applicationCheckIn(launchServicesSessionID, registrationInformation)

        guard let currentApplicationASN = getCurrentApplicationASN() else {
            return false
        }

        let title = makeCFString(displayName)
        let success = setApplicationInformationItem(
            launchServicesSessionID,
            currentApplicationASN,
            displayNameKey,
            title,
            nil
        ) == noErr

        if success {
            setCurrentThreadName(to: displayName)
        }

        return success
    }

    /// Returns bundle information with the requested Launch Services role applied.
    static func registrationInformation(
        from bundleInformation: CFDictionary,
        applying registrationRole: ProcessDisplayName.RegistrationRole
    ) -> CFDictionary? {
        switch registrationRole {
        case .unchanged:
            return bundleInformation
        case .uiElement:
            return registrationInformation(
                bySetting: "LSUIElement",
                andRemoving: "LSBackgroundOnly",
                from: bundleInformation
            )
        case .backgroundOnly:
            return registrationInformation(
                bySetting: "LSBackgroundOnly",
                andRemoving: "LSUIElement",
                from: bundleInformation
            )
        }
    }

    /// Copies bundle information, enables one Boolean key, and removes a conflicting key.
    private static func registrationInformation(
        bySetting enabledKey: String,
        andRemoving disabledKey: String,
        from bundleInformation: CFDictionary
    ) -> CFDictionary? {
        guard let registrationInformation = CFDictionaryCreateMutableCopy(
            kCFAllocatorDefault,
            0,
            bundleInformation
        ) else {
            return nil
        }

        let enabledKey = makeCFString(enabledKey)
        let disabledKey = makeCFString(disabledKey)
        withExtendedLifetime((enabledKey, disabledKey)) {
            CFDictionarySetValue(
                registrationInformation,
                Unmanaged.passUnretained(enabledKey).toOpaque(),
                Unmanaged.passUnretained(kCFBooleanTrue).toOpaque()
            )
            CFDictionaryRemoveValue(
                registrationInformation,
                Unmanaged.passUnretained(disabledKey).toOpaque()
            )
        }

        return registrationInformation
    }

    private static func function<Function>(named name: String, in bundle: CFBundle) -> Function? {
        guard let pointer = CFBundleGetFunctionPointerForName(bundle, makeCFString(name)) else {
            return nil
        }

        // Launch Services exposes these symbols as private C entry points.
        return unsafeBitCast(pointer, to: Function.self)
    }

    private static func displayNameKey(in bundle: CFBundle) -> CFString? {
        guard let pointer = CFBundleGetDataPointerForName(
            bundle,
            makeCFString("_kLSDisplayNameKey")
        ) else {
            return nil
        }

        guard let displayNameKey = pointer.assumingMemoryBound(to: Optional<CFString>.self).pointee else {
            return nil
        }

        return displayNameKey
    }

    private static func makeCFString(_ string: String) -> CFString {
        return string as NSString
    }

    private static func setCurrentThreadName(to displayName: String) {
        let threadName = threadNameBytes(for: displayName)
        threadName.withUnsafeBufferPointer { buffer in
            guard let baseAddress = buffer.baseAddress else {
                return
            }

            _ = pthread_setname_np(baseAddress)
        }
    }

    private static func threadNameBytes(for displayName: String) -> [CChar] {
        var bytes: [UInt8] = []

        for scalar in displayName.unicodeScalars {
            let scalarBytes = String(scalar).utf8
            guard bytes.count + scalarBytes.count <= threadNameUTF8ByteLimit else {
                break
            }

            bytes.append(contentsOf: scalarBytes)
        }

        bytes.append(0)
        return bytes.map { CChar(bitPattern: $0) }
    }

    private final class ApplicationServicesLibrary {
        private let handle: UnsafeMutableRawPointer

        init?(path: String) {
            guard let handle = dlopen(path, RTLD_LAZY | RTLD_LOCAL) else {
                return nil
            }

            self.handle = handle
        }

        deinit {
            _ = dlclose(handle)
        }
    }
}
