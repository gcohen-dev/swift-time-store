import Testing
@testable import TimeTravelCore

@MainActor
@Suite struct TimeTravelRecorderTests {
  @Test func recordAppendsSnapshots() {
    let recorder = TimeTravelRecorder<Int>(maxCount: 10)
    recorder.record(label: "a", state: 1)
    recorder.record(label: "b", state: 2)
    #expect(recorder.snapshots.count == 2)
    #expect(recorder.snapshots.last?.state == 2)
    #expect(recorder.selectedIndex == 1)
  }

  @Test func ringBufferDropsOldest() {
    let recorder = TimeTravelRecorder<Int>(maxCount: 2)
    recorder.record(label: "a", state: 1)
    recorder.record(label: "b", state: 2)
    recorder.record(label: "c", state: 3)
    #expect(recorder.snapshots.map(\.state) == [2, 3])
    #expect(recorder.selectedIndex == 1)
  }
}
