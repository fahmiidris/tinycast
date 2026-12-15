import Testing

@testable import Tinycast

struct InterruptionReadinessTests {
    @Test func anIdleAppCanBeInterrupted() {
        #expect(InterruptionReadiness.evaluate(AppActivity()) == nil)
    }

    private static let activities:
        [(WritableKeyPath<AppActivity, Bool> & Sendable, InterruptionReadiness.Blocker)] = [
            (\.isPaletteVisible, .paletteOpen), (\.isShowingDialog, .dialogOpen),
            (\.isRecordingHotKey, .recordingHotKey), (\.isUninstalling, .uninstalling),
            (\.isRunningExtension, .runningExtension), (\.isExpandingSnippet, .expandingSnippet)
        ]

    @Test(arguments: activities)
    func aBusyAppReportsTheActivityBlockingInterruption(
        _ flag: WritableKeyPath<AppActivity, Bool> & Sendable, _ blocker: InterruptionReadiness.Blocker
    ) {
        var activity = AppActivity()
        activity[keyPath: flag] = true
        #expect(InterruptionReadiness.evaluate(activity) == blocker)
    }

    @Test func theMostCostlyInterruptionWinsWhenSeveralAreActive() {
        var activity = AppActivity()
        activity.isPaletteVisible = true
        activity.isShowingDialog = true
        activity.isExpandingSnippet = true
        #expect(InterruptionReadiness.evaluate(activity) == .expandingSnippet)
    }
}
