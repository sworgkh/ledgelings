import Foundation
import LedgelingsCore
import Testing
@testable import Ledgelings

@Suite struct ActionsSheetTests {
    @Test func everyTileHasItsOwnLetterAndAPicture() async {
        #expect(Set(ActionsTile.allCases.map(\.key)).count == ActionsTile.allCases.count)
        let pictures = await ActionIcons.pictures
        for tile in ActionsTile.allCases { #expect(pictures[tile] != nil, "\(tile) has no picture") }
    }

    @Test func tilesGreyOutWhenThereIsNothingToDo() {
        var s = ActionsState()
        #expect(ActionsTile.allCases.filter { !$0.isEnabled(in: s) } == [.flowers])
        #expect(ActionsTile.flowers.detail(in: s) == "none planted")
        s.planted = 3
        #expect(ActionsTile.flowers.title(in: s) == "CLEAR 3 FLOWERS" && ActionsTile.flowers.isEnabled(in: s))
        s.nightOff = true
        #expect(!ActionsTile.sleep.isEnabled(in: s) && ActionsTile.sleep.detail(in: s) == "night is set to 0")
        s.teaEnabled = false
        #expect(!ActionsTile.tea.isEnabled(in: s) && ActionsTile.tea.detail(in: s) == "off in settings")
    }

    @Test func whileTheyHideOnlyTheHouseAndTheNotesAndTheClockWork() {
        var s = ActionsState()
        s.hiding = true
        s.hideLeft = 299
        #expect(ActionsTile.allCases.filter { $0.isEnabled(in: s) } == [.reminder, .hide, .sleep])
        #expect(ActionsTile.hide.title(in: s) == "BRING THEM BACK" && ActionsTile.hide.detail(in: s) == "4:59 left")
    }

    @Test func theSleepTileSaysWhichWayTheClockGoes() {
        var s = ActionsState()
        s.phaseLeft = 75
        #expect(ActionsTile.sleep.title(in: s) == "PUT THEM TO SLEEP" && ActionsTile.sleep.detail(in: s) == "dusk in 1:15")
        s.isNight = true
        #expect(ActionsTile.sleep.title(in: s) == "WAKE THEM UP" && ActionsTile.sleep.detail(in: s) == "dawn in 1:15")
    }

    // The sheet opens mid-screen where the cursor is: kept see-through (OffScreen.swift).
    @MainActor @Test(.offScreen) func theShortcutBringsTheSheetUpAndPressedAgainPutsItAway() {
        let defaults = UserDefaults(suiteName: "ledgelings-actions-tests")!
        defer { defaults.removePersistentDomain(forName: "ledgelings-actions-tests") }
        let sheet = ActionsController(settings: AppSettings(defaults: defaults, keychain: Keychain(service: "ledgelings-tests")), colony: { nil }, addReminder: {})
        #expect(!sheet.isUp)
        sheet.toggle()
        #expect(sheet.isUp)
        sheet.toggle()
        #expect(!sheet.isUp)
    }

    @MainActor @Test(.offScreen) func openingTheAppAgainShowsTheSheetUnlessToldOtherwise() {
        let defaults = UserDefaults(suiteName: "ledgelings-actions-tests")!
        defer { defaults.removePersistentDomain(forName: "ledgelings-actions-tests") }
        let settings = AppSettings(defaults: defaults, keychain: Keychain(service: "ledgelings-tests"))
        let sheet = ActionsController(settings: settings, colony: { nil }, addReminder: {})
        settings.reopenShowsActions = false
        sheet.reopened()
        #expect(!sheet.isUp)
        settings.reopenShowsActions = true
        sheet.reopened()
        #expect(sheet.isUp)
        // Opened once more while it is up: it stays up, it does not blink away.
        sheet.reopened()
        #expect(sheet.isUp)
        sheet.toggle()
    }

    /// The two switches the menu keeps (talk, and hearing it) are on the sheet; every other
    /// switch and choice is in Settings, as in the menu.
    @Test func theSwitchesSayHowTheyStandAndTheLinksAreThere() {
        var s = ActionsState()
        #expect(ActionsSwitch.allCases == [.talk, .voice, .play] && ActionsLink.allCases.count == 5)
        #expect(ActionsLink.toolsTooltip(shortcut: "").contains("(K)"), "the Tools picture names its key")
        #expect(ActionsLink.chatTooltip(shortcut: "⌃⌥C") == "Chat with the creatures (C · ⌃⌥C)", "the chat picture names its keys")
        #expect(ActionsSwitch.talk.title(in: s) == "TALK ON" && ActionsSwitch.talk.isOn(in: s))
        #expect(ActionsSwitch.voice.title(in: s) == "VOICE OFF" && !ActionsSwitch.voice.isOn(in: s))
        s.talkOn = false
        #expect(ActionsSwitch.talk.title(in: s) == "TALK OFF")
        #expect(ActionsSwitch.talk.said(in: s) == "They keep quiet.")
    }

    @Test func everyGameRowAndButtonOnTheActivitiesPageSaysWhatItDoesAndItsKey() {
        for kind in Plays.Kind.allCases {
            #expect(kind.activityTip.hasPrefix("Start now: ") && kind.activityTip.hasSuffix("(\(String(kind.activityKey).uppercased()))"), "\(kind.activityTip)")
        }
        for activity in HandActivity.allCases {
            let key = String(activity.activityKey).uppercased()
            #expect(activity.activityTip(in: ActionsState()).hasSuffix("(\(key))"))
            var running = ActionsState(); running.diving = true; running.stopShortcut = "Control + Option + Q"
            #expect(activity.activityTip(in: running) == "Stop now (\(key) · Control + Option + Q)")
        }
        #expect(ActionsPage.backTip.contains("(←)") && ActionsPage.doneTip.contains("(Return)") && !ActionsPage.gamesTip.isEmpty)
    }

    @MainActor @Test func theActivitiesPageFitsTheSheetWithItsButtonsWhereTheSheetsOwnAre() {
        // Under the title (24), with 8 + 6 around the line: the rows, the line and the gap to the buttons
        // get what the main page's tiles, line and switches leave its footer, 350 points.
        let n = ActionsSheetView.activityRows
        let rows = CGFloat(n) * ActionsSheetView.activityRow + CGFloat(n - 1) * ActionsSheetView.activityGap
        #expect(rows + ActionsSheetView.activityLineHeight + ActionsSheetView.activitiesFooterGap <= 350, "\(rows)")
    }
}
