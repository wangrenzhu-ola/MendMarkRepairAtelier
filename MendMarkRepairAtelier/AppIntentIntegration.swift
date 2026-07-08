import Foundation
import AppIntents

public enum DamageTypeAppEnum: String, AppEnum, CaseIterable {
    case looseHem
    case missingButton
    case denimHole
    case knitSnag
    case stain
    case cuffFray

    public static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Damage Type")

    public static var caseDisplayRepresentations: [DamageTypeAppEnum: DisplayRepresentation] = [
        .looseHem: "Loose Hem",
        .missingButton: "Missing Button",
        .denimHole: "Small Denim Hole",
        .knitSnag: "Snagged Knit",
        .stain: "Stained Pocket",
        .cuffFray: "Frayed Cuff"
    ]

    public var damageType: DamageType {
        switch self {
        case .looseHem: .looseHem
        case .missingButton: .missingButton
        case .denimHole: .denimHole
        case .knitSnag: .knitSnag
        case .stain: .stain
        case .cuffFray: .cuffFray
        }
    }
}

public struct RepairCaseEntity: AppEntity, Identifiable {
    public static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Repair Case")
    public static var defaultQuery = RepairCaseEntityQuery()

    public var id: String
    public var garmentNickname: String
    public var stageTitle: String

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(garmentNickname)", subtitle: "\(stageTitle)")
    }
}

public struct RepairCaseEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [RepairCaseEntity.ID]) async throws -> [RepairCaseEntity] {
        identifiers.map { RepairCaseEntity(id: $0, garmentNickname: "Local repair card", stageTitle: "Open MendMark to confirm") }
    }

    public func suggestedEntities() async throws -> [RepairCaseEntity] {
        [RepairCaseEntity(id: "draft", garmentNickname: "Editable repair draft", stageTitle: "Requires confirmation")]
    }
}

public struct CreateRepairDraftIntent: AppIntent {
    public static var title: LocalizedStringResource = "Create Repair Draft"
    public static var description = IntentDescription("Create an editable MendMark repair draft from a dictated phrase. The app opens before anything is saved.")
    public static var openAppWhenRun = true

    @Parameter(title: "Repair phrase", requestValueDialog: "What repair should MendMark draft?")
    public var phraseText: String

    @Parameter(title: "Damage type")
    public var damageType: DamageTypeAppEnum?

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        var draft = AppIntentDraft.parse(phraseText)
        if let damageType {
            draft.parsedDamageType = damageType.damageType
        }
        PendingIntentDraftStore.shared.save(draft)
        return .result(dialog: "MendMark opened an editable repair draft. Review it before saving.")
    }
}

public struct MendMarkShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CreateRepairDraftIntent(),
            phrases: [
                "Start a repair card in \(.applicationName)",
                "Create a garment repair with \(.applicationName)",
                "Start a repair card for my jacket cuff in \(.applicationName)"
            ],
            shortTitle: "Create Repair Draft",
            systemImageName: "needle"
        )
    }
}

public final class PendingIntentDraftStore: @unchecked Sendable {
    public static let shared = PendingIntentDraftStore()
    private let key = "mendmark.pendingIntentDraft"
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func save(_ draft: AppIntentDraft) {
        if let data = try? JSONEncoder().encode(draft) {
            defaults.set(data, forKey: key)
        }
    }

    @MainActor
    public func consume() -> AppIntentDraft? {
        guard let data = defaults.data(forKey: key), let draft = try? JSONDecoder().decode(AppIntentDraft.self, from: data) else {
            return nil
        }
        defaults.removeObject(forKey: key)
        return draft
    }
}
