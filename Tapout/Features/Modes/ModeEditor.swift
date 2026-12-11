import FamilyControls
import SwiftUI

/// Create or edit a mode, per the edit view in design/screens/Modes.dc.html. Read-only while locked.
struct ModeEditor: View {
    let model: AppModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.isLocked) private var isLocked
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.glassControls) private var glass
    @State private var draft: Mode
    @State private var times: [LockTime]
    @State private var picking = false
    @State private var confirmingDelete = false

    init(model: AppModel, mode: Mode) {
        self.model = model
        var mode = mode
        // A mode saved before modes had their own list starts from the starter list.
        if mode.allowed == nil { mode.allowed = model.alwaysAllowed }
        _draft = State(initialValue: mode)
        _times = State(initialValue: mode.schedules.map(LockTime.init))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.sm) {
                header
                if isLocked { LockedBanner() }
                nameField.padding(.vertical, Space.md)
                Group {
                    blockCard
                    AllowedAppsCard(title: "Always allowed", note: Self.allowedNote, selection: allowedBinding,
                                    horizontalPadding: Space.lg)
                    whenCard
                    unlockCard
                }
                .disabled(isLocked)
                if model.isSaved(draft) && !isLocked { deleteButton }
            }
            .padding(.horizontal, Space.lg)
            .padding(.vertical, Space.md)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background { GlassPageBackground(tone: tone, isOn: glass).ignoresSafeArea() }
        .familyActivityPicker(isPresented: $picking, selection: $draft.selection)
        .confirmationDialog("Delete \(storedName)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                guard !isLocked else { return }
                if model.deleteMode(id: draft.id) { dismiss() }
            }
        }
        .presentationDetents([.large])
        .presentationCornerRadius(Radius.sheet)
        .onChange(of: isLocked) { _, locked in
            if locked {
                confirmingDelete = false
                picking = false
            }
        }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Text("Cancel")
                    .font(.tBody)
                    .foregroundStyle(Color.inkSecondary)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            Spacer()
            if glass {
                LivingOrb(tone: tone, ring: isLocked ? 1 : 0, size: 72)
            } else {
                OrbView(tone: .slate, size: 44)
            }
            Spacer()
            Button(action: save) {
                Text("Save")
                    .font(.tHeadline)
                    .foregroundStyle(Color.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .disabled(!canSave)
            .opacity(canSave ? 1 : 0.45)
        }
    }

    static let allowedNote = "Never blocked while this mode is on: tag locks, timer locks and its schedule. Other modes keep their own list."

    private var allowedBinding: Binding<FamilyActivitySelection> {
        Binding(get: { draft.allowed ?? FamilyActivitySelection() }, set: { draft.allowed = $0 })
    }

    /// Ember while locked, as everywhere. Only the glass look uses it.
    private var tone: OrbTone { isLocked ? .ember : .slate }

    /// Footnotes need the stronger ink over the glow.
    private var footnoteInk: Color { glass ? .inkSecondary : .inkTertiary }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            SectionLabel(text: "Name")
            TextField("Name", text: $draft.name, prompt: Text("Mode name").foregroundStyle(Color.inkTertiary))
                .textInputAutocapitalization(.words)
                .font(.tLargeTitle)
                .foregroundStyle(Color.ink)
                .submitLabel(.done)
                .disabled(isLocked)
        }
    }

    private var blockCard: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            // The count goes under the title at accessibility sizes, so "0 apps" stays on one line.
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                                          : AnyLayout(HStackLayout())) {
                Text("Block").font(.tHeadline).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { picking = true } label: {
                    Text("\(ModeText.apps(draft)) ›")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            let icons = Array(draft.selection.applicationTokens.prefix(6))
            if !icons.isEmpty {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.xs), count: 6), spacing: Space.xs) {
                    ForEach(icons, id: \.self) { token in
                        Label(token)
                            .labelStyle(.iconOnly)
                            .frame(maxWidth: .infinity)
                            .aspectRatio(1, contentMode: .fit)
                            .background(Color.surface2, in: RoundedRectangle(cornerRadius: Radius.sm, style: .continuous))
                    }
                }
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, Space.lg)
        .card(padding: 0)
    }

    /// Any number of times, each with its own start, end and days.
    private var whenCard: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            HStack {
                Text("When").font(.tHeadline).foregroundStyle(Color.ink)
                Spacer()
                if times.isEmpty { Text("Manual").font(.numberSmall).foregroundStyle(Color.inkSecondary) }
            }
            ForEach($times) { $time in
                timeRow($time)
                Rectangle().fill(Color.surface2).frame(height: 1).accessibilityHidden(true)
            }
            Button(action: addTime) {
                Label(times.isEmpty ? "Set a time" : "Add another time", systemImage: "plus")
                    .font(.tSubhead)
                    .foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Text(whenFootnote)
                .font(.tFootnote)
                .foregroundStyle(footnoteInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, Space.lg)
        .card(padding: 0)
    }

    private func timeRow(_ time: Binding<LockTime>) -> some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: Space.xs) {
                // At accessibility sizes the two times stack; side by side they're wider than the screen.
                (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xs))
                                              : AnyLayout(HStackLayout(spacing: Space.xs))) {
                    DatePicker("Starts", selection: time.start, displayedComponents: .hourAndMinute).labelsHidden()
                    if !typeSize.isAccessibilitySize { Text("–").foregroundStyle(Color.inkSecondary).accessibilityHidden(true) }
                    DatePicker("Ends", selection: time.end, displayedComponents: .hourAndMinute).labelsHidden()
                }
                Spacer(minLength: 0)
                Button {
                    times.removeAll { $0.id == time.wrappedValue.id }
                } label: {
                    Image(systemName: "xmark.circle.fill").font(.system(size: 20)).foregroundStyle(Color.inkTertiary)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove this time")
            }
            DayChips(days: time.days)
        }
    }

    private func addTime() {
        Haptics.select()
        times.append(LockTime(ModeSchedule(days: ModeSchedule.weekdays, start: 9 * 60, end: 17 * 60)))
    }

    private var whenFootnote: String {
        if times.isEmpty { return "Set a time to lock on a schedule." }
        if times.contains(where: \.days.isEmpty) { return "Pick days for each time, or remove it." }
        if !schedules.allSatisfy(\.isRunnable) { return "Each time needs at least \(ModeSchedule.minimumDuration) minutes." }
        if !fitsScheduleLimit { return "Up to \(ModeActivity.limit) times can lock on a schedule, across all modes." }
        return "Locks at the start. Stays locked until you tap a tag."
    }

    /// A schedule past DeviceActivity's limit would be saved but never lock, so it can't be saved.
    private var fitsScheduleLimit: Bool {
        var mode = draft
        mode.schedules = schedules
        return ModeActivity.fits(mode, in: model.modes)
    }

    private var unlockCard: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Text("Unlock at").font(.tHeadline).foregroundStyle(Color.ink)
            if model.places.isEmpty {
                Text("Pair a place to choose where this mode unlocks.")
                    .font(.tFootnote)
                    .foregroundStyle(footnoteInk)
            } else {
                FlowLayout {
                    ForEach(model.places) { place in
                        ChoiceChip(title: place.name, isOn: draft.unlockPlaces.contains(place.uid)) {
                            if draft.unlockPlaces.contains(place.uid) {
                                draft.unlockPlaces.remove(place.uid)
                            } else {
                                draft.unlockPlaces.insert(place.uid)
                            }
                        }
                    }
                }
                Text(draft.unlockPlaces.isEmpty ? "Any of your places unlocks this mode." : "Only these places unlock this mode.")
                    .font(.tFootnote)
                    .foregroundStyle(footnoteInk)
            }
        }
        .padding(.vertical, 20)
        .padding(.horizontal, Space.lg)
        .card(padding: 0)
    }

    private var deleteButton: some View {
        Button(role: .destructive) { confirmingDelete = true } label: {
            Text("Delete mode")
                .font(.tBody)
                .foregroundStyle(Color.danger)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .disabled(model.modes.count <= 1)
        .opacity(model.modes.count <= 1 ? 0.45 : 1)
        .padding(.top, Space.md)
    }

    /// The saved name, so a blanked draft name doesn't read "Delete ?".
    private var storedName: String {
        model.modes.first { $0.id == draft.id }?.name ?? draft.name
    }

    private var schedules: [ModeSchedule] { times.map(\.schedule) }

    private var canSave: Bool {
        let named = !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return !isLocked && named && schedules.allSatisfy { $0.isRunnable && !$0.days.isEmpty } && fitsScheduleLimit
    }

    private func save() {
        guard !isLocked else { return }
        var mode = draft
        mode.schedules = schedules
        model.save(mode)
        if !mode.schedules.isEmpty { Task { await NoticePermission.request() } }
        Haptics.select()
        dismiss()
    }
}

/// One time being edited. The pickers work on dates, a schedule on minutes.
private struct LockTime: Identifiable {
    let id = UUID()
    var days: Set<Int>
    var start: Date
    var end: Date

    init(_ schedule: ModeSchedule) {
        days = schedule.days
        start = ClockMinutes.date(schedule.start)
        end = ClockMinutes.date(schedule.end)
    }

    var schedule: ModeSchedule {
        ModeSchedule(days: days, start: ClockMinutes.minutes(of: start), end: ClockMinutes.minutes(of: end))
    }
}

#if DEBUG
#Preview("Editor · dark") {
    let model = DemoData.previewModel()
    return ModeEditor(model: model, mode: model.activeMode).preferredColorScheme(.dark)
}

#Preview("Editor · light") {
    let model = DemoData.previewModel()
    return ModeEditor(model: model, mode: model.activeMode).preferredColorScheme(.light)
}

#Preview("Editor · new") {
    let model = DemoData.previewModel()
    return ModeEditor(model: model, mode: model.newMode()).preferredColorScheme(.dark)
}

#Preview("Editor · locked") {
    let model = DemoData.previewModel()
    return ModeEditor(model: model, mode: model.activeMode)
        .environment(\.isLocked, true)
        .preferredColorScheme(.dark)
}
#endif
