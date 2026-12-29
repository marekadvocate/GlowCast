import SwiftUI
import GlowCastCore

// MARK: - Palette

private struct PaletteColor: Identifiable {
    let id: String  // hex
    let name: String
    var hex: String { id }
}

private let basicPalette: [PaletteColor] = [
    // Reds
    .init(id: "ff3b30", name: "Red"),
    .init(id: "ff6b5e", name: "Salmon"),
    .init(id: "b3001b", name: "Dark Red"),
    // Oranges
    .init(id: "ff9500", name: "Orange"),
    .init(id: "ff7a00", name: "Deep Orange"),
    .init(id: "ffb86c", name: "Peach"),
    // Yellows
    .init(id: "ffcc00", name: "Yellow"),
    .init(id: "ffe066", name: "Light Yellow"),
    // Amber / Gold
    .init(id: "e8a33d", name: "Amber"),
    // Greens
    .init(id: "34c759", name: "Green"),
    .init(id: "30d158", name: "Mint Green"),
    .init(id: "1b5e20", name: "Dark Green"),
    .init(id: "a8e6a1", name: "Light Green"),
    // Teals / Cyans
    .init(id: "00c7be", name: "Mint"),
    .init(id: "30b0c7", name: "Teal"),
    .init(id: "06b6d4", name: "Cyan"),
    .init(id: "0e7490", name: "Dark Cyan"),
    // Blues
    .init(id: "5ac8fa", name: "Light Blue"),
    .init(id: "007aff", name: "Blue"),
    .init(id: "0a3d91", name: "Dark Blue"),
    // Indigos / Purples
    .init(id: "5856d6", name: "Indigo"),
    .init(id: "4b0082", name: "Deep Purple"),
    .init(id: "af52de", name: "Purple"),
    .init(id: "c77dff", name: "Lavender"),
    // Pinks / Magentas
    .init(id: "ff2d55", name: "Pink"),
    .init(id: "ff5fa2", name: "Hot Pink"),
    .init(id: "ff00aa", name: "Magenta"),
    // Whites / Neutrals
    .init(id: "ffffff", name: "White"),
    .init(id: "ffe4b5", name: "Warm White"),
    .init(id: "f5f5f0", name: "Cool White"),
]

// MARK: - Helpers

extension Color {
    init(_ c: GlowCastCore.RGBColor) {
        self.init(.sRGB, red: Double(c.r) / 255, green: Double(c.g) / 255, blue: Double(c.b) / 255)
    }

    /// Best-effort hex from a SwiftUI Color via NSColor.
    var rgbHex: String {
        let ns = NSColor(self).usingColorSpace(.sRGB) ?? .black
        // Clamp to [0,1]: wide-gamut/P3 colors can map outside sRGB and would
        // otherwise crash `UInt8(>255)` or `UInt8(<0)`.
        func byte(_ c: CGFloat) -> UInt8 { UInt8((min(1, max(0, c)) * 255).rounded()) }
        return GlowCastCore.RGBColor(r: byte(ns.redComponent),
                                     g: byte(ns.greenComponent),
                                     b: byte(ns.blueComponent)).hexString
    }
}

// MARK: - Root view

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    private var colorBinding: Binding<Color> {
        Binding(
            get: { Color(model.settings.color) },
            set: { model.settings.colorHex = $0.rgbHex }
        )
    }

    var body: some View {
        // No ScrollView: a fixed-width VStack sizes the popover to its content.
        VStack(spacing: 0) {
            StatusHeader()
                .environmentObject(model)

            Divider().opacity(0.5)

            PowerAndHeroSection(colorBinding: colorBinding)
                .environmentObject(model)

            Divider().opacity(0.5)

            ColorPaletteSection()
                .environmentObject(model)

            Divider().opacity(0.5)

            ControlsSection(colorBinding: colorBinding)
                .environmentObject(model)

            Divider().opacity(0.5)

            FooterSection()
                .environmentObject(model)
        }
        .frame(width: 320)
        .background(.regularMaterial)
    }
}

// MARK: - Status header

private struct StatusHeader: View {
    @EnvironmentObject var model: AppModel

    private var dotColor: Color {
        if model.needsPermission { return .orange }
        return model.deviceConnected ? .green : .gray
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 7, height: 7)
                    .shadow(color: dotColor.opacity(0.6), radius: 3)

                Text(model.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if model.needsPermission {
                VStack(alignment: .leading, spacing: 4) {
                    Button {
                        PermissionManager.openInputMonitoringSettings()
                    } label: {
                        Label("Open Input Monitoring Settings", systemImage: "lock.shield")
                            .font(.caption)
                            .frame(maxWidth: .infinity)
                    }
                    .controlSize(.small)
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)

                    Text("After enabling, unplug & replug the mic.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - Power + hero

private struct PowerAndHeroSection: View {
    @EnvironmentObject var model: AppModel
    let colorBinding: Binding<Color>

    private var currentColor: Color {
        Color(model.settings.color)
    }

    var body: some View {
        HStack(spacing: 12) {
            // Color hero circle
            Circle()
                .fill(LinearGradient(stops: [
                    .init(color: currentColor, location: 0.5),
                    .init(color: Color(model.settings.lowerColor), location: 0.5),
                ], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
                .overlay(
                    Circle()
                        .stroke(.white.opacity(0.25), lineWidth: 1)
                )
                .shadow(color: currentColor.opacity(0.5), radius: 8)
                .overlay(
                    // Dim overlay when off
                    Circle()
                        .fill(Color.black.opacity(model.settings.isOn ? 0 : 0.45))
                        .animation(.easeInOut(duration: 0.2), value: model.settings.isOn)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("GlowCast")
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(model.settings.mode.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Prominent power toggle
            Toggle(isOn: $model.settings.isOn) {
                EmptyView()
            }
            .toggleStyle(.switch)
            .controlSize(.regular)
            .tint(.green)
            .help(model.settings.isOn ? "Turn lighting off" : "Turn lighting on")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

// MARK: - Color palette

private struct ColorPaletteSection: View {
    @EnvironmentObject var model: AppModel

    // 8 columns
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 8)

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Colors", icon: "paintpalette")

            Picker("Zone", selection: $model.colorZone) {
                Text("Both").tag(ColorZone.both)
                Text("Upper").tag(ColorZone.upper)
                Text("Lower").tag(ColorZone.lower)
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(basicPalette) { entry in
                    ColorSwatch(entry: entry)
                        .environmentObject(model)
                }
            }

            CustomColorPicker()
                .environmentObject(model)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - Custom color

/// Inline hue/saturation field plus a hex box. It stays inside the popover, so no
/// separate color panel can steal focus and close it. Brightness has its own slider.
private struct CustomColorPicker: View {
    @EnvironmentObject var model: AppModel
    @State private var hexText = ""
    @FocusState private var hexFocused: Bool

    private var shownHex: String {
        model.settings.hex(for: model.colorZone) ?? model.settings.colorHex
    }

    var body: some View {
        HStack(spacing: 8) {
            GeometryReader { geo in
                let hs = (GlowCastCore.RGBColor(hex: shownHex) ?? .black).hueSaturation
                ZStack {
                    LinearGradient(colors: (0...6).map { Color(hue: Double($0) / 6, saturation: 1, brightness: 1) },
                                   startPoint: .leading, endPoint: .trailing)
                    LinearGradient(colors: [.white.opacity(0), .white], startPoint: .top, endPoint: .bottom)
                    Circle()
                        .strokeBorder(.white, lineWidth: 2)
                        .shadow(radius: 1)
                        .frame(width: 12, height: 12)
                        .position(x: hs.hue * geo.size.width, y: (1 - hs.saturation) * geo.size.height)
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
                    // Stop short of 1: hue 1 wraps to red and would jump the marker left.
                    let hue = min(0.999, max(0, drag.location.x / geo.size.width))
                    let sat = 1 - min(1, max(0, drag.location.y / geo.size.height))
                    hexFocused = false
                    model.pickColor(GlowCastCore.RGBColor(hue: hue, saturation: sat, value: 1).hexString)
                })
            }
            .frame(height: 44)
            .help("Drag to pick any color")

            TextField("Hex", text: $hexText)
                .textFieldStyle(.roundedBorder)
                .font(.caption.monospaced())
                .frame(width: 70)
                .focused($hexFocused)
                .onSubmit(applyHex)
                .help("Type a hex color and press Return")
        }
        .onAppear { hexText = "#" + shownHex }
        .onChange(of: shownHex) { hexText = "#" + $0 }
    }

    private func applyHex() {
        if let color = GlowCastCore.RGBColor(hex: hexText) { model.pickColor(color.hexString) }
        hexText = "#" + shownHex   // tidy valid input, undo invalid input
    }
}

private struct ColorSwatch: View {
    @EnvironmentObject var model: AppModel
    let entry: PaletteColor

    @State private var isHovered = false

    private var isSelected: Bool {
        model.settings.hex(for: model.colorZone)?.lowercased() == entry.hex.lowercased()
            && model.settings.mode == .solid
    }

    private var swatchColor: Color {
        Color(GlowCastCore.RGBColor(hex: entry.hex) ?? .black)
    }

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                model.pickColor(entry.hex)
            }
        } label: {
            ZStack {
                Circle()
                    .fill(swatchColor)

                if isSelected {
                    Circle()
                        .strokeBorder(.white, lineWidth: 2)
                    Image(systemName: "checkmark")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(radius: 1)
                }
            }
            .frame(width: 26, height: 26)
            .shadow(color: swatchColor.opacity(isHovered ? 0.6 : 0.3), radius: isHovered ? 5 : 3)
            .scaleEffect(isHovered ? 1.1 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHovered)
        }
        .buttonStyle(.plain)
        .help(entry.name)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Controls (mode grid, brightness, speed, presets)

private struct ControlsSection: View {
    @EnvironmentObject var model: AppModel
    let colorBinding: Binding<Color>

    private var brightnessBinding: Binding<Double> {
        Binding(
            get: { Double(model.settings.brightness) },
            set: { model.settings.brightness = Int($0) }
        )
    }

    private var speedBinding: Binding<Double> {
        Binding(
            get: { Double(model.settings.speed) },
            set: { model.settings.speed = Int($0) }
        )
    }

    /// Show speed only for modes that are animated (not solid color).
    private var showSpeed: Bool {
        model.settings.mode != .solid
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Mode grid
            ModeGridSection()
                .environmentObject(model)

            // Brightness slider
            SliderRow(
                icon: "sun.max.fill",
                label: "Brightness",
                value: brightnessBinding,
                range: 0...100,
                valueLabel: "\(model.settings.brightness)%"
            )

            // Speed slider — only for animated, non-audio-driven modes
            if showSpeed {
                SliderRow(
                    icon: "hare.fill",
                    label: "Speed",
                    value: speedBinding,
                    range: 0...100,
                    valueLabel: "\(model.settings.speed)%"
                )
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.95).combined(with: .opacity),
                    removal: .opacity
                ))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .animation(.easeInOut(duration: 0.2), value: model.settings.mode)
    }
}

// MARK: - Mode grid

private struct ModeGridSection: View {
    @EnvironmentObject var model: AppModel

    // 4 columns
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionLabel(title: "Mode", icon: "sparkles")

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(LightingMode.allCases, id: \.self) { mode in
                    ModeChip(mode: mode)
                        .environmentObject(model)
                }
            }
        }
    }
}

private struct ModeChip: View {
    @EnvironmentObject var model: AppModel
    let mode: LightingMode

    @State private var isHovered = false

    private var isSelected: Bool { model.settings.mode == mode }

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                model.settings.mode = mode
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                    .frame(height: 18)
                Text(mode.displayName)
                    .font(.system(size: 9, weight: isSelected ? .semibold : .regular))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isSelected ? .white : (isHovered ? .primary : .secondary))
            .padding(.vertical, 6)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected
                          ? AnyShapeStyle(Color.accentColor)
                          : AnyShapeStyle(Color.primary.opacity(isHovered ? 0.1 : 0.06)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isSelected
                                  ? Color.accentColor.opacity(0.5)
                                  : Color.clear, lineWidth: 1)
            )
            .scaleEffect(isHovered && !isSelected ? 1.03 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: isHovered)
        }
        .buttonStyle(.plain)
        .help(mode.displayName)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Presets row

private struct PresetsRow: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                SectionLabel(title: "Presets", icon: "bookmark")
                Spacer()
                Button {
                    withAnimation { model.saveCurrentAsPreset() }
                } label: {
                    Image(systemName: "plus.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Save current color as preset")
            }

            if model.settings.presets.isEmpty {
                Text("No presets yet — tap + to save the current color.")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            } else {
                HStack(spacing: 8) {
                    ForEach(model.settings.presets, id: \.self) { hex in
                        PresetSwatch(hex: hex)
                            .environmentObject(model)
                    }
                    Spacer()
                }
            }
        }
    }
}

private struct SliderRow: View {
    let icon: String
    let label: String
    let value: Binding<Double>
    let range: ClosedRange<Double>
    let valueLabel: String

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 14)

                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(valueLabel)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Slider(value: value, in: range)
        }
    }
}

private struct PresetSwatch: View {
    @EnvironmentObject var model: AppModel
    let hex: String

    @State private var isHovered = false

    private var color: Color {
        Color(GlowCastCore.RGBColor(hex: hex) ?? .black)
    }

    var body: some View {
        Button {
            model.applyPreset(hex)
        } label: {
            Circle()
                .fill(color)
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(.secondary.opacity(0.4), lineWidth: 1))
                .shadow(color: color.opacity(isHovered ? 0.5 : 0.2), radius: isHovered ? 4 : 2)
                .scaleEffect(isHovered ? 1.1 : 1.0)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHovered)
        }
        .buttonStyle(.plain)
        .help("Apply preset #\(hex)")
        .onHover { isHovered = $0 }
    }
}

// MARK: - Footer (launch at login, quit)

private struct FooterSection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 12) {
            Toggle(isOn: Binding(
                get: { model.settings.launchAtLogin },
                set: { model.setLaunchAtLogin($0) }
            )) {
                Label("Launch at Login", systemImage: "arrow.clockwise.circle")
                    .font(.callout)
            }
            .toggleStyle(.checkbox)
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider().opacity(0.5)

            Button(role: .destructive) {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit GlowCast", systemImage: "power")
                    .font(.callout)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.red)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 16)
    }
}

// MARK: - Reusable section label

private struct SectionLabel: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }
}
