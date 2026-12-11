import Testing
@testable import Translator

struct AppErrorTests {
    @Test func unknownErrorKeepsMessage() {
        let error = AppError.unknown("boom")
        #expect(error.errorDescription == "boom")
    }
}
