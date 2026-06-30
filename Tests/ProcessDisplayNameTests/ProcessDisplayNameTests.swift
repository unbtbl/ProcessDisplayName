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
}
