import Testing

@Suite struct PermissionTests {
    @Test func inputMonitoringIsRequestedOnlyWhenMacOSReallyRefusesTheKeyboard() {
        func missing(_ accessibility: Bool, _ listen: Bool, _ tap: Bool) -> Permission? {
            Permission.missing(accessibility: accessibility, inputMonitoring: listen, canTapKeyboard: { tap })
        }
        #expect(missing(false, false, false) == .accessibility)
        #expect(missing(false, true, false) == .accessibility)
        #expect(missing(true, true, false) == nil)
        #expect(missing(true, false, true) == nil, "macOS allows the tap, so nothing more is needed")
        #expect(missing(true, false, false) == .inputMonitoring)
    }

    @Test func theKeyboardIsNotProbedWithoutAccessibility() {
        var probed = false
        _ = Permission.missing(accessibility: false, inputMonitoring: false, canTapKeyboard: { probed = true; return true })
        #expect(!probed)
    }

    @Test(arguments: [
        (13, 0, "Accessibility"), (15, 7, "Accessibility"), (26, 9, "Accessibility"),
        (27, 0, "Device Control and Data Access"), (27, 2, "Device Control and Data Access"),
        (27, 3, "System & App Protection Override"), (28, 0, "System & App Protection Override"),
    ])
    func namesThePageThisMacOSShows(major: Int, minor: Int, name: String) {
        #expect(Permission.accessibility.pageName(major: major, minor: minor) == name)
        #expect(Permission.inputMonitoring.pageName(major: major, minor: minor) == "Input Monitoring")
    }
}
