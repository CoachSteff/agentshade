import Foundation

// Test runner for `./test.sh`. Each Tests/<Area>Tests.swift file declares one
// `func <area>Tests()` that calls `check`; add it to the list below.
nonisolated(unsafe) var failures = 0
nonisolated(unsafe) var passes = 0

func check(_ condition: @autoclosure () -> Bool, _ message: String,
           file: StaticString = #fileID, line: UInt = #line) {
    if condition() { passes += 1 } else {
        failures += 1
        print("FAIL \(file):\(line) \(message)")
    }
}

transcriptTests()
pendingTests()
displayTests()
notificationTests()
snapshotTests()
MainActor.assumeIsolated { updateCheckTests() }
renderArgumentsTests()
MainActor.assumeIsolated { settingsNavigationTests() }
MainActor.assumeIsolated { exploreFocusTests() }
shortcutTests()
feedbackTests()
MainActor.assumeIsolated { moreHarnessesTests() }
tokenTests()
MainActor.assumeIsolated { customHarnessTests() }
returnCornerTests()
quietCallsTests()
MainActor.assumeIsolated { overlayWindowTests() }
MainActor.assumeIsolated { mainMenuTests() }
folderWalkTests()
MainActor.assumeIsolated { turningTextTests() }

print("\(passes) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
