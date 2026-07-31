import SwiftUI

struct UnifiedModuleScanningView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let module: SmartScanModule?
    let progressStatus: ScanProgressStatus?
    let fractionCompleted: Double
    let onCancel: () -> Void

    @State private var pulseScale: CGFloat = 1.0

    var body: some View {
        VStack(spacing: 22) {
            Spacer().frame(height: 20)
            ZStack {
                Circle()
                    .fill(LumaStyle.violet.opacity(0.12))
                    .frame(width: 88, height: 88)
                    .scaleEffect(pulseScale)

                Circle()
                    .stroke(LumaStyle.violet.opacity(0.3), lineWidth: 2)
                    .frame(width: 88, height: 88)

                Image(systemName: iconName)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(LumaStyle.violet)
                    .symbolEffect(.pulse, options: .repeating)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    pulseScale = 1.08
                }
            }

            VStack(spacing: 8) {
                Text(stageTitle)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                if let progressStatus, progressStatus.filesDiscovered > 0 {
                    Text(AppText.format(.valueFilesIndexed, progressStatus.filesDiscovered))
                        .font(.subheadline.monospacedDigit().weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 12) {
                ProgressView(value: max(0.05, fractionCompleted))
                    .tint(LumaStyle.violet)
                    .frame(width: 320)

                if let currentPath = activeFolderPath, !currentPath.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text(currentPath)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Color.lumaSecondarySurface.opacity(0.8))
                    .clipShape(Capsule())
                    .id(currentPath)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .animation(.easeInOut(duration: 0.18), value: currentPath)
                }
            }
            .frame(height: 60)

            Button(AppText.text(.cancel)) {
                onCancel()
            }
            .buttonStyle(.bordered)
            .controlSize(.regular)

            Spacer()
        }
        .padding(.horizontal, 36)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("unifiedModuleScanningView")
    }

    private var iconName: String {
        module?.symbol ?? "sparkle.magnifyingglass"
    }

    private var stageTitle: String {
        if let stage = progressStatus?.stage {
            return stage.title
        }
        return AppText.text(.scanning)
    }

    private var activeFolderPath: String? {
        if let container = progressStatus?.currentContainerPath, !container.isEmpty {
            return container
        }
        if let file = progressStatus?.currentFileName, !file.isEmpty {
            return file
        }
        return scanModel.rootURL?.path
    }
}

struct UnifiedNotScannedView: View {
    @EnvironmentObject private var scanModel: ScanViewModel
    let title: String
    let description: String
    let icon: String
    var accentColor: Color = LumaStyle.cobalt
    let onStartScan: () -> Void

    var body: some View {
        VStack(spacing: 22) {
            Spacer().frame(height: 20)
            ZStack {
                Circle()
                    .fill(LumaStyle.cobalt.opacity(0.12))
                    .frame(width: 90, height: 90)

                Image(systemName: icon)
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(LumaStyle.cobalt)
            }

            VStack(spacing: 8) {
                Text(AppText.text(.scanNotStartedYet))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
            }

            if !scanModel.hasSystemScanAccess {
                VStack(spacing: 10) {
                    Text(AppText.text(.systemScanAccessRequired))
                        .font(.caption)
                        .foregroundStyle(LumaStyle.amber)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 420)

                    Button {
                        scanModel.grantSystemAccessWithoutScanning()
                    } label: {
                        Text(AppText.text(.grantAccess))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(LumaStyle.cobalt)
                }
            } else {
                Button {
                    onStartScan()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                        Text(AppText.text(.startScan))
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 26)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(LumaStyle.cobalt)
            }
            Spacer()
        }
        .padding(.horizontal, 36)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("unifiedNotScannedView")
    }
}
