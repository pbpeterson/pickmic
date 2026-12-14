import SwiftUI
import PickmicDesign

/// The menu bar popover. Figma frames 01 to 03, node "Popover" (320 wide, 8 pt padding, 1 pt border).
/// The structure is the same in every state, so a state change never moves a box.
public struct MenuPopoverView: View {
    @Bindable private var model: AppModel
    private let openSettings: () -> Void
    private let openSoundSettings: () -> Void
    private let quit: () -> Void

    public init(
        model: AppModel,
        openSettings: @escaping () -> Void,
        openSoundSettings: @escaping () -> Void,
        quit: @escaping () -> Void
    ) {
        self.model = model
        self.openSettings = openSettings
        self.openSoundSettings = openSoundSettings
        self.quit = quit
    }

    public var body: some View {
        VStack(spacing: PK.Space.s0) {
            automaticRow
            SectionDivider()
            SectionHeader("Microfone")
            ForEach(model.devices) { device in
                DeviceRow(
                    title: device.name,
                    subtitle: device.subtitle,
                    symbol: device.symbol,
                    isSelected: device.isSelected,
                    isEnabled: device.status != .disconnected
                )
                .contentShape(Rectangle())
                .onTapGesture {
                    guard device.status != .disconnected else { return }
                    Task { await model.select(deviceID: device.id) }
                }
            }
            SectionDivider()
            MenuItemRow("Ajustes do Pickmic…", shortcut: "⌘,", action: openSettings)
            MenuItemRow("Ajustes de Som…", action: openSoundSettings)
            MenuItemRow("Sair do Pickmic", shortcut: "⌘Q", action: quit)
        }
        // The Figma frame has an inside 1 pt border on top of the 8 pt padding.
        .padding(PK.Space.s2 + PK.Size.dividerHeight)
        .frame(width: PK.Size.popoverWidth)
        .pickmicGlass()
        .overlay {
            RoundedRectangle(cornerRadius: PK.Radius.xl)
                .strokeBorder(PK.Colors.borderDefault, lineWidth: PK.Size.dividerHeight)
                .allowsHitTesting(false)
        }
    }

    private var automaticRow: some View {
        HStack(spacing: PK.Space.s3) {
            PickmicLogo()
                .frame(width: PK.Size.appIconInRow, height: PK.Size.appIconInRow)
            VStack(alignment: .leading, spacing: PK.Space.s0) {
                Text("Automático")
                    .font(PK.Text.heading3.font)
                    .foregroundStyle(PK.Colors.textPrimary)
                    .frame(height: PK.Text.heading3.lineHeight)
                Text(model.automaticEnabled ? "Evita microfones ruins" : "O macOS escolhe o microfone")
                    .font(PK.Text.bodyXS.font)
                    .foregroundStyle(PK.Colors.textSecondary)
                    .frame(height: PK.Text.bodyXS.lineHeight)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            Toggle("Automático", isOn: $model.automaticEnabled)
                .labelsHidden()
                .toggleStyle(PickmicSwitchStyle())
        }
        .padding(.horizontal, PK.Space.s3)
        .frame(height: PK.Size.automaticRowHeight)
    }
}
