import SwiftUI
import PickmicDesign
import PickmicL10n

/// The Settings window content. Figma frame "04 · Ajustes", node "Content":
/// window width 560, side padding 24, bottom padding 24, gap 24. macOS draws the title bar.
public struct SettingsView: View {
    @Bindable private var model: AppModel
    // `State` without the attribute: the Command Line Tools have no SwiftUIMacros plugin.
    private let nativeTitleBar = State<CGFloat?>(initialValue: nil)

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: PK.Space.s6) {
            SectionTitle(
                L10n.string(.priorityTitle),
                detail: L10n.string(.priorityDetail)
            )
            ListGroup {
                ReorderableList(
                    items: model.priorityItems,
                    onMove: { offsets, destination in
                        Task { await model.movePriority(from: offsets, to: destination) }
                    },
                    row: { item, index in
                        VStack(spacing: PK.Space.s0) {
                            if index > 0 { SectionDivider() }
                            PriorityRow(
                                position: item.position, title: item.name, subtitle: item.subtitle,
                                symbol: item.symbol, isConnected: item.isConnected
                            )
                        }
                    }
                )
            }

            SectionTitle(L10n.string(.generalTitle), detail: L10n.string(.generalDetail))
            ListGroup {
                PopUpPickerRow(
                    title: L10n.string(.languageTitle),
                    detail: L10n.string(.languageDetail),
                    automaticTitle: L10n.string(.languageAutomatic),
                    options: L10n.languageChoices.map { .init(id: $0.id, title: $0.nativeName) },
                    selection: Binding(get: { model.language }, set: { model.setLanguage($0) })
                )
                SettingRow(
                    title: L10n.string(.loginTitle),
                    detail: L10n.string(.loginDetail),
                    isOn: $model.openAtLogin
                )
                SettingRow(
                    title: L10n.string(.notifyTitle),
                    detail: L10n.string(.notifyDetail),
                    isOn: $model.notifyOnSwitch
                )
                SettingRow(
                    title: L10n.string(.restoreTitle),
                    detail: L10n.string(.restoreDetail),
                    isOn: $model.restoreSystemDefaultOnDisable
                )
            }
        }
        // A new identity after a language change draws every text again in the new language.
        .id(model.languageRevision)
        .padding(.horizontal, PK.Space.s6)
        .padding(.top, TitleBarInset.top(nativeTitleBar: nativeTitleBar.wrappedValue))
        .padding(.bottom, PK.Space.s6)
        .frame(width: PK.Size.settingsWindowWidth, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        // Figma color/bg/surface. The window must not take the system (possibly light) background.
        .background(PK.Colors.bgSurface)
        .background(TitleBarHeightReader { nativeTitleBar.wrappedValue = $0 })
        .preferredColorScheme(.dark)
    }
}
