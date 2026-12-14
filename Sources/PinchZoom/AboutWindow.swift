import AppKit
import SwiftUI

enum AboutWindow {
    private static var window: NSWindow?
    private static let status = PermissionStatus()

    static func show() {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: AboutView(status: status)))
            w.title = "About PinchZoom"
            w.styleMask = [.titled, .closable, .fullSizeContentView]
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.isReleasedWhenClosed = false
            w.center()
            // The window outlives close, so polling must stop with it, not with the window object.
            NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification, object: w, queue: .main
            ) { _ in status.stop() }
            window = w
        }
        status.start()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

/// Pinch needs Input Monitoring (to see gestures) and Accessibility (to send the zoom keys).
private final class PermissionStatus: ObservableObject {
    @Published var accessibility = AXIsProcessTrusted()
    @Published var inputMonitoring = CGPreflightListenEventAccess()
    private var timer: Timer?

    func start() {
        refresh()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        let ax = AXIsProcessTrusted(), im = CGPreflightListenEventAccess()
        if ax != accessibility { accessibility = ax }
        if im != inputMonitoring { inputMonitoring = im }
    }
}

private struct AboutView: View {
    @ObservedObject var status: PermissionStatus
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 88, height: 88)
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                Text("PinchZoom").font(.system(size: 22, weight: .bold))
                Text("Version \(version)").font(.callout).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 12) {
                row("arrow.up.left.and.arrow.down.right", .blue,
                    "Pinch", "Zoom the whole screen, in any app.")
                row("shift", .purple,
                    "Shift + pinch", "Zoom only inside the app, like a Safari page.")
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.08)))

            VStack(alignment: .leading, spacing: 8) {
                permission("Accessibility", status.accessibility, "Privacy_Accessibility")
                permission("Input Monitoring", status.inputMonitoring, "Privacy_ListenEvent")
            }

            HStack(spacing: 6) {
                Link("GitHub", destination: URL(string: "https://github.com/puchkoff/pinch-zoom")!)
                Text("·").foregroundStyle(.tertiary)
                Text("MIT License").foregroundStyle(.secondary)
            }
            .font(.footnote)
        }
        .padding(.horizontal, 24).padding(.top, 28).padding(.bottom, 20)
        .frame(width: 340)
    }

    private func permission(_ name: String, _ granted: Bool, _ pane: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(granted ? .green : .orange)
            Text(name).font(.callout)
            Spacer()
            if granted {
                Text("On").font(.callout).foregroundStyle(.secondary)
            } else {
                Button("Open Settings") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
                }
                .controlSize(.small)
            }
        }
    }

    private func row(_ symbol: String, _ color: Color, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 7).fill(color.gradient))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(text).font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
