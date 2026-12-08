import FamilyControls
import SwiftUI

/// "Always allowed" for one mode or one daily limit: a count that opens the app picker, the first icons, and a note
/// that says which locks the list applies to. Owns its picker, so it can sit beside the editor's own picker.
struct AllowedAppsCard: View {
    let title: String
    let note: String
    @Binding var selection: FamilyActivitySelection
    /// Matches the cards around it: the mode editor's cards use 24, the limit editor's 20.
    var horizontalPadding: CGFloat = 20

    @Environment(\.isLocked) private var isLocked
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.glassControls) private var glass
    @State private var picking = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.sm) {
            (typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.xxs))
                                          : AnyLayout(HStackLayout())) {
                Text(title).font(.tHeadline).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button { picking = true } label: {
                    Text("\(Copy.count(selection.itemCount, "app", "apps")) ›")
                        .font(.tSubhead)
                        .foregroundStyle(Color.inkSecondary)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(title), \(Copy.count(selection.itemCount, "app", "apps"))")
            }
            let icons = Array(selection.applicationTokens.prefix(6))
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
            Text(note)
                .font(.tFootnote)
                .foregroundStyle(glass ? Color.inkSecondary : Color.inkTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 20)
        .padding(.horizontal, horizontalPadding)
        .card(padding: 0)
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onChange(of: isLocked) { _, locked in
            if locked { picking = false }
        }
    }
}
