import FamilyControls
import SwiftUI

/// Add or edit a daily limit: name, apps, the daily limit, the usual time (for "time saved") and the pass length.
/// A change that loosens a limit, and removing one, start tomorrow.
struct LimitEditor: View {
    let limits: LimitsModel
    let isNew: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isLocked) private var isLocked
    @State private var draft: DailyLimit
    @State private var picking = false
    @State private var confirmingRemove = false
    @State private var savedForTomorrow = false

    init(limits: LimitsModel, limit: DailyLimit, isNew: Bool) {
        self.limits = limits
        self.isNew = isNew
        // A limit saved before limits had their own list, or a new one, starts from the starter list.
        _draft = State(initialValue: limits.engine.store.resolved(limit))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.md) {
                header
                if isLocked { LockedBanner() }
                nameField
                Group {
                    appsCard
                    AllowedAppsCard(title: "Never limited", note: Self.allowedNote,
                                    selection: Binding(get: { draft.allowed ?? FamilyActivitySelection() },
                                                       set: { draft.allowed = $0 }))
                    stepperCard(title: "Daily limit", value: $draft.limitMinutes, range: DailyLimit.limitRange,
                                note: "After this much use today, the apps close until midnight.")
                    stepperCard(title: "Usual time", value: $draft.usualMinutes, range: DailyLimit.usualRange,
                                note: "About how long you spend on these apps a day now. Time saved is counted from it.")
                    passCard
                }
                .disabled(isLocked)
                if !isNew && !isLocked { removeButton }
            }
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.md)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Color.bg.ignoresSafeArea())
        .familyActivityPicker(isPresented: $picking, selection: $draft.selection)
        .confirmationDialog("Remove \(draft.name)?", isPresented: $confirmingRemove, titleVisibility: .visible) {
            Button("Remove from tomorrow", role: .destructive) {
                limits.remove(draft.id)
                dismiss()
            }
        } message: {
            Text("The limit keeps working today.")
        }
        .alert("Starts tomorrow", isPresented: $savedForTomorrow) {
            Button("OK") { dismiss() }
        } message: {
            Text("This change gives more time, so it starts tomorrow. Today's limit stays.")
        }
        .presentationDetents([.large])
        .presentationCornerRadius(Radius.sheet)
        .onChange(of: isLocked) { _, locked in
            if locked { picking = false }
        }
    }

    static let allowedNote = "Not counted toward this limit and never closed by it. Each limit keeps its own list; allowing more starts tomorrow."

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Text("Cancel").font(.tBody).foregroundStyle(Color.inkSecondary)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            Spacer()
            Text(isNew ? "New limit" : "Edit limit").font(.tHeadline).foregroundStyle(Color.ink)
            Spacer()
            Button(action: save) {
                Text("Save").font(.tHeadline).foregroundStyle(Color.ink)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .disabled(!canSave)
            .opacity(canSave ? 1 : 0.45)
        }
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            SectionLabel(text: "Name")
            TextField("Name", text: $draft.name, prompt: Text("Social").foregroundStyle(Color.inkTertiary))
                .textInputAutocapitalization(.words)
                .font(.tLargeTitle)
                .foregroundStyle(Color.ink)
                .submitLabel(.done)
                .disabled(isLocked)
        }
    }

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            HStack {
                Text("Apps").font(.tHeadline).foregroundStyle(Color.ink)
                Spacer()
                Button { picking = true } label: {
                    Text("\(LimitText.apps(draft)) ›").font(.tSubhead).foregroundStyle(Color.inkSecondary)
                        .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Text("Choose apps you can live without, like social apps. Don't limit Phone, Messages or Maps.")
                .font(.tFootnote)
                .foregroundStyle(Color.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private func stepperCard(title: String, value: Binding<Int>, range: ClosedRange<Int>, note: String) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Stepper(value: value, in: range, step: DailyLimit.step) {
                HStack {
                    Text(title).font(.tHeadline).foregroundStyle(Color.ink)
                    Spacer()
                    Text(LimitText.minutes(value.wrappedValue)).font(.tBody.monospacedDigit()).foregroundStyle(Color.ink)
                }
            }
            .accessibilityValue(LimitText.minutes(value.wrappedValue))
            Text(note).font(.tFootnote).foregroundStyle(Color.inkTertiary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private var passCard: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            Text("Limit pass opens for").font(.tHeadline).foregroundStyle(Color.ink)
            HStack(spacing: Space.xs) {
                ForEach(DailyLimit.passLengths, id: \.self) { minutes in
                    ChoiceChip(title: "\(minutes) min", isOn: draft.passMinutes == minutes, fillsWidth: true) {
                        draft.passMinutes = minutes
                    }
                }
            }
            Text("\(LimitPasses.perWeek) limit passes a week, apart from your emergency passes.")
                .font(.tFootnote).foregroundStyle(Color.inkTertiary).fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private var removeButton: some View {
        Button(role: .destructive) { confirmingRemove = true } label: {
            Text("Remove limit").font(.tBody).foregroundStyle(Color.emberInk)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(.top, Space.md)
    }

    private var canSave: Bool {
        !isLocked && !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !draft.isEmpty
    }

    private func save() {
        guard canSave else { return }
        var limit = draft
        limit.name = limit.name.trimmingCharacters(in: .whitespacesAndNewlines)
        Haptics.select()
        if limits.save(limit) == .tomorrow {
            savedForTomorrow = true
        } else {
            dismiss()
        }
    }
}
