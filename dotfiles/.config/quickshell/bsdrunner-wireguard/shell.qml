pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Dialogs
import QtQuick.Window

ShellRoot {
    id: root
    ThemeLoader { id: themeLoader }
    readonly property var palette: themeLoader.palette
    readonly property string backend: themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-wireguard-backend.sh"
    readonly property string killBackend: themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-wireguard-killswitch.sh"
    readonly property string dnsBackend: themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-wireguard-dns.sh"
    readonly property string ipBackend: themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-wireguard-ip.sh"
    readonly property string autoBackend: themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-wireguard-autostart.sh"
    property var profiles: []
    property string selectedName: ""
    property string interfaces: ""
    property string resolvers: ""
    property var dnsInfo: null
    property string dnsStatus: "DNS status loading…"
    property string dnsTone: "info"
    property string dnsAction: ""
    property string dnsOutput: ""
    property string dnsError: ""
    property int dnsExit: 0
    property bool dnsExited: false
    property bool dnsStdoutDone: false
    property bool dnsStderrDone: false
    property bool dnsRefreshPending: false
    property bool dnsSummaryFailed: false
    property string statusMessage: "Loading WireGuard status…"
    property string statusTone: "info"
    property string killState: "unknown"
    property string killMessage: "Checking kill switch…"
    property string killOutput: ""
    property bool killOutputDone: false
    property bool killExited: false
    property int killExitCode: 0
    property bool killRefreshPending: false
    property bool autoEnabled: false
    property bool autoLoaded: false
    property string autoOutput: ""
    property bool autoOutputDone: false
    property bool autoExited: false
    property int autoExitCode: 0
    property string externalIpv4: "Not checked"
    property string externalIpv6: "Not checked"
    property string externalOutput: ""
    property bool externalExited: false
    property bool externalStdoutDone: false
    property bool externalStderrDone: false
    property int externalExitCode: 0
    property int externalGeneration: 0
    property int externalRequestGeneration: 0
    property bool profilesLoaded: false
    property bool busy: false
    property bool loading: false
    property string queuedAction: ""
    property string queuedName: ""
    property string queuedPath: ""
    property string currentAction: ""
    property string actionName: ""
    property string importPath: ""
    property string importName: ""
    property bool importOpen: false
    property bool confirmOpen: false
    property string pendingAction: ""
    property string pendingName: ""
    property string pendingFrom: ""
    property string outputText: ""
    property string errorText: ""
    property int exitCode: 0
    property bool exited: false
    property bool stdoutDone: false
    property bool stderrDone: false
    readonly property var selected: findProfile(selectedName)
    readonly property bool showStatus: busy || statusTone !== "info"

    function findProfile(name) {
        for (var i = 0; i < profiles.length; ++i)
            if (profiles[i].name === name) return profiles[i]
        return null
    }
    function activeProfilesFirst(items) {
        var active = [], inactive = []
        for (var i = 0; i < items.length; ++i)
            (items[i].active ? active : inactive).push(items[i])
        return active.concat(inactive)
    }
    function bytes(value) {
        var n = Number(value || 0), units = ["B", "KiB", "MiB", "GiB", "TiB"], i = 0
        while (n >= 1024 && i < units.length - 1) { n /= 1024; ++i }
        return (i ? n.toFixed(1) : Math.round(n)) + " " + units[i]
    }
    function handshake(value) {
        if (!value || Number(value) === 0) return "None recorded"
        var seconds = Math.max(0, Math.floor(Date.now() / 1000 - Number(value)))
        if (seconds < 60) return seconds + " seconds ago"
        if (seconds < 3600) return Math.floor(seconds / 60) + " minutes ago"
        if (seconds < 86400) return Math.floor(seconds / 3600) + " hours ago"
        return Math.floor(seconds / 86400) + " days ago"
    }
    function routeLabel(routes) {
        if (!routes) return "Not available"
        var ipv4 = /(^|[,\s])0\.0\.0\.0\/0([,\s]|$)/.test(routes)
        var ipv6 = /(^|[,\s])::\/0([,\s]|$)/.test(routes)
        if (ipv4 && ipv6) return "Full tunnel (IPv4 and IPv6)"
        if (ipv4 || ipv6) return "Default route for " + (ipv4 ? "IPv4" : "IPv6") + " only — check the other family"
        return "Selected destinations (split tunnel)"
    }
    function dnsResolverLabel() {
        if (!dnsInfo) return "Unknown"
        var names = dnsInfo.nameservers || []
        if (!names.length) return "No system resolver found"
        var local = names.indexOf("127.0.0.1") >= 0 || names.indexOf("::1") >= 0
        if (local && !dnsInfo.local_running) return "Loopback configured; Unbound not running"
        if (local && names.length === 1) return "Local Unbound cache (" + names[0] + ")"
        if (local) return "Local cache and other resolvers: " + names.join(", ")
        return "System resolver: " + names.join(", ")
    }
    function dnsUpstreamLabel() {
        if (!dnsInfo) return "Unknown"
        if (!dnsInfo.local_active || !dnsInfo.local_running) return "Unbound not selected or not running"
        var forwards = dnsInfo.forwarders || []
        if (!forwards.length) return "Unknown — no public forwarders found"
        var providers = [], transports = []
        for (var i = 0; i < forwards.length; ++i) {
            var transport = forwards[i].tls ? "DNS-over-TLS" : "plain DNS"
            if (transports.indexOf(transport) < 0) transports.push(transport)
            var targets = forwards[i].targets || []
            for (var j = 0; j < targets.length; ++j) {
                var target = targets[j], provider = target
                if (target.endsWith("#cloudflare-dns.com")) provider = "Cloudflare"
                else if (target.endsWith("#dns.google")) provider = "Google"
                if (providers.indexOf(provider) < 0) providers.push(provider)
            }
        }
        return (providers.length ? providers.join(", ") : "Unknown") + " · " + transports.join(", ")
    }
    function dnsRouteLabel() {
        if (!dnsInfo) return "Unknown"
        var routes = dnsInfo.routes || []
        if (!routes.length) return "Unknown — no numeric upstream routes found"
        var names = [], missing = false
        for (var i = 0; i < routes.length; ++i) {
            var iface = routes[i].interface
            if (!iface) missing = true
            else if (names.indexOf(iface) < 0) names.push(iface)
        }
        if (!names.length) return "Unknown — route lookup unavailable"
        return names.join(", ") + (missing ? " + unknown" : "") + " (route table)"
    }
    function requestedDnsLabel() {
        if (!selected || !selected.dns) return "No VPN DNS requested"
        if (!dnsInfo) return selected.dns + " · system status unknown"
        var configured = (dnsInfo.nameservers || []).slice()
        if (dnsInfo.local_active && dnsInfo.local_running) {
            var forwards = dnsInfo.forwarders || []
            for (var i = 0; i < forwards.length; ++i) {
                var targets = forwards[i].targets || []
                for (var j = 0; j < targets.length; ++j)
                    configured.push(targets[j].split("@")[0].split("#")[0].trim())
            }
        }
        var requested = selected.dns.split(",").map(function(item) { return item.trim() }).filter(function(item) { return item.length > 0 })
        var matches = requested.filter(function(item) { return configured.indexOf(item) >= 0 }).length
        var detail = matches === 0 ? "not in system/public forwarders" : matches === requested.length ? "in system/public forwarders" : "partially present"
        return detail + " · " + selected.dns
    }
    function startDns(action) {
        if (dnsProcess.running) return
        dnsAction = action; dnsOutput = ""; dnsError = ""; dnsExit = 0
        dnsExited = false; dnsStdoutDone = false; dnsStderrDone = false
        if (action === "check") { dnsStatus = "Checking system DNS…"; dnsTone = "info" }
        dnsProcess.command = ["sh", dnsBackend, action]
        dnsProcess.running = true
    }
    function finishDns() {
        if (!dnsExited || !dnsStdoutDone || !dnsStderrDone) return
        var payload = null
        try { payload = JSON.parse(dnsOutput) } catch (e) {}
        if (dnsExit !== 0 || !payload || !payload.ok) {
            if (dnsAction === "summary") { dnsInfo = null; dnsSummaryFailed = true }
            dnsTone = "error"
            dnsStatus = payload && payload.message ? payload.message : (dnsError.trim() || "DNS status unavailable.")
        } else if (dnsAction === "summary") {
            dnsInfo = payload
            if (dnsSummaryFailed || dnsStatus === "DNS status loading…" || dnsStatus === "Refreshing DNS status…") {
                dnsStatus = "Configured public DNS and route table; local domains can differ."
                dnsTone = "info"
            }
            dnsSummaryFailed = false
        } else {
            dnsTone = "success"; dnsStatus = payload.message
        }
        if (dnsRefreshPending) {
            dnsRefreshPending = false
            startDns("summary")
        }
    }
    function start(action, name, path) {
        if (busy) return
        if (loading) {
            if (action !== "snapshot") {
                queuedAction = action; queuedName = name || ""; queuedPath = path || ""
                busy = true; statusTimer.stop(); statusTone = "info"; statusMessage = "Starting " + action + "…"
            }
            return
        }
        currentAction = action
        actionName = name || ""
        outputText = ""; errorText = ""; exitCode = 0
        exited = false; stdoutDone = false; stderrDone = false
        loading = action === "snapshot"
        busy = action !== "snapshot"
        if (action === "connect" || action === "disconnect" || action === "restart" || action === "switch" || action === "kill-enable" || action === "kill-disable") {
            invalidateExternalIp()
        }
        if (action === "kill-enable" || action === "kill-disable") { killState = "unknown"; killMessage = "Updating kill switch…" }
        if (busy) { statusTimer.stop(); statusTone = "info"; statusMessage = "Running " + action + "…" }
        if (action === "kill-enable" || action === "kill-disable")
            process.command = ["sh", killBackend, action === "kill-enable" ? "enable" : "disable", name || ""]
        else
            process.command = action === "import" ? ["sh", backend, action, path, name] : action === "switch" ? ["sh", backend, action, name, path] : ["sh", backend, action, name || ""]
        process.running = true
    }
    function finish() {
        if (!exited || !stdoutDone || !stderrDone) return
        var payload = null
        try { payload = JSON.parse(outputText) } catch (e) {}
        var action = currentAction
        busy = false; loading = false
        if (exitCode !== 0 || !payload || !payload.ok) {
            statusTone = "error"
            statusMessage = payload && payload.message ? payload.message : (errorText.trim() || "Unable to complete WireGuard action.")
            if (action === "kill-enable" || action === "kill-disable") refreshKillSwitch()
            if (action === "switch") start("snapshot", "", "")
            runQueuedAction()
            return
        }
        if (action === "snapshot") {
            var interfacesChanged = profilesLoaded && interfaces !== (payload.interfaces || "")
            profiles = activeProfilesFirst(payload.profiles || [])
            interfaces = payload.interfaces || ""
            profilesLoaded = true
            if (interfacesChanged) invalidateExternalIp()
            resolvers = payload.resolvers || ""
            if (!findProfile(selectedName)) selectedName = profiles.length ? profiles[0].name : ""
            if (!payload.wg || !payload.wg_quick) {
                statusTone = "warning"; statusMessage = "WireGuard tools are missing. Install wg and wg-quick."
            } else if (statusMessage === "Loading WireGuard status…") {
                statusTone = "info"; statusMessage = profiles.length ? "Profile status loaded." : "Import a profile to get started."
            }
        } else {
            if (action === "import") { selectedName = actionName; importOpen = false }
            statusTone = "success"; statusMessage = payload.message || "Action completed."
            statusTimer.restart()
            if (action === "kill-enable" || action === "kill-disable") refreshKillSwitch()
            dnsInfo = null
            dnsStatus = "Refreshing DNS status…"
            dnsTone = "info"
            if (dnsProcess.running) dnsRefreshPending = true
            else startDns("summary")
            start("snapshot", "", "")
        }
        runQueuedAction()
    }
    function runQueuedAction() {
        if (!queuedAction) return
        var action = queuedAction, name = queuedName, path = queuedPath
        queuedAction = ""; queuedName = ""; queuedPath = ""
        start(action, name, path)
    }
    function ask(action) {
        if ((!selected && action !== "kill-disable") || busy) return
        pendingFrom = ""
        if (action === "connect" && interfaces.trim()) {
            pendingFrom = interfaces.trim()
            action = "switch"
        }
        pendingAction = action; pendingName = selected ? selected.name : ""; confirmOpen = true
    }
    function confirmText() {
        if (pendingAction === "kill-enable") return "Arm the kill switch for " + pendingName + "? Existing connections will be cleared; LAN access, jail traffic and port forwards may stop. UDP to the VPN endpoint, DHCP and network discovery remain allowed."
        if (pendingAction === "kill-disable") return "Disable or recover the kill switch? Normal network access can resume and traffic may leave outside the VPN."
        if (pendingAction === "switch") return killState === "off" ? "Disconnect " + pendingFrom + " and connect " + pendingName + "? Traffic may use your normal network during the switch or if the new connection fails." : "The kill switch must be disarmed or recovered before switching profiles. It is configured for the current profile."
        if (pendingAction === "connect") return "Connect " + pendingName + "? This may change routes and DNS. " + (killState === "armed" ? "The kill switch is armed." : "Kill-switch protection is not verified.")
        if (pendingAction === "disconnect") return "Disconnect " + pendingName + "? " + (killState === "armed" ? "The kill switch stays armed." : "Traffic may return to your normal network.")
        if (pendingAction === "restart") return "Restart " + pendingName + "? " + (killState === "armed" ? "The kill switch stays armed." : "Traffic may use your normal network during the interruption.")
        return "Import " + importName + "? The private key will be copied to a root-only profile. The original file will remain where it is."
    }
    function refreshKillSwitch() {
        if (killProcess.running) { killRefreshPending = true; return }
        killOutput = ""; killOutputDone = false; killExited = false; killExitCode = 0
        killProcess.command = ["sh", killBackend, "snapshot"]
        killProcess.running = true
    }
    function finishKillSwitch() {
        if (!killOutputDone || !killExited) return
        var payload = null
        try { payload = JSON.parse(killOutput) } catch (e) {}
        if (killExitCode !== 0 || !payload || !payload.ok) {
            killState = "unknown"; killMessage = "Kill-switch status unavailable; protection is not verified."
        } else { killState = payload.state || "unknown"; killMessage = payload.message || "Kill-switch status unavailable." }
        if (killRefreshPending) { killRefreshPending = false; refreshKillSwitch() }
    }
    function invalidateExternalIp() {
        externalGeneration++; externalIpv4 = "Not checked"; externalIpv6 = "Not checked"
    }
    function startAuto(action) {
        if (autoProcess.running) return
        autoOutput = ""; autoOutputDone = false; autoExited = false; autoExitCode = 0
        autoProcess.command = ["sh", autoBackend, action]; autoProcess.running = true
    }
    function finishAuto() {
        if (!autoExited || !autoOutputDone) return
        var payload = null
        try { payload = JSON.parse(autoOutput) } catch (e) {}
        if (autoExitCode === 0 && payload && payload.ok) { autoEnabled = !!payload.enabled; autoLoaded = true }
        else { autoLoaded = false; statusTone = "error"; statusMessage = "Unable to read or update automatic WireGuard login." }
    }
    function refreshExternalIp() {
        if (busy || externalIpProcess.running) return
        externalIpv4 = "Checking…"; externalIpv6 = "Checking…"
        externalRequestGeneration = externalGeneration
        externalOutput = ""; externalExited = false; externalStdoutDone = false; externalStderrDone = false; externalExitCode = 0
        externalIpProcess.command = ["sh", ipBackend]
        externalIpProcess.running = true
    }
    function finishExternalIp() {
        if (!externalExited || !externalStdoutDone || !externalStderrDone) return
        if (externalRequestGeneration === externalGeneration && !busy) {
            var payload = null
            try { payload = JSON.parse(externalOutput) } catch (e) {}
            if (externalExitCode === 0 && payload && payload.ok) {
                externalIpv4 = payload.ipv4 || "Unavailable"; externalIpv6 = payload.ipv6 || "Unavailable"
            } else { externalIpv4 = "Unavailable"; externalIpv6 = "Unavailable" }
        }
    }
    Component.onCompleted: { start("snapshot", "", ""); startDns("summary"); refreshKillSwitch(); startAuto("status") }
    Timer { id: statusTimer; interval: 8000; repeat: false; onTriggered: { if (root.statusTone === "success") { root.statusTone = "info"; root.statusMessage = "" } } }
    Timer { interval: 5000; repeat: true; running: !root.busy && !root.loading && !root.importOpen && !root.confirmOpen; onTriggered: { root.start("snapshot", "", ""); root.refreshKillSwitch() } }
    Timer { interval: 15000; repeat: true; running: !root.busy && !root.importOpen && !root.confirmOpen; onTriggered: root.startDns("summary") }
    Process {
        id: process
        stdout: StdioCollector { onStreamFinished: { root.outputText = this.text; root.stdoutDone = true; root.finish() } }
        stderr: StdioCollector { onStreamFinished: { root.errorText = this.text; root.stderrDone = true; root.finish() } }
        onExited: function(code) { root.exitCode = code; root.exited = true; root.finish() }
    }
    Process {
        id: dnsProcess
        stdout: StdioCollector { onStreamFinished: { root.dnsOutput = this.text; root.dnsStdoutDone = true; root.finishDns() } }
        stderr: StdioCollector { onStreamFinished: { root.dnsError = this.text; root.dnsStderrDone = true; root.finishDns() } }
        onExited: function(code) { root.dnsExit = code; root.dnsExited = true; root.finishDns() }
    }
    Process {
        id: killProcess
        stdout: StdioCollector { onStreamFinished: { root.killOutput = this.text; root.killOutputDone = true; root.finishKillSwitch() } }
        onExited: function(code) { root.killExitCode = code; root.killExited = true; root.finishKillSwitch() }
    }
    Process {
        id: externalIpProcess
        stdout: StdioCollector { onStreamFinished: { root.externalOutput = this.text; root.externalStdoutDone = true; root.finishExternalIp() } }
        stderr: StdioCollector { onStreamFinished: { root.externalStderrDone = true; root.finishExternalIp() } }
        onExited: function(code) { root.externalExitCode = code; root.externalExited = true; root.finishExternalIp() }
    }
    Process {
        id: autoProcess
        stdout: StdioCollector { onStreamFinished: { root.autoOutput = this.text; root.autoOutputDone = true; root.finishAuto() } }
        onExited: function(code) { root.autoExitCode = code; root.autoExited = true; root.finishAuto() }
    }
    Connections { target: Quickshell; function onLastWindowClosed() { Qt.quit() } }
    FileDialog {
        id: filePicker
        parentWindow: window.contentItem.Window.window
        title: "Choose a WireGuard profile"
        nameFilters: ["WireGuard configurations (*.conf)", "All files (*)"]
        onAccepted: {
            root.importPath = decodeURIComponent(selectedFile.toString().replace(/^file:\/\//, ""))
            var filename = root.importPath.split("/").pop().replace(/\.conf$/i, "")
            root.importName = filename.replace(/[^A-Za-z0-9_-]/g, "").slice(0, 15)
        }
    }
    component Button: Rectangle {
        id: button
        property string label: ""
        property string tooltip: ""
        property bool enabledAction: true
        property color tone: root.palette.accent
        signal clicked()
        width: 120; height: 38; radius: 9
        opacity: enabledAction ? 1 : 0.4
        color: buttonMouse.containsMouse && enabledAction ? root.palette.cardHover : root.palette.cardBackground
        border.width: 1; border.color: tone
        Text { anchors.centerIn: parent; text: button.label; color: root.palette.primaryText; font.pixelSize: 12; font.bold: true }
        MouseArea { id: buttonMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: button.enabledAction ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { if (button.enabledAction) button.clicked() } }
        Rectangle {
            visible: button.tooltip !== "" && buttonMouse.containsMouse; z: 3
            width: 330; height: buttonTip.implicitHeight + 20; x: button.width - width; y: button.height + 5; radius: 8
            color: root.palette.cardBackground; border.width: 1; border.color: root.palette.frameBorder
            Text { id: buttonTip; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; text: button.tooltip; color: root.palette.primaryText; font.pixelSize: 11; wrapMode: Text.WordWrap }
        }
    }
    FloatingWindow {
        id: window
        title: "BSDRunner WireGuard"
        visible: true
        minimumSize: Qt.size(950, root.showStatus ? 578 : 520); maximumSize: Qt.size(950, root.showStatus ? 578 : 520)
        color: "transparent"
        Rectangle {
            anchors.fill: parent; color: root.palette.frameBackground
            Column {
                anchors.fill: parent; anchors.margins: 18; spacing: 10
                Row {
                    width: parent.width; height: 56; spacing: 15; z: 2
                    Column {
                        width: parent.width - 435; spacing: 4
                        Text { text: "WIREGUARD VPN"; color: root.palette.accent; font.pixelSize: 12; font.bold: true; font.letterSpacing: 2 }
                        Text { text: "VPN Connections"; color: root.palette.primaryText; font.pixelSize: 25; font.bold: true }
                    }
                    Button { label: "Import profile"; enabledAction: !root.busy; onClicked: { root.importPath = ""; root.importName = ""; root.importOpen = true } }
                    Button { label: "Check DNS"; enabledAction: !dnsProcess.running && !root.busy; onClicked: root.startDns("check") }
                    Button {
                        width: 150
                        label: root.killState === "off" ? "Arm Kill Switch" : root.killState === "armed" ? "Disarm Kill Switch" : root.killState === "degraded" ? "Recover Kill Switch" : "Kill Switch: Unknown"
                        tone: root.killState === "degraded" || root.killState === "unknown" ? root.palette.warning : root.palette.accent
                        tooltip: root.killMessage + " Protection does not persist across reboot."
                        enabledAction: root.killState !== "unknown" && !root.busy && (root.killState !== "off" || (!!root.selected && root.selected.safe))
                        onClicked: root.ask(root.killState === "off" ? "kill-enable" : "kill-disable")
                    }
                }
                Row {
                    width: parent.width; height: 275; spacing: 16
                    Rectangle {
                        width: 238; height: parent.height; radius: 12; color: root.palette.panelBackground; border.width: 1; border.color: root.palette.frameBorder
                        Column {
                            anchors.fill: parent; anchors.margins: 14; spacing: 10
                            Text { text: "PROFILES"; color: root.palette.mutedText; font.pixelSize: 11; font.bold: true }
                            Text { visible: root.profiles.length === 0; width: parent.width; text: "No profiles found. Import a WireGuard .conf file to begin."; color: root.palette.secondaryText; wrapMode: Text.WordWrap; font.pixelSize: 12 }
                            ListView {
                                width: parent.width; height: parent.height - 32; clip: true; spacing: 5; model: root.profiles
                                delegate: Rectangle {
                                    id: row
                                    required property var modelData
                                    width: ListView.view.width; height: 54; radius: 8
                                    color: root.selectedName === modelData.name ? root.palette.cardHover : root.palette.cardBackground
                                    border.width: 1; border.color: root.selectedName === modelData.name ? root.palette.accent : root.palette.frameBorder
                                    Column {
                                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 10; spacing: 3
                                        Text { text: row.modelData.name; color: root.palette.primaryText; font.pixelSize: 13; font.bold: true }
                                        Text { text: !row.modelData.safe ? "Needs review" : row.modelData.active ? "Interface up" : "Disconnected"; color: !row.modelData.safe ? root.palette.warning : row.modelData.active ? root.palette.success : root.palette.mutedText; font.pixelSize: 11 }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedName = row.modelData.name }
                                }
                            }
                        }
                    }
                    Rectangle {
                        width: parent.width - 254; height: parent.height; radius: 12; color: root.palette.panelBackground; border.width: 1; border.color: root.palette.frameBorder
                        Column {
                            anchors.fill: parent; anchors.margins: 18; spacing: 11
                            Row {
                                width: parent.width; height: 32; spacing: 8; z: 2
                                Text { width: 170; anchors.verticalCenter: parent.verticalCenter; text: root.selected ? root.selected.name : "No profile selected"; color: root.palette.primaryText; font.pixelSize: 22; font.bold: true; elide: Text.ElideRight }
                                Column {
                                    width: parent.width - 170 - 18 - 16; anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                    Text { width: parent.width; text: "External IPv4: " + root.externalIpv4; color: root.palette.secondaryText; font.pixelSize: 11; elide: Text.ElideRight }
                                    Text { width: parent.width; text: "External IPv6: " + root.externalIpv6; color: root.palette.secondaryText; font.pixelSize: 11; elide: Text.ElideRight }
                                }
                                Rectangle {
                                    id: ipHelp
                                    anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9
                                    color: root.palette.cardBackground; border.width: 1; border.color: root.palette.mutedText
                                    Text { anchors.centerIn: parent; text: "i"; color: root.palette.secondaryText; font.pixelSize: 11; font.bold: true }
                                    MouseArea { id: ipHelpMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.WhatsThisCursor }
                                    Rectangle {
                                        visible: ipHelpMouse.containsMouse; z: 2; x: -width + ipHelp.width; y: ipHelp.height + 5
                                        width: 380; height: ipHelpText.implicitHeight + 20; radius: 8
                                        color: root.palette.cardBackground; border.width: 1; border.color: root.palette.frameBorder
                                        Text { id: ipHelpText; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10; text: "Check IP makes separate IPv4 and IPv6 requests to ipify.org, which sees their source addresses. Unavailable does not prove that a family is blocked, and the results do not verify browser or other traffic."; color: root.palette.primaryText; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                    }
                                }
                            }
                            Text { width: parent.width; text: !root.selected ? "Import a profile to get started." : !root.selected.safe ? "This profile is insecure or contains unsupported fields. It cannot be connected here." : root.selected.active ? "Interface up — check the handshake and traffic below." : "Disconnected"; color: root.selected && root.selected.active ? root.palette.success : root.palette.secondaryText; wrapMode: Text.WordWrap; font.pixelSize: 12 }
                            Rectangle { width: parent.width; height: 1; color: root.palette.frameBorder; opacity: 0.6 }
                            Grid {
                                width: parent.width; columns: 2; columnSpacing: 12; rowSpacing: 10
                                Repeater {
                                    model: [
                                        {"label":"Endpoint", "value":root.selected && root.selected.endpoint ? root.selected.endpoint : "Available when active"},
                                        {"label":"Latest handshake", "value":root.selected && root.selected.active ? root.handshake(root.selected.handshake) : "Not connected"},
                                        {"label":"Transfer", "value":root.selected && root.selected.active ? root.bytes(root.selected.received) + " received · " + root.bytes(root.selected.sent) + " sent" : "Not connected"},
                                        {"label":"Profile routes", "value":root.selected ? root.routeLabel(root.selected.routes) : "Not available"}
                                    ]
                                    delegate: Column {
                                        id: detail
                                        required property var modelData
                                        width: (parent.width - 12) / 2; spacing: 3
                                        Text { text: detail.modelData.label; color: root.palette.mutedText; font.pixelSize: 11 }
                                        Text { width: parent.width; text: detail.modelData.value; color: root.palette.primaryText; font.pixelSize: 12; elide: Text.ElideRight }
                                    }
                                }
                            }
                            Item { width: 1; height: 5 }
                            Row {
                                width: parent.width; spacing: 8
                                Button { width: (parent.width - 32) / 5; label: "Connect"; enabledAction: !!root.selected && root.selected.safe && !root.selected.active && !root.busy; onClicked: root.ask("connect") }
                                Button { width: (parent.width - 32) / 5; label: "Disconnect"; tone: root.palette.warning; enabledAction: !!root.selected && root.selected.safe && root.selected.active && !root.busy; onClicked: root.ask("disconnect") }
                                Button { width: (parent.width - 32) / 5; label: "Restart"; enabledAction: !!root.selected && root.selected.safe && root.selected.active && !root.busy; onClicked: root.ask("restart") }
                                Button { width: (parent.width - 32) / 5; label: "Refresh"; enabledAction: !root.busy; onClicked: root.start("snapshot", "", "") }
                                Button { width: (parent.width - 32) / 5; label: "Check IP"; enabledAction: !root.busy && !externalIpProcess.running; onClicked: root.refreshExternalIp() }
                            }
                        }
                    }
                }
                Rectangle {
                    width: parent.width; height: 126; radius: 10; color: root.palette.panelBackground; border.width: 1; border.color: root.palette.frameBorder
                    Column {
                        anchors.fill: parent; anchors.margins: 11; spacing: 6
                        Row {
                            width: parent.width; height: 27; z: 2
                            Row {
                                width: parent.width - 180; height: parent.height; spacing: 7
                                Text { anchors.verticalCenter: parent.verticalCenter; text: "DNS"; color: root.palette.accent; font.pixelSize: 13; font.bold: true }
                                Rectangle {
                                    id: dnsHelp
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 18; height: 18; radius: 9
                                    color: root.palette.cardBackground; border.width: 1; border.color: root.palette.mutedText
                                    Text { anchors.centerIn: parent; text: "i"; color: root.palette.secondaryText; font.pixelSize: 11; font.bold: true }
                                    MouseArea { id: dnsHelpMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.WhatsThisCursor }
                                    Rectangle {
                                        visible: dnsHelpMouse.containsMouse; z: 2; x: dnsHelp.width + 7; y: -5
                                        width: 390; height: helpText.implicitHeight + 20; radius: 8
                                        color: root.palette.cardBackground; border.width: 1; border.color: root.palette.frameBorder
                                        Text {
                                            id: helpText
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                                            text: "DNS routes are snapshots, not leak tests. Browser DNS and local-network domains can use different paths."
                                            color: root.palette.primaryText; font.pixelSize: 11; wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                            Button { width: 180; height: 27; label: "Random at login: " + (root.autoLoaded ? (root.autoEnabled ? "On" : "Off") : "Unknown"); tooltip: "Connect one randomly selected valid profile when the desktop starts. This does not protect traffic before login or arm the kill switch."; enabledAction: root.autoLoaded && !autoProcess.running; onClicked: root.startAuto(root.autoEnabled ? "disable" : "enable") }
                        }
                        Grid {
                            width: parent.width; columns: 2; columnSpacing: 14; rowSpacing: 6
                            Repeater {
                                model: [
                                    {"label":"System resolver", "value":root.dnsResolverLabel()},
                                    {"label":"Public forwarders (configured)", "value":root.dnsUpstreamLabel()},
                                    {"label":"DNS destination routes", "value":root.dnsRouteLabel()},
                                    {"label":"VPN-requested DNS", "value":root.requestedDnsLabel()}
                                ]
                                delegate: Row {
                                    id: dnsRow
                                    required property var modelData
                                    width: (parent.width - 14) / 2; spacing: 6
                                    Text { text: dnsRow.modelData.label + ":"; color: root.palette.mutedText; font.pixelSize: 11 }
                                    Text { width: Math.max(0, dnsRow.width - x); text: dnsRow.modelData.value; color: root.palette.primaryText; font.pixelSize: 11; elide: Text.ElideRight }
                                }
                            }
                        }
                        Text { width: parent.width; text: root.dnsStatus; color: root.dnsTone === "error" ? root.palette.danger : root.palette.secondaryText; font.pixelSize: 11; wrapMode: Text.WordWrap }
                    }
                }
                Rectangle {
                    visible: root.showStatus
                    width: parent.width; height: 48; radius: 9; color: root.palette.panelBackground; border.width: 1
                    border.color: root.statusTone === "error" ? root.palette.danger : root.statusTone === "warning" ? root.palette.warning : root.palette.frameBorder
                    Text { anchors.fill: parent; anchors.margins: 10; text: root.statusMessage; color: root.statusTone === "error" ? root.palette.danger : root.palette.secondaryText; wrapMode: Text.WordWrap; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter }
                }
            }
            Rectangle {
                visible: root.importOpen && !root.confirmOpen; anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.6)
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors.centerIn: parent; width: 620; height: 300; radius: 12; color: root.palette.cardBackground; border.width: 1; border.color: root.palette.accent
                    Column {
                        anchors.fill: parent; anchors.margins: 18; spacing: 12
                        Text { text: "Import WireGuard profile"; color: root.palette.primaryText; font.pixelSize: 20; font.bold: true }
                        Text { text: "Choose a .conf file and a short interface name."; color: root.palette.secondaryText; font.pixelSize: 12 }
                        Row {
                            width: parent.width; spacing: 8
                            Rectangle { width: parent.width - 108; height: 38; radius: 7; color: root.palette.panelBackground; Text { anchors.fill: parent; anchors.margins: 8; text: root.importPath || "No file selected"; color: root.palette.primaryText; font.pixelSize: 12; elide: Text.ElideMiddle } }
                            Button { width: 100; label: "Browse…"; onClicked: filePicker.open() }
                        }
                        Text { text: "Profile name (1–15 letters, digits, _ or -)"; color: root.palette.secondaryText; font.pixelSize: 12 }
                        Rectangle { width: parent.width; height: 38; radius: 7; color: root.palette.panelBackground; border.width: 1; border.color: root.palette.frameBorder
                            TextInput { anchors.fill: parent; anchors.margins: 9; text: root.importName; color: root.palette.primaryText; font.pixelSize: 13; clip: true; onTextEdited: root.importName = text }
                        }
                        Text { width: parent.width; text: "Profiles containing scripts, hooks, or unsupported options are rejected. The source file remains unchanged."; color: root.palette.mutedText; font.pixelSize: 11; wrapMode: Text.WordWrap }
                        Row { spacing: 8
                            Button { label: "Cancel"; onClicked: root.importOpen = false }
                            Button { label: "Review import"; enabledAction: root.importPath.length > 0 && root.importName.length > 0; onClicked: { root.pendingAction = "import"; root.confirmOpen = true } }
                        }
                    }
                }
            }
            Rectangle {
                visible: root.confirmOpen; anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.65)
                MouseArea { anchors.fill: parent }
                Rectangle {
                    anchors.centerIn: parent; width: 540; height: 230; radius: 12; color: root.palette.cardBackground; border.width: 1; border.color: root.palette.warning
                    Column {
                        anchors.fill: parent; anchors.margins: 20; spacing: 16
                        Text { text: root.pendingAction === "switch" ? "Switch profiles?" : "Confirm " + root.pendingAction; color: root.palette.primaryText; font.pixelSize: 20; font.bold: true }
                        Text { width: parent.width; height: 90; text: root.confirmText(); color: root.palette.secondaryText; font.pixelSize: 13; wrapMode: Text.WordWrap }
                        Row { spacing: 8
                            Button { label: "Cancel"; onClicked: root.confirmOpen = false }
                            Button { label: "Confirm"; tone: root.palette.warning; enabledAction: root.pendingAction !== "switch" || root.killState === "off"; onClicked: { var action = root.pendingAction; root.confirmOpen = false; root.start(action, action === "import" ? root.importName : root.pendingName, action === "switch" ? root.pendingFrom : root.importPath) } }
                        }
                    }
                }
            }
        }
    }
}
