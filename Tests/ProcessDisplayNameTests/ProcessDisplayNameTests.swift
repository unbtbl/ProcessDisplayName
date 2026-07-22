import CoreFoundation
import Foundation
import Testing
@testable import ProcessDisplayName

@Suite(.serialized)
struct ProcessDisplayNameTests {
    @Test func rejectsEmptyDisplayName() {
        #expect(ProcessDisplayName.set("") == false)
    }

    @Test func rejectsDisplayNameContainingNullByte() {
        let displayName = "helper\0name"

        #expect(ProcessDisplayName.set(displayName) == false)
    }

    @Test func acceptsNonEmptyDisplayNameWithoutNullByte() {
        #expect(ProcessDisplayName.canAttemptSet("Example Helper") == true)
    }

    @Test func uiElementRegistrationInformationEnablesOnlyUIElementRole() throws {
        let bundleInformation = [
            "CustomKey": "CustomValue",
            "LSBackgroundOnly": true,
        ] as NSDictionary

        let registrationInformation = try #require(
            LaunchServicesDisplayName.registrationInformation(
                from: bundleInformation,
                applying: .uiElement
            ) as NSDictionary?
        )

        #expect(registrationInformation["CustomKey"] as? String == "CustomValue")
        #expect(registrationInformation["LSUIElement"] as? Bool == true)
        #expect(registrationInformation["LSBackgroundOnly"] == nil)
        #expect(bundleInformation["LSUIElement"] == nil)
        #expect(bundleInformation["LSBackgroundOnly"] as? Bool == true)
    }

    @Test func backgroundOnlyRegistrationInformationEnablesOnlyBackgroundRole() throws {
        let bundleInformation = [
            "CustomKey": "CustomValue",
            "LSUIElement": true,
        ] as NSDictionary

        let registrationInformation = try #require(
            LaunchServicesDisplayName.registrationInformation(
                from: bundleInformation,
                applying: .backgroundOnly
            ) as NSDictionary?
        )

        #expect(registrationInformation["CustomKey"] as? String == "CustomValue")
        #expect(registrationInformation["LSBackgroundOnly"] as? Bool == true)
        #expect(registrationInformation["LSUIElement"] == nil)
        #expect(bundleInformation["LSBackgroundOnly"] == nil)
        #expect(bundleInformation["LSUIElement"] as? Bool == true)
    }

    @Test func unchangedRegistrationInformationPreservesExistingRoles() throws {
        let bundleInformation = [
            "LSBackgroundOnly": true,
            "LSUIElement": true,
        ] as NSDictionary

        let registrationInformation = try #require(
            LaunchServicesDisplayName.registrationInformation(
                from: bundleInformation,
                applying: .unchanged
            ) as NSDictionary?
        )

        #expect(registrationInformation["LSBackgroundOnly"] as? Bool == true)
        #expect(registrationInformation["LSUIElement"] as? Bool == true)
    }

    @Test func setsDisplayNameObservedByPublicProcessAPIs() async throws {
        let displayName = ProcessDisplayNameTestSupport.uniqueDisplayName()

        try #require(ProcessDisplayName.set(displayName))
        #expect(
            try await ProcessDisplayNameTestSupport.runningApplicationDisplayName(
                eventuallyMatching: displayName
            ) == displayName
        )
        #expect(ProcessDisplayNameTestSupport.currentThreadNameFromPthread() == displayName)
        #expect(try ProcessDisplayNameTestSupport.currentThreadNameFromMachThreadInfo() == displayName)
    }

    @Test func appliesUIElementRegistrationRole() async throws {
        let displayName = ProcessDisplayNameTestSupport.uniqueDisplayName()

        try #require(
            ProcessDisplayName.set(
                displayName,
                registrationRole: .uiElement
            )
        )
        #expect(
            try await ProcessDisplayNameTestSupport.runningApplicationActivationPolicy(
                eventuallyMatching: .accessory
            ) == .accessory
        )
    }

    @Test func appliesBackgroundOnlyRegistrationRole() async throws {
        let displayName = ProcessDisplayNameTestSupport.uniqueDisplayName()

        try #require(
            ProcessDisplayName.set(
                displayName,
                registrationRole: .backgroundOnly
            )
        )
        #expect(
            try await ProcessDisplayNameTestSupport.runningApplicationActivationPolicy(
                eventuallyMatching: .prohibited
            ) == .prohibited
        )
    }
}
