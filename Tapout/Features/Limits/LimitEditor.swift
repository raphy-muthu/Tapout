import FamilyControls
import ManagedSettings
import SwiftUI

/// Add or edit a daily limit: name, apps, the daily limit, the usual time (for "time saved") and the pass length.
/// A change that loosens a limit, and removing one, start tomorrow.
struct LimitEditor: View {
    let limits: LimitsModel
    let isNew: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isLocked) private var isLocked
    @Environment(\.dynamicTypeSize) private var typeSize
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
                    if !draft.selection.applicationTokens.isEmpty { perAppCard }
                    stepperCard(title: draft.ownLimits.isEmpty ? "Daily limit" : "Shared daily limit",
                                value: $draft.limitMinutes, range: DailyLimit.limitRange,
                                note: draft.ownLimits.isEmpty
                                    ? "After this much use today, the apps close until midnight. You get a warning 5 minutes before."
                                    : "For the apps without their own time, together. After this much use today, they close until midnight. You get a warning 5 minutes before.")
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
            TextField("Name", text: $draft.name, prompt: Text("Name").foregroundStyle(Color.inkTertiary))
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

    /// Each chosen app: shares the daily limit, or has its own time.
    private var perAppCard: some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text("Time per app").font(.tHeadline).foregroundStyle(Color.ink)
            ForEach(Array(draft.selection.applicationTokens), id: \.self) { token in
                appRow(token)
                    .padding(.vertical, Space.xxs)
            }
            Text("An app with its own time is counted on its own and closes when its time is up. The rest share the daily limit.")
                .font(.tFootnote)
                .foregroundStyle(Color.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }

    private func appRow(_ token: ApplicationToken) -> some View {
        let own = draft.ownLimits.first { $0.token == token }
        return (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                                             : AnyLayout(HStackLayout(spacing: Space.xs))) {
            Label(token).labelStyle(.titleAndIcon).font(.tSubhead).foregroundStyle(Color.ink).lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let own {
                HStack(spacing: Space.xs) {
                    Stepper(value: minutes(for: own.id), in: DailyLimit.limitRange, step: DailyLimit.step) {
                        Text(LimitText.minutes(own.minutes)).font(.tSubhead.monospacedDigit()).foregroundStyle(Color.ink)
                    }
                    .fixedSize()
                    .accessibilityValue(LimitText.minutes(own.minutes))
                    Button {
                        draft.appLimits = draft.ownLimits.filter { $0.token != token }
                    } label: {
                        Image(systemName: "xmark.circle.fill").font(.system(size: 20)).foregroundStyle(Color.inkTertiary)
                            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Share the daily limit")
                }
            } else {
                HStack(spacing: Space.xs) {
                    Text("Shared").font(.tFootnote).foregroundStyle(Color.inkTertiary)
                    Button {
                        draft.appLimits = draft.ownLimits + [AppLimit(token: token, minutes: draft.limitMinutes)]
                    } label: {
                        Text("Set time").font(.tSubhead).foregroundStyle(Color.ink)
                            .padding(.horizontal, Space.sm)
                            .frame(minHeight: 36)
                            .background(Color.surface2, in: Capsule(style: .continuous))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func minutes(for id: UUID) -> Binding<Int> {
        Binding(get: { draft.ownLimits.first { $0.id == id }?.minutes ?? draft.limitMinutes },
                set: { value in
                    var own = draft.ownLimits
                    if let index = own.firstIndex(where: { $0.id == id }) { own[index].minutes = value }
                    draft.appLimits = own
                })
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
        // For the "5 minutes left" warning.
        Task { await NoticePermission.request() }
        if limits.save(limit) == .tomorrow {
            savedForTomorrow = true
        } else {
            dismiss()
        }
    }
}
