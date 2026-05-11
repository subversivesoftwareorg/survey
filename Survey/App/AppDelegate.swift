import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }

    @objc func showAboutPanel(_ sender: Any?) {
        let creditsText = """
        See what your technology reveals about you.

        Survey makes the invisible visible — Bluetooth devices tracking nearby, \
        WiFi vulnerabilities around you, location data leaking from your Mac, and \
        radio signals filling your environment. We believe people deserve to see \
        what their technology is doing, not to create fear, but to create understanding.

        Subversive Software builds tools that put power back in people's hands.

        © 2026 subversivesoftware.org
        """

        let credits = NSAttributedString(
            string: creditsText,
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor
            ]
        )

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"

        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Survey",
            .applicationVersion: version,
            .version: build,
            .credits: credits
        ])
    }
}
