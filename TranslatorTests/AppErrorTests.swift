import Testing
@testable import Translator

struct AppErrorTests {
    @Test func unknownErrorKeepsMessage() {
        let error = AppError.unknown("boom")
        #expect(error.errorDescription == "boom")
    }

    @Test func screenReadFailureMentionsReason() {
        let error = AppError.screenReadFailed("no display")
        #expect(error.errorDescription?.contains("no display") == true)
    }

    @Test func screenRecordingDeniedHasMessage() {
        #expect(AppError.screenRecordingDenied.errorDescription?.isEmpty == false)
    }
}
