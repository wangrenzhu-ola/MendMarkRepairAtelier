import SwiftUI

struct AppView: View {
    @EnvironmentObject private var store: RepairCaseStore
    @State private var selectedCaseID: RepairCase.ID?
    @State private var draft: RepairDraft?
    @State private var showDeleteConfirmationFor: RepairCase?
    @State private var showingSimulatedFailure = false

    var body: some View {
        NavigationStack {
            TabView {
                RepairBenchHomeView(
                    draft: $draft,
                    selectedCaseID: $selectedCaseID,
                    showDeleteConfirmationFor: $showDeleteConfirmationFor,
                    showingSimulatedFailure: $showingSimulatedFailure
                )
                .tabItem { Label("Bench", systemImage: "needle") }

                RepairCardLibraryView(draft: $draft)
                    .tabItem { Label("Cards", systemImage: "square.stack.3d.up") }

                PremiumRepairDecksView()
                    .tabItem { Label("Premium", systemImage: "sparkles.rectangle.stack") }

                SettingsPrivacyView(draft: $draft)
                    .tabItem { Label("Settings", systemImage: "gearshape") }
            }
            .navigationTitle("MendMark")
            .navigationDestination(item: $selectedCaseID) { caseID in
                if let repairCase = store.cases.first(where: { $0.id == caseID }) {
                    RepairDetailView(repairCase: repairCase, selectedCaseID: $selectedCaseID, showDeleteConfirmationFor: $showDeleteConfirmationFor)
                } else {
                    MissingRepairView()
                }
            }
            .sheet(item: $draft) { draft in
                NewRepairDraftView(initialDraft: draft, selectedCaseID: $selectedCaseID)
            }
            .confirmationDialog(
                "Delete this repair card?",
                isPresented: Binding(
                    get: { showDeleteConfirmationFor != nil },
                    set: { if !$0 { showDeleteConfirmationFor = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let repairCase = showDeleteConfirmationFor {
                    Button("Delete Repair", role: .destructive) {
                        delete(repairCase)
                        showDeleteConfirmationFor = nil
                    }
                }
                Button("Keep Repair Card", role: .cancel) {
                    showDeleteConfirmationFor = nil
                }
            } message: {
                if let repairCase = showDeleteConfirmationFor {
                    Text("This permanently removes \(repairCase.garmentNickname) from this device.")
                }
            }
            .alert("Couldn’t save this repair card. Try again.", isPresented: $showingSimulatedFailure) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Your draft stays editable. You can retry, copy the note, or discard the draft.")
            }
            .task {
                if let intentDraft = PendingIntentDraftStore.shared.consume() {
                    draft = .from(intentDraft: intentDraft)
                }
            }
        }
    }

    private func delete(_ repairCase: RepairCase) {
        do {
            try store.delete(repairCase)
            if selectedCaseID == repairCase.id {
                selectedCaseID = nil
            }
        } catch {
            showingSimulatedFailure = true
        }
    }
}

private struct RepairBenchHomeView: View {
    @EnvironmentObject private var store: RepairCaseStore
    @Binding var draft: RepairDraft?
    @Binding var selectedCaseID: RepairCase.ID?
    @Binding var showDeleteConfirmationFor: RepairCase?
    @Binding var showingSimulatedFailure: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                RepairBenchHero()

                if store.cases.isEmpty {
                    EmptyRepairBenchView(draft: $draft)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Current repair cards")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(MendMarkPalette.denim)
                        ForEach(store.cases) { repairCase in
                            RepairCaseRow(repairCase: repairCase)
                                .onTapGesture { selectedCaseID = repairCase.id }
                                .contextMenu {
                                    Button("Edit Repair") { selectedCaseID = repairCase.id }
                                    Button("Delete Repair", role: .destructive) { showDeleteConfirmationFor = repairCase }
                                }
                        }
                    }
                }

                FabricTag(title: "Fast actions") {
                    VStack(alignment: .leading, spacing: 10) {
                        Button("Start Repair Card") {
                            draft = RepairDraft()
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityLabel("Start your first repair card")

                        Button("Try save failure recovery") {
                            store.simulateNextSaveFailure()
                            var failureDraft = RepairDraft()
                            failureDraft.garmentNickname = "Practice repair"
                            do {
                                _ = try store.saveDraft(failureDraft)
                            } catch {
                                showingSimulatedFailure = true
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .padding()
        }
        .background(MendMarkPalette.canvas.opacity(0.22))
        .overlay(alignment: .top) {
            if let badge = store.lastSaveBadge {
                Text(badge)
                    .font(.callout.weight(.semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(MendMarkPalette.denim, in: Capsule())
                    .foregroundStyle(.white)
                    .padding(.top, 10)
            }
        }
    }
}

private struct EmptyRepairBenchView: View {
    @Binding var draft: RepairDraft?

    var body: some View {
        FabricTag(title: "Empty repair bench") {
            VStack(alignment: .leading, spacing: 14) {
                StitchPatchIllustration()
                    .frame(maxWidth: .infinity, minHeight: 130)
                    .accessibilityLabel("Folded garment with a highlighted stitch path")
                Text("Start your first repair card")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(MendMarkPalette.denim)
                Text("Starter examples are local guides. Add your own garment, material swatch, and stitch note.")
                    .foregroundStyle(.secondary)
                Button("Start Repair Card") { draft = RepairDraft() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

private struct RepairCaseRow: View {
    let repairCase: RepairCase

    var body: some View {
        FabricTag(title: repairCase.damageType.rawValue) {
            HStack(alignment: .top, spacing: 14) {
                DamagePhotoSlot(isFilled: !repairCase.photoLocalRefs.isEmpty)
                    .frame(width: 105)
                VStack(alignment: .leading, spacing: 8) {
                    Text(repairCase.garmentNickname)
                        .font(.headline)
                    Text("Stage: \(repairCase.stage.title)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(MendMarkPalette.rust)
                    Text(repairCase.materialSwatch)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Repair card for \(repairCase.garmentNickname), stage \(repairCase.stage.title)")
    }
}

private struct NewRepairDraftView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: RepairCaseStore
    @Binding var selectedCaseID: RepairCase.ID?
    @State private var draft: RepairDraft
    @State private var errorMessage: String?

    init(initialDraft: RepairDraft, selectedCaseID: Binding<RepairCase.ID?>) {
        _draft = State(initialValue: initialDraft)
        _selectedCaseID = selectedCaseID
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Damage photo") {
                    DamagePhotoSlot(isFilled: draft.photoSlotFilled)
                    Toggle("Damage photo slot attached", isOn: $draft.photoSlotFilled)
                }

                Section("Repair details") {
                    TextField("Garment nickname", text: $draft.garmentNickname)
                    Picker("Damage type", selection: $draft.damageType) {
                        ForEach(DamageType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    TextField("Material swatch", text: $draft.materialSwatch)
                    Picker("Repair card", selection: $draft.repairCardId) {
                        ForEach(RepairCard.starterCards) { card in
                            Text(card.title).tag(card.id)
                        }
                    }
                }

                Section("Draft notes") {
                    TextEditor(text: $draft.notes)
                        .frame(minHeight: 90)
                        .accessibilityLabel("Repair draft note")
                    TextField("Aftercare note", text: $draft.aftercareNote)
                }

                if let sourcePhrase = draft.sourcePhrase {
                    Section("Shortcut draft") {
                        Text("Original phrase: \(sourcePhrase)")
                        Text("This draft is not saved until you tap Save Repair Card.")
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorMessage {
                    Section("Recovery") {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                        Text("Retry save, copy your note, or tap Discard Draft.")
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("New Repair Draft")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard Draft") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Repair Card", action: save)
                        .disabled(!draft.canSave)
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func save() {
        do {
            let repairCase = try store.saveDraft(draft)
            selectedCaseID = repairCase.id
            dismiss()
        } catch {
            errorMessage = RepairStoreError.forcedSaveFailure.localizedDescription
        }
    }
}

private struct RepairDetailView: View {
    @EnvironmentObject private var store: RepairCaseStore
    @State private var workingCase: RepairCase
    @State private var changedStage: Stage?
    @State private var errorMessage: String?
    @Binding var selectedCaseID: RepairCase.ID?
    @Binding var showDeleteConfirmationFor: RepairCase?

    init(repairCase: RepairCase, selectedCaseID: Binding<RepairCase.ID?>, showDeleteConfirmationFor: Binding<RepairCase?>) {
        _workingCase = State(initialValue: repairCase)
        _selectedCaseID = selectedCaseID
        _showDeleteConfirmationFor = showDeleteConfirmationFor
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                FabricTag(title: workingCase.damageType.rawValue) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(workingCase.garmentNickname)
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(MendMarkPalette.denim)
                        DamagePhotoSlot(isFilled: !workingCase.photoLocalRefs.isEmpty)
                        Text("Before / after rail: add a fresh wear-test photo slot when this repair reaches Done.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                StageRailView(current: workingCase.stage, changedStage: changedStage)

                FabricTag(title: "Stage note") {
                    VStack(alignment: .leading, spacing: 10) {
                        Button("Advance to \(workingCase.stage.next.title)", action: advance)
                            .buttonStyle(.borderedProminent)
                            .disabled(workingCase.stage == .done)
                        TextEditor(text: Binding(
                            get: { workingCase.stepNotes[workingCase.stage] ?? "" },
                            set: { workingCase.stepNotes[workingCase.stage] = $0 }
                        ))
                        .frame(minHeight: 90)
                        .accessibilityLabel("Update stitch note")
                        Button("Update stitch note", action: update)
                            .buttonStyle(.bordered)
                    }
                }

                FabricTag(title: "Aftercare") {
                    TextField("Aftercare note", text: $workingCase.aftercareNote, axis: .vertical)
                    Button("Save aftercare note", action: update)
                        .buttonStyle(.bordered)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                Button("Delete Repair", role: .destructive) {
                    showDeleteConfirmationFor = workingCase
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
        .background(MendMarkPalette.canvas.opacity(0.22))
        .navigationTitle("Repair Detail")
    }

    private func advance() {
        changedStage = workingCase.stage.next
        do {
            workingCase = try store.advance(workingCase)
        } catch {
            errorMessage = "Couldn’t save this repair card. Try again."
        }
    }

    private func update() {
        do {
            try store.update(workingCase)
            changedStage = workingCase.stage
            errorMessage = nil
        } catch {
            errorMessage = "Couldn’t save this repair card. Try again."
        }
    }
}

private struct RepairCardLibraryView: View {
    @Binding var draft: RepairDraft?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Repair Card Library")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(MendMarkPalette.denim)
                ForEach(RepairCard.starterCards) { card in
                    FabricTag(title: card.isPremium ? "Premium" : "Local starter example") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(card.title).font(.headline)
                            Text(card.materialHints.joined(separator: " • "))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(card.safetyNote).font(.caption)
                            Button("Use this repair card") {
                                var nextDraft = RepairDraft()
                                nextDraft.damageType = card.damageType
                                nextDraft.repairCardId = card.id
                                nextDraft.notes = card.steps.first ?? ""
                                draft = nextDraft
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
            .padding()
        }
        .background(MendMarkPalette.canvas.opacity(0.22))
    }
}

private struct PremiumRepairDecksView: View {
    @StateObject private var premiumStore = PremiumDeckStore()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Premium Repair Decks")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(MendMarkPalette.denim)
                Text(premiumStore.statusCopy)
                    .foregroundStyle(.secondary)
                Button("Unlock Premium Repair Deck") {
                    Task { await premiumStore.purchasePremiumDeck() }
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Unlock premium repair deck templates")
                Text(premiumStore.purchaseResultCopy)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(RepairCard.premiumPlaceholders) { card in
                    FabricTag(title: "Locked template") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(card.title).font(.headline)
                            Text(card.safetyNote).font(.caption)
                            Label("Unlocks extra templates and export themes only", systemImage: "lock")
                                .foregroundStyle(MendMarkPalette.rust)
                        }
                    }
                }
            }
            .padding()
        }
        .task { await premiumStore.loadProducts() }
        .background(MendMarkPalette.canvas.opacity(0.22))
    }
}

private struct SettingsPrivacyView: View {
    @Binding var draft: RepairDraft?

    var body: some View {
        Form {
            Section("Privacy") {
                Text("Repair photos, notes, material swatches, Shortcut phrases, and aftercare notes stay local on this device.")
                Text("MendMark has no login, backend sync, live tailor, community, marketplace, medical claim, legal claim, or professional safety advice in v0.1.")
            }
            Section("App Intent Help") {
                Text("Use Shortcuts or Siri with a phrase like: Start a repair card for my jacket cuff.")
                Text("MendMark creates an editable draft only. You review it before saving.")
                Button("Open sample Shortcut draft") {
                    draft = .from(intentDraft: .parse("new repair for black jeans frayed cuff tonight"))
                }
            }
            Section("Locale") {
                Text("All app copy, examples, accessibility labels, paywall copy, and privacy notes are written for English (United States).")
            }
        }
        .navigationTitle("Settings & Privacy")
    }
}

private struct MissingRepairView: View {
    var body: some View {
        ContentUnavailableView(
            "Repair card unavailable",
            systemImage: "exclamationmark.triangle",
            description: Text("This repair card may have been deleted on this device.")
        )
    }
}

extension RepairDraft: Identifiable {
    public var id: String { sourcePhrase ?? "manual-draft-\(garmentNickname)-\(damageType.rawValue)-\(repairCardId)" }
}
