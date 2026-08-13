import Testing

@testable import TimeTravelCore

@MainActor
@Suite struct TimeTravelExportTests {
  @Test func exportIncludesStepCountActionsAndDiffs() {
    let recorder = TimeTravelRecorder<Int>()
    recorder.record(label: "first", state: 1)
    recorder.record(label: "second", state: 2)

    let text = recorder.exportText()

    #expect(text.contains("Steps recorded: 2"))
    #expect(text.contains("action: first"))
    #expect(text.contains("action: second"))
    #expect(text.contains("STEP 1/2"))
    #expect(text.contains("STEP 2/2"))
  }

  @Test func exportHandlesEmptySession() {
    let recorder = TimeTravelRecorder<Int>()
    #expect(recorder.exportText().contains("no actions recorded"))
  }
}
