import Foundation
import SwiftUI
import Combine

public enum RepairStoreError: LocalizedError, Equatable {
    case forcedSaveFailure
    case missingCase

    public var errorDescription: String? {
        switch self {
        case .forcedSaveFailure: "Couldn’t save this repair card. Try again."
        case .missingCase: "This repair card is no longer available."
        }
    }
}

@MainActor
public final class RepairCaseStore: ObservableObject {
    @Published public private(set) var cases: [RepairCase] = []
    @Published public var lastErrorMessage: String?
    @Published public var lastSaveBadge: String?
    public var forceNextSaveFailure = false

    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL? = nil) {
        let defaultURL = Self.defaultStoreURL()
        self.fileURL = fileURL ?? defaultURL
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        load()
    }

    public static func defaultStoreURL() -> URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return base.appendingPathComponent("mendmark-repair-cases.json")
    }

    public func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            cases = []
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            cases = try decoder.decode([RepairCase].self, from: data)
            lastErrorMessage = nil
        } catch {
            cases = []
            lastErrorMessage = "Couldn’t read saved repair cards. You can start a new local card."
        }
    }

    public func saveDraft(_ draft: RepairDraft) throws -> RepairCase {
        let card = RepairCase(
            garmentNickname: draft.garmentNickname,
            damageType: draft.damageType,
            photoLocalRefs: draft.photoSlotFilled ? ["damage-photo-slot"] : [],
            materialSwatch: draft.materialSwatch,
            repairCardId: draft.repairCardId,
            stepNotes: [.diagnose: draft.notes],
            aftercareNote: draft.aftercareNote
        )
        try persistMutation { cases.append(card) }
        lastSaveBadge = "Repair card saved"
        return card
    }

    public func update(_ repairCase: RepairCase) throws {
        try persistMutation {
            guard let index = cases.firstIndex(where: { $0.id == repairCase.id }) else { throw RepairStoreError.missingCase }
            var updated = repairCase
            updated.updatedAt = Date()
            cases[index] = updated
        }
        lastSaveBadge = "Repair card saved"
    }

    public func advance(_ repairCase: RepairCase) throws -> RepairCase {
        var updated = repairCase
        updated.stage = repairCase.stage.next
        try update(updated)
        return updated
    }

    public func delete(_ repairCase: RepairCase) throws {
        try persistMutation { cases.removeAll { $0.id == repairCase.id } }
        lastSaveBadge = "Repair card deleted"
    }

    public func simulateNextSaveFailure() {
        forceNextSaveFailure = true
    }

    private func persistMutation(_ mutation: () throws -> Void) throws {
        if forceNextSaveFailure {
            forceNextSaveFailure = false
            lastErrorMessage = RepairStoreError.forcedSaveFailure.localizedDescription
            throw RepairStoreError.forcedSaveFailure
        }
        let previous = cases
        do {
            try mutation()
            let folder = fileURL.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let data = try encoder.encode(cases)
            try data.write(to: fileURL, options: [.atomic])
            lastErrorMessage = nil
        } catch {
            cases = previous
            lastErrorMessage = (error as? LocalizedError)?.errorDescription ?? "Couldn’t save this repair card. Try again."
            throw error
        }
    }
}

public struct RepairDraft: Equatable {
    public var garmentNickname = ""
    public var damageType: DamageType = .looseHem
    public var photoSlotFilled = false
    public var materialSwatch = "Navy thread"
    public var repairCardId = "loose-hem"
    public var notes = ""
    public var aftercareNote = ""
    public var sourcePhrase: String?

    public var canSave: Bool {
        !garmentNickname.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public static func from(intentDraft: AppIntentDraft) -> RepairDraft {
        RepairDraft(
            garmentNickname: intentDraft.parsedGarment,
            damageType: intentDraft.parsedDamageType,
            photoSlotFilled: false,
            materialSwatch: "Thread to be confirmed",
            repairCardId: "loose-hem",
            notes: "Shortcut phrase: \(intentDraft.phraseText)",
            aftercareNote: "",
            sourcePhrase: intentDraft.phraseText
        )
    }
}
