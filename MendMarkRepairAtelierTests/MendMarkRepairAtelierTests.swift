import XCTest
@testable import MendMarkRepairAtelier

@MainActor
final class MendMarkRepairAtelierTests: XCTestCase {
    func testRepairCaseCreateEditDeleteAndPersistenceRoundTrip() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let storeURL = tempDir.appendingPathComponent("cases.json")
        let store = RepairCaseStore(fileURL: storeURL)

        var draft = RepairDraft()
        draft.garmentNickname = "Black denim jacket cuff"
        draft.damageType = .cuffFray
        draft.photoSlotFilled = true
        draft.materialSwatch = "Navy thread and inside cuff patch"
        draft.repairCardId = "loose-hem"
        draft.notes = "Fray is limited to the inside cuff edge."
        draft.aftercareNote = "Wear-test tomorrow before marking done."

        var repairCase = try store.saveDraft(draft)
        XCTAssertEqual(store.cases.count, 1)
        XCTAssertEqual(repairCase.stage, .diagnose)
        XCTAssertEqual(repairCase.photoLocalRefs, ["damage-photo-slot"])

        repairCase.stage = .stitch
        repairCase.stepNotes[.stitch] = "Update stitch note: reinforce inner seam."
        try store.update(repairCase)

        let reloaded = RepairCaseStore(fileURL: storeURL)
        XCTAssertEqual(reloaded.cases.first?.garmentNickname, "Black denim jacket cuff")
        XCTAssertEqual(reloaded.cases.first?.stage, .stitch)
        XCTAssertEqual(reloaded.cases.first?.stepNotes[.stitch], "Update stitch note: reinforce inner seam.")
        XCTAssertEqual(reloaded.cases.first?.aftercareNote, "Wear-test tomorrow before marking done.")

        try reloaded.delete(reloaded.cases[0])
        XCTAssertTrue(reloaded.cases.isEmpty)
    }

    func testForcedSaveFailureKeepsDraftRecoverable() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = RepairCaseStore(fileURL: tempDir.appendingPathComponent("cases.json"))
        var draft = RepairDraft()
        draft.garmentNickname = "Practice repair"
        store.simulateNextSaveFailure()

        XCTAssertThrowsError(try store.saveDraft(draft)) { error in
            XCTAssertEqual(error as? RepairStoreError, .forcedSaveFailure)
        }
        XCTAssertTrue(store.cases.isEmpty)
        XCTAssertEqual(store.lastErrorMessage, "Couldn’t save this repair card. Try again.")
    }

    func testAppIntentDraftParsingRequiresConfirmation() {
        let draft = AppIntentDraft.parse("new repair for black jeans frayed cuff tonight")
        XCTAssertEqual(draft.parsedDamageType, .cuffFray)
        XCTAssertEqual(draft.dueHint, "Tonight")
        XCTAssertTrue(draft.requiresConfirmation)
        let repairDraft = RepairDraft.from(intentDraft: draft)
        XCTAssertEqual(repairDraft.damageType, .cuffFray)
        XCTAssertTrue(repairDraft.notes.contains("Shortcut phrase:"))
    }

    func testPremiumDecksDoNotLockFreeCore() {
        XCTAssertTrue(RepairCard.premiumPlaceholders.allSatisfy(\.isPremium))
        XCTAssertFalse(RepairCard.starterCards.contains(where: \.isPremium))
        XCTAssertTrue(RepairCard.premiumPlaceholders.map(\.safetyNote).joined().contains("Camera, dictation, and local persistence remain free"))
    }

    func testPrivacyCopyDocumentsLocalOnlyBoundary() throws {
        let environment = ProcessInfo.processInfo.environment
        let sourceRootCandidates = [
            environment["SRCROOT"],
            environment["PROJECT_DIR"],
            FileManager.default.currentDirectoryPath,
            "/Users/wangrenzhu/work/MendMarkRepairAtelier"
        ].compactMap { candidate -> URL? in
            guard let candidate, !candidate.isEmpty else { return nil }
            return URL(fileURLWithPath: candidate)
        }
        guard let privacyRef = sourceRootCandidates
            .map({ $0.appendingPathComponent("Docs/PrivacyPolicy.md") })
            .first(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            XCTFail("Docs/PrivacyPolicy.md is missing from the source package")
            return
        }
        let privacy = try String(contentsOf: privacyRef, encoding: .utf8)
        XCTAssertTrue(privacy.contains("stored locally"))
        XCTAssertTrue(privacy.contains("does not provide a live tailor"))
        XCTAssertTrue(privacy.contains("backend sync"))
    }
}
