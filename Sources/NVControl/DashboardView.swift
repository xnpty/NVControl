import NVControlCore
import SwiftUI

struct DashboardView: View {
    let viewModel: AppViewModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                GPUHeader(viewModel: viewModel)
                LiveMetrics(viewModel: viewModel)
                HardwareDetails(viewModel: viewModel)
                PerformancePresetsView(viewModel: viewModel, compact: true)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
        }
    }
}

// The fin pattern and the two fans are static geometry, independent of sensor updates.
private struct GraphicsCardMark: View {
    var body: some View {
        Canvas { context, _ in
            let edge = Color(white: 0.54)
            let frame = Path(roundedRect: CGRect(x: 6, y: 5, width: 90, height: 38), cornerRadius: 5)
            context.fill(frame, with: .color(NVTheme.surfaceElevated))
            context.stroke(frame, with: .color(edge), lineWidth: 1)
            for i in stride(from: 12, to: 91, by: 3) {
                context.fill(Path(CGRect(x: i, y: 8, width: 1, height: 32)), with: .color(NVTheme.canvasBg))
            }
            for x: CGFloat in [27, 75] {
                let ring = Path(ellipseIn: CGRect(x: x-16, y: 8, width: 32, height: 32))
                context.fill(ring, with: .color(NVTheme.canvasBg))
                context.stroke(ring, with: .color(edge), lineWidth: 1)
                var fan = context
                fan.translateBy(x: x, y: 24)
                let blade = Path { path in
                    path.move(to: CGPoint(x: 0, y: -4))
                    path.addQuadCurve(to: CGPoint(x: 5, y: -13), control: CGPoint(x: 1, y: -10))
                    path.addQuadCurve(to: CGPoint(x: 2, y: -4), control: CGPoint(x: 10, y: -10))
                    path.closeSubpath()
                }
                for _ in 0..<9 {
                    fan.fill(blade, with: .color(Color(white: 0.42)))
                    fan.rotate(by: .degrees(40))
                }
                fan.fill(Path(ellipseIn: CGRect(x: -3, y: -3, width: 6, height: 6)), with: .color(edge))
            }
            var bracket = Path()
            bracket.addLines([CGPoint(x: 0, y: 2), CGPoint(x: 4, y: 2), CGPoint(x: 4, y: 49)])
            context.stroke(bracket, with: .color(edge), lineWidth: 1.5)
            context.fill(Path(CGRect(x: 15, y: 44, width: 7, height: 3)), with: .color(edge))
            context.fill(Path(CGRect(x: 24, y: 44, width: 32, height: 3)), with: .color(edge))
            var trim = Path()
            trim.addLines([CGPoint(x: 38, y: 6), CGPoint(x: 51, y: 24), CGPoint(x: 64, y: 42)])
            trim.addLines([CGPoint(x: 38, y: 42), CGPoint(x: 51, y: 24), CGPoint(x: 64, y: 6)])
            context.stroke(trim, with: .color(NVTheme.accent), lineWidth: 2)
        }
        .frame(width: 98, height: 50)
        .accessibilityHidden(true)
    }
}

private struct GPUHeader: View {
    let viewModel: AppViewModel
    @State private var showDlssSetupPopover = false
    private var l: L10n { viewModel.l10n }

    var body: some View {
        let gpu = viewModel.gpuInfo
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 18) {
                GraphicsCardMark()
                VStack(alignment: .leading, spacing: 5) {
                    Text(gpu.displayName)
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(NVTheme.textPrimary)
                        .textSelection(.enabled)
                    DashboardHeroSummaryLine(viewModel: viewModel)
                }
                Spacer(minLength: 0)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    capabilities.fixedSize()
                    Spacer(minLength: 0)
                    tests.fixedSize()
                }
                VStack(alignment: .leading, spacing: 10) {
                    capabilities
                    tests
                }
            }
        }
    }

    private var capabilities: some View {
        let gpu = viewModel.gpuInfo
        return HStack(spacing: 12) {
            if !gpu.metalDetected && gpu.architecture == .unknown {
                Text(l.t("Đang chờ dữ liệu GPU", "Waiting for GPU telemetry"))
            }
            if gpu.architecture != .unknown {
                Text(l.archLabel(gpu.architecture))
            }
            if let nvrm = viewModel.loadedKexts.first(where: { $0.bundleId == "com.nullmoth.NVRM" }) {
                Text("NVRM v\(nvrm.version)").help(nvrm.uuid)
            }
            if !gpu.hasTensorCores {
                Text(l.t("GTX · Không có Tensor/RT", "GTX · No Tensor/RT"))
            } else if gpu.dlssInstalled {
                Text("DLSS 4").help("NGX DLSS 4 " + (gpu.dlssVersion ?? ""))
            } else if gpu.metalDetected {
                Button {
                    showDlssSetupPopover.toggle()
                } label: {
                    Label(l.t("Chưa cài NGX DLSS · Xem cách bật", "NGX DLSS Not Installed · How to Enable"), systemImage: "arrow.down.circle")
                        .foregroundStyle(NVTheme.warning)
                }
                .buttonStyle(.plain)
                .popover(isPresented: $showDlssSetupPopover, arrowEdge: .bottom) { dlssSetupPopover }
            }
            if gpu.isSmallBar {
                StatusPill(text: l.t("Small-BAR · An toàn", "Small-BAR · Safe Mode"), tone: .warning)
            }
            if gpu.supportsRaytracing {
                Text(l.t("Ray Tracing BVH", "BVH Ray Tracing"))
            }
        }
        .foregroundStyle(NVTheme.textSecondary)
        .font(.system(size: 12))
    }

    private var tests: some View {
        HStack(spacing: 8) {
            Button { viewModel.openGPUDemo(mode: .dlssSplit) } label: {
                Label(l.t("Test DLSS 4", "Test DLSS 4"), systemImage: "play.fill")
            }
            Button { viewModel.openGPUDemo(mode: .rtNative) } label: {
                Label(l.t("Test Ray Tracing", "Test Ray Tracing"), systemImage: "play.fill")
            }
        }
        .labelStyle(.titleAndIcon)
        .buttonStyle(ActionButtonStyle())
        .disabled(!viewModel.gpuInfo.metalDetected)
        .help(l.t("Kiểm thử trực tiếp DLSS 4 & Ray Tracing:", "Live Hardware Verification:"))
    }

    private var smArchHint: String {
        switch viewModel.gpuInfo.architecture {
        case .turing: return "sm_75"
        case .ampere: return "sm_86"
        case .ada: return "sm_89"
        case .blackwell: return "sm_120"
        case .hopper: return "sm_90"
        case .unknown: return "sm_xx"
        }
    }

    private var dlssSetupPopover: some View {
        let cmd = "sudo ./install.sh --dlss=yes"
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "cpu")
                    .foregroundStyle(NVTheme.accent)
                Text(l.t("Card có hỗ trợ DLSS 4 (Chưa cài gói NGX)", "GPU Supports DLSS 4 (NGX Runtime Not Installed)"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NVTheme.textPrimary)
            }

            Text(l.t(
                "GPU \(viewModel.gpuInfo.shortDisplayName) (\(smArchHint)) có đầy đủ nhân Tensor Core chạy DLSS 4. Khi cài driver mặc định bước tải ~750 MB NVIDIA NGX bị bỏ qua ([y/N]).",
                "\(viewModel.gpuInfo.shortDisplayName) (\(smArchHint)) has Tensor Cores and fully supports DLSS 4. The upstream driver installer skips the optional ~750 MB NVIDIA NGX download by default ([y/N])."
            ))
            .font(.system(size: 11.5))
            .foregroundStyle(NVTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)

            Text(l.t(
                "Mở Terminal trong thư mục bộ cài driver (pkgroot) rồi chạy:",
                "Run this in Terminal inside your extracted driver installer folder (pkgroot):"
            ))
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(NVTheme.textPrimary)

            HStack(spacing: 8) {
                Text(cmd)
                    .font(.system(size: 11.5, design: .monospaced))
                    .foregroundStyle(NVTheme.accent)
                    .textSelection(.enabled)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(cmd, forType: .string)
                    showDlssSetupPopover = false
                    viewModel.showToast(
                        l.t("Đã sao chép lệnh cài DLSS 4: \(cmd)", "Copied DLSS 4 install command: \(cmd)"),
                        isError: false
                    )
                } label: {
                    Text(l.t("Sao chép", "Copy"))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NVTheme.onAccent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(NVTheme.accent, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(8)
            .background(NVTheme.canvasBg, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(NVTheme.hairline, lineWidth: 1))

            Text(l.t(
                "Lưu ý: Game Windows qua Wine/CrossOver dùng mục riêng (nvk-runtime install-dlss). Thư mục /Library/NullMoth/dlss dùng cho MetalFX DLSS gốc trên macOS.",
                "Note: Wine/CrossOver games use nvk-runtime install-dlss separately. /Library/NullMoth/dlss enables native macOS MetalFX DLSS 4."
            ))
            .font(.system(size: 10.5))
            .foregroundStyle(NVTheme.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(width: 400)
        .background(NVTheme.surface)
    }

}

private struct LiveMetrics: View {
    let viewModel: AppViewModel
    private var l: L10n { viewModel.l10n }

    var body: some View {
        let smi = viewModel.smi
        let k = viewModel.kernel
        let temp = smi.temperatureC ?? 0
        let fan = smi.fanRPM.map {
            $0 > 0 ? l.t("Quạt \($0) RPM", "Fan \($0) RPM") : l.t("Quạt 0 RPM / EC", "Fan 0 RPM / EC")
        }
        let source = smi.source == .iokit ? l.t("Cảm biến IOKit", "IOKit Thermal") : l.t("Cảm biến RUSD", "RUSD Thermal")
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                metric(.temp, title: l.t("Nhiệt độ GPU", "GPU Temperature"),
                       value: smi.temperatureC.map { String(format: "%.0f", $0) }, unit: "°C",
                       detail: fan ?? (smi.temperatureC == nil ? "—" : source),
                       color: temp >= 88 ? NVTheme.danger : temp >= 78 ? NVTheme.warning : NVTheme.textPrimary)
                metric(.util, title: l.t("Tải nhân GPU", "GPU Core Load"),
                       value: smi.gpuUtilPct.map(String.init), unit: "%",
                       detail: smi.memoryUtilPct.map { l.t("Bộ nhớ \($0)%", "Mem \($0)%") } ?? "—")
                metric(.power, title: l.t("Công suất điện", "Power Draw"),
                       value: smi.powerW.map { String(format: "%.1f", $0) }, unit: "W",
                       detail: smi.pstate.map { l.t("Trạng thái \($0)", "P-State \($0)") } ?? "—")
                metric(.wired, title: l.t("RAM Wired NVRM", "NVRM Wired RAM"),
                       value: k.hasWiredReading ? String(format: "%.0f", k.wiredMiB) : nil, unit: "MiB",
                       detail: k.hasSwapReading ? String(format: "Swap %.0f MiB", k.swapUsedMB) : "—",
                       color: k.swapUsedMB >= 128 ? NVTheme.warning : NVTheme.textPrimary)
            }
            TelemetryChart(viewModel: viewModel)
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
        }
        .background(NVTheme.surface, in: RoundedRectangle(cornerRadius: 9))
    }

    private func metric(_ metric: ChartMetric, title: String, value: String?, unit: String,
                        detail: String, color: Color = NVTheme.textPrimary) -> some View {
        let active = viewModel.selectedChart == metric
        return Button {
            viewModel.selectedChart = metric
        } label: {
            MetricReadout(title: title, value: value, unit: unit, detail: detail, color: color)
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(active ? Color.white.opacity(0.035) : Color.clear)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(active ? NVTheme.accent : NVTheme.hairline).frame(height: active ? 2 : 1)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
        .help(l.t("Biểu đồ GPU", "Telemetry") + " · " + title)
    }
}

private struct TelemetryChart: View {
    let viewModel: AppViewModel

    private var series: (key: KeyPath<TelemetrySample, Double>, upper: Double, unit: String) {
        switch viewModel.selectedChart {
        case .temp: return (\.tempC, 100, "°C")
        case .util: return (\.gpuUtilPct, 100, "%")
        case .power: return (\.powerW, viewModel.smi.powerLimitEnforcedW ?? 100, "W")
        case .wired: return (\.wiredMiB, viewModel.kernel.capWiredMiB, "MiB")
        }
    }

    var body: some View {
        let samples = viewModel.history
        let (key, limit, unit) = series
        let upper = samples.reduce(max(1, limit)) { scale, sample in
            let value = sample[keyPath: key]
            return value.isFinite ? max(scale, value) : scale
        }
        let duration = (samples.last?.timestamp.timeIntervalSince(samples.first?.timestamp ?? .now)) ?? 0
        HStack(spacing: 12) {
            Canvas { ctx, size in
                let height = size.height - 10
                let width = size.width - 6
                var grid = Path()
                for line in 0...4 {
                    let y = 5 + CGFloat(line) * height / 4
                    grid.move(to: CGPoint(x: 3, y: y))
                    grid.addLine(to: CGPoint(x: size.width - 3, y: y))
                }
                ctx.stroke(grid, with: .color(Color.white.opacity(0.08)), lineWidth: 0.75)
                guard let start = samples.first?.timestamp else { return }
                var trace = Path()
                var last: CGPoint?
                for sample in samples {
                    let value = sample[keyPath: key]
                    guard value.isFinite else {
                        last = nil
                        continue
                    }
                    let fraction = duration > 0 ? sample.timestamp.timeIntervalSince(start) / duration : 1
                    let point = CGPoint(x: 3 + width * min(max(0, fraction), 1),
                                        y: 5 + height * (1 - max(0, value) / upper))
                    if last == nil { trace.move(to: point) } else { trace.addLine(to: point) }
                    last = point
                }
                ctx.stroke(trace, with: .color(NVTheme.accent), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
                if let last {
                    let dot = CGRect(x: last.x - 3, y: last.y - 3, width: 6, height: 6)
                    ctx.fill(Path(ellipseIn: dot), with: .color(NVTheme.accent))
                }
            }
            .frame(height: 112)
            VStack(alignment: .trailing) {
                Text(String(format: "%.0f %@", upper, unit))
                Spacer()
                Text(String(format: "%.0f", upper / 2))
                Spacer()
                Text("0")
            }
            .font(.system(size: 10.5).monospacedDigit())
            .foregroundStyle(NVTheme.textTertiary)
            .fixedSize(horizontal: true, vertical: false)
            .frame(height: 114)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.l10n.t("Biểu đồ GPU", "Telemetry"))
        .accessibilityValue(samples.last.map { $0[keyPath: key].isFinite ? String(format: "%.1f %@", $0[keyPath: key], unit) : "—" } ?? "—")
    }
}

private struct HardwareDetails: View {
    let viewModel: AppViewModel
    private var l: L10n { viewModel.l10n }

    var body: some View {
        let k = viewModel.kernel
        let smi = viewModel.smi
        let vram = max(k.vramBudgetMiB, Double(viewModel.gpuInfo.totalVramMB))
        HStack(alignment: .top, spacing: 28) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(l.t("Xung nhịp & Bộ mã hóa", "Clocks & Engines"))
                    Spacer()
                    let reasons = smi.decodedThrottleReasons
                    if !reasons.isEmpty {
                        Text(reasons.map(\.label).joined(separator: " · "))
                            .foregroundStyle(reasons.contains(where: \.isWarning) ? NVTheme.warning : NVTheme.textSecondary)
                            .font(.system(size: 11))
                    } else if smi.throttleMask == 0 {
                        Text(l.t("Không nghẽn", "No Throttle"))
                            .foregroundStyle(NVTheme.textSecondary)
                            .font(.system(size: 11))
                    }
                }
                pair(l.t("Nhân đồ họa", "Graphics"), smi.graphicsClockMHz.map { "\($0) MHz" } ?? "—")
                pair(l.t("Bộ nhớ VRAM", "Memory"), smi.memoryClockMHz.map { "\($0) MHz" } ?? "—")
                let enc = smi.nvencUtilPct.map { "\($0)%" } ?? "—"
                let dec = smi.nvdecUtilPct.map { "\($0)%" } ?? "—"
                pair("NVENC / NVDEC", "\(enc) / \(dec)")
            }
            .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 10) {
                Text(l.t("Bộ nhớ & Sức khỏe Kernel", "Memory & Kernel Health"))
                meter(l.t("VRAM đã ánh xạ (NVRMFB)", "Mapped VRAM (NVRMFB)"),
                      current: k.hasVRAMReading ? k.vramMappedMiB : nil, capacity: vram)
                meter(l.t("RAM Wired của NVRM (vạch trắng = đỉnh)", "NVRM Wired RAM (white = peak)"),
                      current: k.hasWiredReading ? k.wiredMiB : nil, capacity: k.capWiredMiB, peak: k.peakWiredMiB)
                HStack(spacing: 18) {
                    pair(l.t("Độ trễ Flip TB", "Avg Flip"), k.flipCount > 0 ? String(format: "%.0f µs", k.avgFlipUs) : "—", warning: k.avgFlipUs >= 2000)
                    pair(l.t("GPU Timeouts", "Timeouts"), k.hasHealthReadings ? "\(k.surfaceGpuTimeouts)" : "—", warning: k.surfaceGpuTimeouts > 0)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(NVTheme.textPrimary)
    }

    private func meter(_ title: String, current: Double?, capacity: Double, peak: Double? = nil) -> some View {
        let known = capacity > 0 && current != nil
        return CapacityMeterBar(
            title: title,
            valueLabel: current.map { known ? String(format: "%.0f / %.0f MiB", $0, capacity) : String(format: "%.0f MiB", $0) } ?? "—",
            fraction: known ? (current ?? 0) / capacity : 0,
            peakFraction: known ? peak.map { $0 / capacity } : nil,
            tint: peak == nil ? NVTheme.textSecondary : NVTheme.accent
        )
    }

    private func pair(_ name: String, _ value: String, warning: Bool = false) -> some View {
        HStack {
            Text(name).foregroundStyle(NVTheme.textSecondary)
            Spacer(minLength: 4)
            Text(value)
                .monospacedDigit()
                .foregroundStyle(warning ? NVTheme.warning : NVTheme.textPrimary)
                .fixedSize()
        }
        .font(.system(size: 12))
    }
}

struct PerformancePresetsView: View {
    let viewModel: AppViewModel
    var compact = false
    private var l: L10n { viewModel.l10n }

    var body: some View {
        let presets = viewModel.presets
        let active = presets.first(where: viewModel.matchesPreset)
        let staged = active?.values.keys.contains { viewModel.savedValues[$0] != viewModel.value(for: $0) } == true
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(l.t("Cấu hình nhanh", "Quick Presets"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(NVTheme.textPrimary)
                if viewModel.driver == nil {
                    ProgressView().controlSize(.small)
                } else if viewModel.driver?.conf == nil || viewModel.driver?.supportedIDs.isEmpty == true {
                    Text(l.unavailable).foregroundStyle(NVTheme.warning)
                } else if active != nil {
                    StatusPill(text: staged ? l.t("Chưa lưu", "Unsaved") : l.t("Đã lưu", "Saved"),
                               tone: staged ? .warning : .neutral)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: compact ? 4 : 2), spacing: 8) {
                ForEach(presets) { preset in
                    let selected = active?.id == preset.id
                    let available = viewModel.canSelect(preset)
                    Button {
                        viewModel.applyPreset(preset)
                    } label: {
                        HStack(alignment: compact ? .center : .top, spacing: 9) {
                            Image(systemName: selected ? "checkmark.circle.fill" : preset.icon)
                                .font(.system(size: 14))
                                .foregroundStyle(selected ? NVTheme.accent : NVTheme.textSecondary)
                                .frame(width: 18)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(l.presetName(preset))
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(NVTheme.textPrimary)
                                if !compact {
                                    Text(l.presetSubtitle(preset))
                                        .font(.system(size: 12))
                                        .foregroundStyle(NVTheme.textSecondary)
                                }
                            }
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity, minHeight: compact ? 54 : 82, alignment: .leading)
                        .background(selected ? NVTheme.accentSoft : NVTheme.surface, in: RoundedRectangle(cornerRadius: 7))
                        .overlay {
                            if selected { RoundedRectangle(cornerRadius: 7).strokeBorder(NVTheme.accent.opacity(0.7)) }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PresetButtonStyle(selected: selected))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .disabled(!available || (selected && preset.id == "safe-stock"))
                    .help(available ? l.presetSubtitle(preset) : l.unavailable)
                }
            }
            Text(l.t("Chọn cấu hình rồi bấm Xem & Áp dụng để lưu. Bấm lại cấu hình đã chọn để về mặc định.",
                     "Choose a preset, then Review & Apply to save. Click the selected preset again to restore defaults."))
                .font(.system(size: 11.5))
                .foregroundStyle(NVTheme.textSecondary)
        }
    }
}

private struct PresetButtonStyle: ButtonStyle {
    let selected: Bool
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(!enabled && !selected ? 0.52 : configuration.isPressed ? 0.75 : 1)
    }
}

private struct DashboardHeroSummaryLine: View {
    let viewModel: AppViewModel

    var body: some View {
        let l = viewModel.l10n
        let line: String = {
            var parts: [String] = []
            if let chip = viewModel.gpuInfo.chipCodename {
                parts.append(chip)
            }
            // Physical VRAM and Metal's per-app working set are different numbers: label each.
            if viewModel.gpuInfo.totalVramMB > 0 {
                parts.append("\(viewModel.gpuInfo.totalVramMB) MB VRAM")
            }
            if viewModel.gpuInfo.recommendedVramMB > 0 {
                parts.append("Metal \(viewModel.gpuInfo.recommendedVramMB) MB")
            }
            if let bar1 = viewModel.gpuInfo.bar1SizeMB {
                let barLabel = bar1 >= 1024 ? "\(bar1 / 1024) GB" : "\(bar1) MB"
                parts.append(viewModel.gpuInfo.isSmallBar ? "BAR1 \(barLabel) (Small-BAR)" : "BAR1 \(barLabel) (Full ReBAR)")
            }
            if let limit = viewModel.smi.powerLimitEnforcedW {
                parts.append(String(format: "%.0f W TGP", limit))
            }
            if viewModel.kernel.tgpPresent {
                parts.append(
                    viewModel.kernel.tgpStateOn
                        ? l.t("TGP Boost Bật (\(viewModel.kernel.tgpOnAC ? "Nguồn AC" : "Pin"))",
                              "TGP Boost On (\(viewModel.kernel.tgpOnAC ? "AC" : "Battery"))")
                        : l.t("TGP Chờ", "TGP Idle")
                )
            }
            return parts.joined(separator: "  ·  ")
        }()

        if !line.isEmpty {
            Text(line)
                .font(.system(size: 11.5))
                .foregroundStyle(NVTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .help(l.t("Metal = recommendedMaxWorkingSetSize: mức bộ nhớ Metal khuyến nghị cho một ứng dụng, không phải tổng VRAM",
                          "Metal = recommendedMaxWorkingSetSize: the memory Metal recommends one app stay within, not the card's total VRAM"))
        }
    }
}

struct DashboardHealthBadge: View {
    let viewModel: AppViewModel

    var body: some View {
        let l = viewModel.l10n
        let timeouts = viewModel.kernel.surfaceGpuTimeouts
        let waits = max(viewModel.kernel.surfaceGpuWaits, 1)
        let timeoutRatePct = Double(timeouts) / Double(waits) * 100.0
        let refused = viewModel.kernel.refusedWiredAllocs
        let healthy = refused == 0 && (timeouts < 20 || timeoutRatePct < 0.05)
        let healthTooltip = l.t(
            "Surface GPU Timeouts: \(timeouts) / \(viewModel.kernel.surfaceGpuWaits) lượt chờ (\(String(format: "%.4f", timeoutRatePct))%) · Từ chối Wired RAM: \(refused)",
            "Surface GPU Timeouts: \(timeouts) / \(viewModel.kernel.surfaceGpuWaits) waits (\(String(format: "%.4f", timeoutRatePct))%) · Refused Wired RAM: \(refused)"
        )
        let telemetryLabel: String = {
            switch viewModel.smi.source {
            case .rusd:
                return l.t("Cảm biến RUSD đang chạy", "Live RUSD Telemetry")
            case .iokit:
                return l.t("Cảm biến IOKit NVAccel", "Live IOKit Telemetry")
            case .none:
                return viewModel.smiPath == nil
                    ? l.t("Chế độ kernel sysctl", "Kernel sysctl mode")
                    : l.t("Đang đồng bộ cảm biến…", "Syncing telemetry…")
            }
        }()

        VStack(alignment: .trailing, spacing: 2) {
            if viewModel.kernel.hasHealthReadings {
                Label(healthy ? l.t("Driver ổn định", "Driver Healthy") : l.t("Cần kiểm tra", "Check Health"),
                      systemImage: healthy ? "checkmark.circle" : "exclamationmark.triangle")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(healthy ? NVTheme.accent : NVTheme.warning)
                    .help(healthTooltip)
            }
            if viewModel.kernel.hasWiredReading || viewModel.smi.available || viewModel.smiPath != nil {
                Text(telemetryLabel)
                    .font(.system(size: 11.5))
                    .foregroundStyle(NVTheme.textSecondary)
            }
        }
    }
}
