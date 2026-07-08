import Foundation

public enum Stage: String, CaseIterable, Codable, Identifiable {
    case diagnose
    case prep
    case stitch
    case wearTest
    case done

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .diagnose: "Diagnose"
        case .prep: "Prep"
        case .stitch: "Stitch"
        case .wearTest: "Wear Test"
        case .done: "Done"
        }
    }

    public var next: Stage {
        switch self {
        case .diagnose: .prep
        case .prep: .stitch
        case .stitch: .wearTest
        case .wearTest: .done
        case .done: .done
        }
    }
}

public enum DamageType: String, CaseIterable, Codable, Identifiable {
    case looseHem = "Loose Hem"
    case missingButton = "Missing Button"
    case denimHole = "Small Denim Hole"
    case knitSnag = "Snagged Knit"
    case stain = "Stained Pocket"
    case cuffFray = "Frayed Cuff"

    public var id: String { rawValue }
}

public struct RepairCard: Identifiable, Codable, Equatable, Hashable {
    public var id: String
    public var title: String
    public var damageType: DamageType
    public var isPremium: Bool
    public var steps: [String]
    public var materialHints: [String]
    public var safetyNote: String

    public static let starterCards: [RepairCard] = [
        RepairCard(id: "loose-hem", title: "Loose Hem Starter", damageType: .looseHem, isPremium: false, steps: ["Mark the loose seam with a safety pin.", "Press the fabric flat before stitching.", "Use short backstitches inside the fold.", "Wear-test for a full day before marking done."], materialHints: ["Matching thread", "Needle", "Small scissors"], safetyNote: "Use care with needles and stop if the fabric tears."),
        RepairCard(id: "missing-button", title: "Missing Button Reset", damageType: .missingButton, isPremium: false, steps: ["Find a button close to the original size.", "Anchor thread with three small stitches.", "Wrap the shank before tying off."], materialHints: ["Button", "Thread", "Needle"], safetyNote: "Keep loose buttons away from children and pets."),
        RepairCard(id: "denim-hole", title: "Small Denim Hole Patch", damageType: .denimHole, isPremium: false, steps: ["Trim loose threads.", "Place a backing patch behind the hole.", "Stitch around the edge with small loops."], materialHints: ["Denim patch", "Heavy thread", "Pins"], safetyNote: "Avoid stitching while wearing the garment."),
        RepairCard(id: "knit-snag", title: "Snagged Knit Tuck", damageType: .knitSnag, isPremium: false, steps: ["Pull the snag gently to the inside.", "Secure it with a tiny knot.", "Steam lightly without stretching."], materialHints: ["Blunt needle", "Matching yarn"], safetyNote: "Do not cut a snag before it is secured."),
        RepairCard(id: "stained-pocket", title: "Stained Pocket Care", damageType: .stain, isPremium: false, steps: ["Blot before rubbing.", "Test cleaning on a hidden seam.", "Log the result after drying."], materialHints: ["Clean cloth", "Mild soap"], safetyNote: "Follow the garment care label first.")
    ]

    public static let premiumPlaceholders: [RepairCard] = [
        RepairCard(id: "premium-visible-mend", title: "Premium Visible Mending Labels", damageType: .denimHole, isPremium: true, steps: ["Unlock advanced label layouts."], materialHints: ["Decorative thread"], safetyNote: "Premium templates never lock core repair saving."),
        RepairCard(id: "premium-export-theme", title: "Premium Export Themes", damageType: .cuffFray, isPremium: true, steps: ["Unlock printable repair card themes."], materialHints: ["Optional"], safetyNote: "Camera, dictation, and local persistence remain free.")
    ]
}

public struct AppIntentDraft: Codable, Equatable, Identifiable {
    public var id = UUID()
    public var phraseText: String
    public var parsedGarment: String
    public var parsedDamageType: DamageType
    public var dueHint: String
    public var requiresConfirmation: Bool

    public static func parse(_ phrase: String) -> AppIntentDraft {
        let lower = phrase.lowercased()
        let type: DamageType
        if lower.contains("button") { type = .missingButton }
        else if lower.contains("hole") || lower.contains("denim") { type = .denimHole }
        else if lower.contains("snag") || lower.contains("knit") { type = .knitSnag }
        else if lower.contains("stain") || lower.contains("pocket") { type = .stain }
        else if lower.contains("cuff") || lower.contains("fray") { type = .cuffFray }
        else { type = .looseHem }

        let garment = phrase
            .replacingOccurrences(of: "start a repair card for", with: "", options: [.caseInsensitive])
            .replacingOccurrences(of: "new repair for", with: "", options: [.caseInsensitive])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return AppIntentDraft(
            phraseText: phrase,
            parsedGarment: garment.isEmpty ? "Garment from Shortcut" : garment.capitalized,
            parsedDamageType: type,
            dueHint: lower.contains("tonight") ? "Tonight" : "No due hint",
            requiresConfirmation: true
        )
    }
}

public struct RepairCase: Identifiable, Codable, Equatable {
    public var id: UUID
    public var garmentNickname: String
    public var damageType: DamageType
    public var createdAt: Date
    public var updatedAt: Date
    public var stage: Stage
    public var photoLocalRefs: [String]
    public var materialSwatch: String
    public var repairCardId: String
    public var stepNotes: [Stage: String]
    public var aftercareNote: String
    public var premiumTemplateId: String?

    public init(
        id: UUID = UUID(),
        garmentNickname: String,
        damageType: DamageType,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        stage: Stage = .diagnose,
        photoLocalRefs: [String] = [],
        materialSwatch: String,
        repairCardId: String,
        stepNotes: [Stage: String] = [:],
        aftercareNote: String = "",
        premiumTemplateId: String? = nil
    ) {
        self.id = id
        self.garmentNickname = garmentNickname
        self.damageType = damageType
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.stage = stage
        self.photoLocalRefs = photoLocalRefs
        self.materialSwatch = materialSwatch
        self.repairCardId = repairCardId
        self.stepNotes = stepNotes
        self.aftercareNote = aftercareNote
        self.premiumTemplateId = premiumTemplateId
    }

    public static let sample = RepairCase(
        garmentNickname: "Black denim jacket cuff",
        damageType: .cuffFray,
        stage: .prep,
        photoLocalRefs: ["damage-photo-slot"],
        materialSwatch: "Navy thread and inside cuff patch",
        repairCardId: "loose-hem",
        stepNotes: [.diagnose: "Fray is limited to the inside cuff edge.", .prep: "Press flat and pin a narrow fold."],
        aftercareNote: "Wear-test tomorrow before marking done."
    )
}
