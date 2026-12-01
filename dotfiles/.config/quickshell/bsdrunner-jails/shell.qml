pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import Qt.labs.settings

ShellRoot {
    id: root

    ThemeLoader {
        id: themeLoader
    }

    Settings {
        id: jailOrderSettings
        fileName: themeLoader.homeDir + "/.config/bsdrunner/jails-order.ini"
        property string order: "[]"
    }

    readonly property var palette: themeLoader.palette
    property bool loading: false
    property bool runningAction: false
    property bool beginnerMapVisible: true
    property bool activityPaneVisible: false
    property string activeTab: "jails"
    property bool manifestLoading: false
    property string manifestPath: ""
    property string manifestContent: ""
    property string manifestOriginalContent: ""
    property string manifestRevision: ""
    property string manifestError: ""
    property bool manifestBusy: false
    property string manifestOperation: ""
    property string manifestResultTone: "info"
    property string manifestResultMessage: ""
    property string manifestResultDetails: ""
    readonly property bool manifestDirty: manifestContent !== manifestOriginalContent
    property string manifestStdoutText: ""
    property string manifestStderrText: ""
    property int manifestExitCode: 0
    property bool manifestExited: false
    property bool manifestStdoutFinished: false
    property bool manifestStderrFinished: false
    property string manifestEditStdoutText: ""
    property string manifestEditStderrText: ""
    property int manifestEditExitCode: 0
    property bool manifestEditExited: false
    property bool manifestEditStdoutFinished: false
    property bool manifestEditStderrFinished: false
    property bool createPreviewLoading: false
    property int wizardStep: 0
    property bool demoMode: false
    property bool creationRunning: false
    property bool storageSetupRunning: false
    property string storageSetupStage: "idle"
    property string storageSetupMessage: ""
    property string storageSetupDetails: ""
    property string storageConfirmation: ""
    property string selectedStoragePool: ""
    property var storageInfo: ({"configured": false, "initialized": false, "prefix": "/usr/local/bastille", "zfs_pool": "", "zfs_prefix": "bastille", "target_dataset": "", "pools": []})
    property string storageStdoutText: ""
    property string storageStderrText: ""
    property int storageExitCode: 0
    property bool storageExited: false
    property bool storageStdoutFinished: false
    property bool storageStderrFinished: false
    property bool networkSetupRunning: false
    property string networkSetupStage: "idle"
    property string networkSetupMessage: ""
    property string networkSetupDetails: ""
    property string networkConfirmation: ""
    property var networkInfo: ({"ready": false, "loopback_ready": false, "pf_running": false, "nat_ready": false, "rdr_anchor_ready": false, "filter_anchor_ready": false, "loopback_interface": "bastille0", "external_interface": "", "recommended_address": "10.0.0.20/24"})
    property string networkStdoutText: ""
    property string networkStderrText: ""
    property int networkExitCode: 0
    property bool networkExited: false
    property bool networkStdoutFinished: false
    property bool networkStderrFinished: false
    property string creationStage: "idle"
    property string creationMessage: ""
    property string creationError: ""
    property string creationConfirmation: ""
    property bool creationBootstrapped: false
    property string provisionAction: ""
    property string provisionNextAction: ""
    property string provisionStdoutText: ""
    property string provisionStderrText: ""
    property int provisionExitCode: 0
    property bool provisionExited: false
    property bool provisionStdoutFinished: false
    property bool provisionStderrFinished: false
    property string statusTone: "info"
    property string statusMessage: "Loading jail status..."
    property string actionDetails: ""
    property string activeActionId: ""
    property string activeActionName: ""
    property string activeActionBackend: ""
    property string activeActionPolicy: ""
    property string activeActionProtocol: ""
    property string activeActionHostPort: ""
    property string activeActionJailPort: ""
    property string activeActionService: ""
    property string activeActionServiceVerb: ""
    property string activeActionResourceProfile: ""
    property string activeActionMemoryMiB: "0"
    property string activeActionCpuCores: "0"
    property string activeActionMaxProcesses: "0"
    property string activeActionSourcePath: ""
    property string activeActionSourceTarget: ""
    property string activeActionLabel: ""
    property string pendingActionId: ""
    property string pendingActionLabel: ""
    property string pendingActionDescription: ""
    property string selectedJailName: ""
    property string selectedJailBackend: ""
    property string selectedBeginnerTopic: "storage"
    property string selectedPreset: "blank"
    property bool technicalDetailsVisible: false
    property string resourceProfile: "recommended"
    property string resourceMemoryGiB: "1"
    property string resourceCpuCores: "1"
    property string resourceMaxProcesses: "256"
    property string deleteConfirmation: ""
    property string sourceFolderPath: ""
    property string sourceFolderName: ""
    property string sourcePickerStdoutText: ""
    property string sourcePickerStderrText: ""
    property int sourcePickerExitCode: 0
    property bool sourcePickerExited: false
    property bool sourcePickerStdoutFinished: false
    property bool sourcePickerStderrFinished: false
    property var blackshipInfo: ({"available": false, "compatible": false, "configured": false, "minimum_version": "0.6.2"})
    property var blackshipJails: []
    property var runningJails: []
    property var configuredJails: []
    property var bastilleJails: []
    property var outboundPolicies: []
    property var portForwards: []
    property var simpleServices: []
    property var sourceAttachments: []
    property var tools: ({})
    property var services: ({})
    property var bastilleReleases: []
    property bool bastilleSetup: false
    property string hostRelease: ""
    property string lastResultTone: "info"
    property string lastResultMessage: "No jail action has run yet."
    property string lastResultTimestamp: ""
    property string snapshotStdoutText: ""
    property string snapshotStderrText: ""
    property int snapshotExitCode: 0
    property bool snapshotExited: false
    property bool snapshotStdoutFinished: false
    property bool snapshotStderrFinished: false
    property string actionStdoutText: ""
    property string actionStderrText: ""
    property int actionExitCode: 0
    property bool actionExited: false
    property bool actionStdoutFinished: false
    property bool actionStderrFinished: false
    property string previewName: ""
    property string previewRelease: "15.0-RELEASE"
    property bool previewReleaseCustomized: false
    property bool previewReleaseCustom: false
    property bool releaseMenuOpen: false
    property string previewJailType: "thick"
    property string previewOutboundPolicy: "internet-only"
    property string forwardProtocol: "tcp"
    property string forwardHostPort: "8080"
    property string forwardJailPort: "80"
    property string previewAddress: "10.0.0.20/24"
    property bool previewAddressCustomized: false
    property bool previewAutostart: false
    property var previewPayload: null
    property string previewError: ""
    property string previewStdoutText: ""
    property string previewStderrText: ""
    property int previewExitCode: 0
    property bool previewExited: false
    property bool previewStdoutFinished: false
    property bool previewStderrFinished: false

    readonly property var jails: mergedJails()
    readonly property var selectedJail: findJail(selectedJailName, selectedJailBackend)
    readonly property var selectedSimpleService: simpleServiceFor(selectedJail, "nginx")
    readonly property var selectedServiceForwards: serviceForwardsFor(selectedJail, selectedSimpleService)
    readonly property var selectedSourceAttachments: sourceAttachmentsFor(selectedJail)
    readonly property bool wizardBusy: createPreviewLoading || creationRunning || storageSetupRunning || networkSetupRunning
    readonly property var wizardSteps: ["Storage", "Userland", "Network", "Config", "Lifecycle"]
    readonly property var outboundPolicyChoices: [
        {"id": "internet-only", "label": "Internet only", "detail": "DNS + public • Recommended"},
        {"id": "lan", "label": "LAN + Internet", "detail": "Private and public networks"},
        {"id": "none", "label": "No outbound", "detail": "Block new connections"}
    ]
    readonly property var starterChoices: [
        {"id": "blank", "label": "Blank FreeBSD", "detail": "Learn or build your own service"},
        {"id": "nginx", "label": "nginx web", "detail": "Small private welcome site"},
        {"id": "postgres", "label": "PostgreSQL", "detail": "Private app database"},
        {"id": "ollama", "label": "Ollama • Experimental", "detail": blackshipInfo.rctl_enabled === false ? "Requires RCTL + reboot" : "CPU-only local AI API"}
    ]
    readonly property int wizardCaptionFontSize: 12
    readonly property int wizardBodyFontSize: 13
    readonly property int wizardControlFontSize: 14
    readonly property int wizardHeadingFontSize: 16
    readonly property int wizardPlanFontSize: 15
    readonly property var beginnerTopics: [
        {
            "id": "storage",
            "title": "1. Storage",
            "body": "A jail needs a filesystem root. ZFS datasets are the cleanest place to keep those roots.",
            "detail": "BSDRunner uses POOL/bsdrunner/blackship for new managed service jails. Existing Bastille and native jail storage stays untouched."
        },
        {
            "id": "userland",
            "title": "2. Userland",
            "body": "FreeBSD does not create a full system tree by itself. You fetch or extract a release first.",
            "detail": "Blackship prepares the FreeBSD release and validates the selected starter Jailfile before it creates the service root."
        },
        {
            "id": "network",
            "title": "3. Network",
            "body": "A private jail address needs a loopback interface and PF NAT before it can reach the network.",
            "detail": "Blackship owns the private bridge and per-jail rules. BSDRunner supplies subnet NAT, outbound policy, and the required PF anchor namespaces."
        },
        {
            "id": "config",
            "title": "4. Config",
            "body": "jail.conf gives the jail a name, path, hostname, network address, and startup behavior.",
            "detail": "The config is the contract between the host and the jail. It points at the root path, names the jail, chooses networking, controls devfs, and decides whether service jail start should include it."
        },
        {
            "id": "lifecycle",
            "title": "5. Lifecycle",
            "body": "Once configured, start, stop, restart, and console are the everyday operations.",
            "detail": "After setup, jails feel like small service machines. Start boots the jail, console gets you inside, restart applies many config changes, and stop shuts the contained userland down."
        }
    ]
    readonly property var selectedBeginner: findBeginnerTopic(selectedBeginnerTopic)

    function toneColor(tone) {
        switch (tone) {
        case "success":
            return palette.success
        case "warning":
            return palette.warning
        case "error":
            return palette.danger
        default:
            return palette.accent
        }
    }

    function mergedJails() {
        var merged = []
        var seen = {}
        addJails(merged, seen, blackshipJails || [])
        addJails(merged, seen, bastilleJails || [])
        addJails(merged, seen, runningJails || [])
        addJails(merged, seen, configuredJails || [])
        var order = savedJailOrder()
        var sorted = []
        for (var i = 0; i < order.length; i += 1) {
            for (var j = 0; j < merged.length; j += 1) {
                if (jailKey(merged[j]) === order[i] && sorted.indexOf(merged[j]) < 0)
                    sorted.push(merged[j])
            }
        }
        for (var k = 0; k < merged.length; k += 1) {
            if (sorted.indexOf(merged[k]) < 0)
                sorted.push(merged[k])
        }
        return sorted
    }

    function jailKey(jail) {
        return JSON.stringify([jail.backend || "native", jail.name || ""])
    }

    function savedJailOrder() {
        try {
            var order = JSON.parse(jailOrderSettings.order)
            return Array.isArray(order) ? order : []
        } catch (error) {
            return []
        }
    }

    function moveJail(from, to) {
        var current = jails.slice()
        if (from < 0 || from >= current.length || to < 0 || to >= current.length || from === to)
            return
        current.splice(to, 0, current.splice(from, 1)[0])
        var order = current.map(function(jail) { return jailKey(jail) })
        var saved = savedJailOrder()
        for (var i = 0; i < saved.length; i += 1) {
            if (order.indexOf(saved[i]) < 0)
                order.push(saved[i])
        }
        jailOrderSettings.order = JSON.stringify(order)
    }

    function normalizedBlackshipJails(info) {
        var result = []
        var report = info && info.inventory && info.inventory.data ? info.inventory.data : null
        var rows = report && report.jails ? report.jails : []
        var metadata = info && info.managed ? info.managed : []
        var statsRows = info && info.stats && info.stats.data ? info.stats.data : []
        for (var i = 0; i < rows.length; i += 1) {
            var row = rows[i]
            if (!row.managed)
                continue
            var managed = null
            for (var m = 0; m < metadata.length; m += 1) {
                if (metadata[m].name === (row.service_name || row.full_name)) {
                    managed = metadata[m]
                    break
                }
            }
            var rawState = (row.state || (row.running ? "Running" : "Stopped")).toLowerCase()
            var preset = managed ? managed.preset || "blank" : "blank"
            var tags = row.tags || []
            if (tags.indexOf("nginx") >= 0)
                preset = "nginx"
            else if (tags.indexOf("postgres") >= 0)
                preset = "postgres"
            else if (tags.indexOf("ollama") >= 0)
                preset = "ollama"
            var purpose = preset === "nginx" ? "Private nginx web server" : preset === "postgres" ? "Private PostgreSQL database" : preset === "ollama" ? "Experimental CPU-only local AI" : "Blank FreeBSD jail"
            var stats = null
            for (var s = 0; s < statsRows.length; s += 1) {
                if (statsRows[s].name === row.full_name) {
                    stats = statsRows[s]
                    break
                }
            }
            var healthSummary = row.health || null
            var healthLabel = row.running ? "Not checked" : "Stopped"
            if (healthSummary) {
                if (healthSummary.configured === false) {
                    healthLabel = "Not configured"
                } else if (healthSummary.status) {
                    healthLabel = healthSummary.status.replace(/_/g, " ")
                    healthLabel = healthLabel.charAt(0).toUpperCase() + healthLabel.slice(1)
                }
                if (healthSummary.reason === "stopped")
                    healthLabel = "Stopped"
                else if (healthSummary.reason === "stale_jid")
                    healthLabel = "Waiting for a fresh check"
                else if (healthSummary.reason === "state_unavailable")
                    healthLabel = "Health unavailable"
            }
            result.push({
                "name": row.service_name || row.full_name,
                "full_name": row.full_name,
                "backend": "blackship",
                "manager": "blackship",
                "state": row.running || rawState === "up" ? "Running" : "Stopped",
                "jid": row.jid,
                "release": row.release || "",
                "hostname": row.hostname || "",
                "ipv4": row.ip || (row.ips && row.ips.length > 0 ? row.ips[0] : ""),
                "path": row.path || "",
                "dependencies": row.depends_on || [],
                "network": row.networks && row.networks.length > 0 ? row.networks.join(", ") : "bsdrunner",
                "autostart": row.autostart === true || (!row.hasOwnProperty("autostart") && managed && managed.autostart) ? "On" : "Off",
                "preset": preset,
                "purpose": purpose,
                "health": healthLabel,
                "limits": managed && managed.limits ? managed.limits : {"enabled": false, "memory": "", "cpu": "", "maxproc": "", "advanced": false},
                "resources": stats ? stats.cpu_percent + "% CPU • " + stats.rss_mib + " MiB RAM • " + stats.processes + " processes" : (row.running ? "Usage unavailable" : "No current usage")
            })
        }
        return result
    }

    function addJails(target, seen, source) {
        for (var i = 0; i < source.length; i += 1) {
            var jail = source[i]
            var identities = []
            if (jail.name)
                identities.push(jail.name)
            if (jail.full_name && jail.full_name !== jail.name)
                identities.push(jail.full_name)
            if (identities.length === 0)
                identities.push(jail.hostname || jail.path || jail.jid)
            var duplicate = false
            for (var keyIndex = 0; keyIndex < identities.length; keyIndex += 1) {
                var candidateKey = identities[keyIndex] ? "jail:" + identities[keyIndex] : ""
                if (candidateKey && seen[candidateKey]) {
                    duplicate = true
                    break
                }
            }
            if (duplicate || identities.length === 0 || !identities[0])
                continue
            for (var aliasIndex = 0; aliasIndex < identities.length; aliasIndex += 1)
                seen["jail:" + identities[aliasIndex]] = true
            target.push(jail)
        }
    }

    function findJail(name, backend) {
        var all = jails
        for (var i = 0; i < all.length; i += 1) {
            if (all[i].name === name && all[i].backend === backend)
                return all[i]
        }
        return null
    }

    function findBeginnerTopic(topicId) {
        for (var i = 0; i < beginnerTopics.length; i += 1) {
            if (beginnerTopics[i].id === topicId)
                return beginnerTopics[i]
        }
        return beginnerTopics.length > 0 ? beginnerTopics[0] : null
    }

    function selectJail(jail) {
        selectedJailName = jail ? jail.name || "" : ""
        selectedJailBackend = jail ? jail.backend || "native" : ""
        clearPendingAction()
    }

    function resourceMemoryMiB(value) {
        var match = String(value || "").trim().toLowerCase().match(/^([0-9]+)([kmgt]?)$/)
        if (!match)
            return 0
        var amount = parseInt(match[1], 10)
        if (match[2] === "k")
            return Math.round(amount / 1024)
        if (match[2] === "g")
            return amount * 1024
        if (match[2] === "t")
            return amount * 1024 * 1024
        return amount
    }

    function formatMemoryMiB(value) {
        var memory = Number(value || 0)
        if (memory >= 1024) {
            var gib = memory / 1024
            return gib.toFixed(memory % 1024 === 0 ? 0 : 1) + " GiB"
        }
        return memory + " MiB"
    }

    function hostMemoryMiB() {
        var host = blackshipInfo && blackshipInfo.host && blackshipInfo.host.data ? blackshipInfo.host.data : null
        return host && host.memory && host.memory.physical_bytes ? Math.floor(host.memory.physical_bytes / 1024 / 1024) : 0
    }

    function hostCpuCount() {
        var host = blackshipInfo && blackshipInfo.host && blackshipInfo.host.data ? blackshipInfo.host.data : null
        return host && host.cpu && host.cpu.online ? Number(host.cpu.online) : 1
    }

    function recommendedResourceLimits(jail) {
        var preset = jail ? jail.preset || "blank" : "blank"
        var memory = preset === "nginx" ? 512 : preset === "postgres" ? 2048 : preset === "ollama" ? Math.max(4096, Math.floor((hostMemoryMiB() || 8192) * 0.75)) : 1024
        var cores = preset === "postgres" ? 2 : preset === "ollama" ? 4 : 1
        cores = Math.max(1, Math.min(cores, hostCpuCount()))
        var processes = preset === "nginx" ? 128 : preset === "ollama" ? 512 : 256
        return {"memory_mib": memory, "cpu_cores": cores, "maxproc": processes}
    }

    function currentLimitsMatchRecommendation(jail) {
        if (!jail || !jail.limits || !jail.limits.enabled || jail.limits.advanced)
            return false
        var recommended = recommendedResourceLimits(jail)
        return resourceMemoryMiB(jail.limits.memory) === recommended.memory_mib
            && Number(jail.limits.cpu || 0) === recommended.cpu_cores * 100
            && Number(jail.limits.maxproc || 0) === recommended.maxproc
    }

    function resourceLimitsSummary(jail) {
        if (!jail || !jail.limits || !jail.limits.enabled)
            return "No RCTL ceilings configured"
        var memory = resourceMemoryMiB(jail.limits.memory)
        var cores = Number(jail.limits.cpu || 0) / 100
        var summary = formatMemoryMiB(memory) + " memory • " + cores + " CPU core" + (cores === 1 ? "" : "s") + " • " + (jail.limits.maxproc || "?") + " processes"
        return jail.limits.advanced ? summary + " • Advanced settings present" : summary
    }

    function openResourceLimits() {
        if (!selectedJail || selectedJail.backend !== "blackship")
            return
        var recommended = recommendedResourceLimits(selectedJail)
        var limits = selectedJail.limits || {"enabled": false}
        resourceProfile = !limits.enabled ? "none" : currentLimitsMatchRecommendation(selectedJail) ? "recommended" : "custom"
        var currentMemory = resourceMemoryMiB(limits.memory)
        resourceMemoryGiB = ((currentMemory || recommended.memory_mib) / 1024).toFixed(1).replace(/\.0$/, "")
        resourceCpuCores = String(limits.cpu ? Number(limits.cpu) / 100 : recommended.cpu_cores)
        resourceMaxProcesses = String(limits.maxproc || recommended.maxproc)
        clearPendingAction()
        activeTab = "resources"
    }

    function closeResourceLimits() {
        if (runningAction)
            return
        clearPendingAction()
        activeTab = "jails"
    }

    function openDeleteJail() {
        if (!selectedJail || selectedJail.backend !== "blackship" || runningAction)
            return
        deleteConfirmation = ""
        actionDetails = ""
        clearPendingAction()
        activeTab = "delete"
    }

    function closeDeleteJail() {
        if (runningAction)
            return
        deleteConfirmation = ""
        activeTab = "jails"
    }

    function sourceAttachmentsFor(jail) {
        var matches = []
        if (!jail)
            return matches
        for (var i = 0; i < sourceAttachments.length; i += 1) {
            if (sourceAttachments[i].name === jail.name)
                matches.push(sourceAttachments[i])
        }
        return matches
    }

    function sourceFolderBaseName(path) {
        var normalized = String(path || "").replace(/\/+$/, "")
        var parts = normalized.split("/")
        var candidate = parts.length > 0 ? parts[parts.length - 1] : "source"
        candidate = candidate.replace(/[^A-Za-z0-9_.-]/g, "-")
        return candidate.length > 0 ? candidate : "source"
    }

    function chooseSourceFolder(path) {
        sourceFolderPath = String(path || "")
        sourceFolderName = sourceFolderBaseName(sourceFolderPath)
        actionDetails = ""
    }

    function browseSourceFolder() {
        if (runningAction || sourcePickerProcess.running)
            return
        sourcePickerStdoutText = ""
        sourcePickerStderrText = ""
        sourcePickerExitCode = 0
        sourcePickerExited = false
        sourcePickerStdoutFinished = false
        sourcePickerStderrFinished = false
        actionDetails = ""
        sourcePickerProcess.running = true
    }

    function maybeFinalizeSourcePicker() {
        if (!sourcePickerExited || !sourcePickerStdoutFinished || !sourcePickerStderrFinished)
            return
        var selectedPath = sourcePickerStdoutText.trim()
        if (sourcePickerExitCode === 0) {
            if (selectedPath.length > 0)
                chooseSourceFolder(selectedPath)
            return
        }
        actionDetails = sourcePickerStderrText.trim().length > 0
            ? sourcePickerStderrText.trim()
            : "BSDRunner Files could not open the folder picker."
    }

    function openSourceFolders() {
        if (!selectedJail || selectedJail.backend !== "blackship" || runningAction)
            return
        sourceFolderPath = ""
        sourceFolderName = ""
        actionDetails = ""
        clearPendingAction()
        activeTab = "sources"
    }

    function closeSourceFolders() {
        if (runningAction)
            return
        activeTab = "jails"
    }

    function sourceAttachmentReady() {
        if (!selectedJail || selectedJail.backend !== "blackship" || (selectedJail.state || "").toLowerCase() !== "running")
            return false
        return sourceFolderPath.indexOf("/") === 0 && /^[A-Za-z0-9_.-]+$/.test(sourceFolderName)
            && sourceFolderName !== "." && sourceFolderName !== ".."
    }

    function attachSourceFolder() {
        if (demoMode || runningAction || !sourceAttachmentReady())
            return
        activeActionId = "blackship-source-attach"
        activeActionName = selectedJail.name
        activeActionBackend = selectedJail.backend
        activeActionSourcePath = sourceFolderPath
        activeActionSourceTarget = "/workspace/" + sourceFolderName
        activeActionLabel = "Attaching source folder"
        runActionProcess()
    }

    function detachSourceFolder(attachment) {
        if (!selectedJail || !attachment || demoMode || runningAction)
            return
        activeActionId = "blackship-source-detach"
        activeActionName = selectedJail.name
        activeActionBackend = selectedJail.backend
        activeActionSourcePath = ""
        activeActionSourceTarget = attachment.target
        activeActionLabel = "Detaching source folder"
        runActionProcess()
    }

    function deleteDataDescription(jail) {
        if (!jail)
            return "all data stored inside it"
        if (jail.preset === "postgres")
            return "the PostgreSQL databases, users, configuration, and all other data stored inside it"
        if (jail.preset === "nginx")
            return "the nginx website, configuration, installed packages, and all other data stored inside it"
        if (jail.preset === "ollama")
            return "downloaded models, Ollama data, configuration, and all other data stored inside it"
        return "its FreeBSD userland, installed packages, configuration, and all data stored inside it"
    }

    function stopJailBeforeDelete() {
        if (!selectedJail || !canStop(selectedJail) || runningAction)
            return
        activeActionId = "stop"
        activeActionName = selectedJail.name
        activeActionBackend = selectedJail.backend
        activeActionLabel = "Stopping " + selectedJail.name
        runActionProcess()
    }

    function permanentlyDeleteJail() {
        if (!selectedJail || selectedJail.backend !== "blackship" || (selectedJail.state || "").toLowerCase() === "running"
                || deleteConfirmation !== selectedJail.name || demoMode || runningAction)
            return
        activeActionId = "blackship-delete"
        activeActionName = selectedJail.name
        activeActionBackend = selectedJail.backend
        activeActionLabel = "Permanently deleting " + selectedJail.name
        runActionProcess()
    }

    function resourceProfileAllowed(profile) {
        if (!selectedJail || selectedJail.backend !== "blackship" || (selectedJail.limits && selectedJail.limits.advanced))
            return false
        if (profile === "none")
            return selectedJail.preset !== "ollama"
        return blackshipInfo.rctl_enabled === true
    }

    function resourceInputsValid() {
        if (!resourceProfileAllowed(resourceProfile))
            return false
        if (resourceProfile !== "custom")
            return true
        var memoryMiB = Math.round(Number(resourceMemoryGiB) * 1024)
        var cores = Number(resourceCpuCores)
        var processes = Number(resourceMaxProcesses)
        var minimumMemory = selectedJail && selectedJail.preset === "ollama" ? 4096 : 128
        var maximumPercent = selectedJail && selectedJail.preset === "ollama" ? 0.75 : 0.90
        var maximumMemory = hostMemoryMiB() > 0 ? Math.floor(hostMemoryMiB() * maximumPercent) : 9007199254740991
        return memoryMiB >= minimumMemory && memoryMiB <= maximumMemory
            && Number.isInteger(cores) && cores >= 1 && cores <= hostCpuCount()
            && Number.isInteger(processes) && processes >= 32 && processes <= 4096
    }

    function proposedResourceLimits() {
        if (resourceProfile === "none")
            return {"memory_mib": 0, "cpu_cores": 0, "maxproc": 0}
        if (resourceProfile === "recommended")
            return recommendedResourceLimits(selectedJail)
        return {
            "memory_mib": Math.round(Number(resourceMemoryGiB) * 1024),
            "cpu_cores": Number(resourceCpuCores),
            "maxproc": Number(resourceMaxProcesses)
        }
    }

    function resourceReviewText() {
        if (resourceProfile === "none")
            return "Remove the memory, CPU, and process ceilings. The jail will share host resources without BSDRunner-managed RCTL limits."
        var proposal = proposedResourceLimits()
        return formatMemoryMiB(proposal.memory_mib) + " memory • " + proposal.cpu_cores + " CPU core" + (proposal.cpu_cores === 1 ? "" : "s") + " • " + proposal.maxproc + " processes. These are maximums, not reservations."
    }

    function prepareResourceAction() {
        if (demoMode || !resourceInputsValid())
            return
        var proposal = proposedResourceLimits()
        requestAction("blackship-resources|" + resourceProfile + "|" + proposal.memory_mib + "|" + proposal.cpu_cores + "|" + proposal.maxproc,
                      "Apply resource limits",
                      resourceReviewText() + ((selectedJail.state || "").toLowerCase() === "running" ? " Blackship will apply this live without restarting the jail." : " The limits will apply the next time the jail starts."))
    }

    function jailNameInUse(candidate) {
        var all = jails
        for (var i = 0; i < all.length; i += 1) {
            if (all[i].name === candidate || all[i].full_name === candidate)
                return true
        }
        var managed = blackshipInfo && blackshipInfo.managed ? blackshipInfo.managed : []
        for (var m = 0; m < managed.length; m += 1) {
            if (managed[m].name === candidate)
                return true
        }
        return false
    }

    function suggestedPresetName(presetId) {
        if (presetId === "blank")
            return ""
        var suffix = 1
        var candidate = presetId + "_" + suffix
        while (jailNameInUse(candidate)) {
            suffix += 1
            candidate = presetId + "_" + suffix
        }
        return candidate
    }

    function selectStarterPreset(presetId) {
        var changed = selectedPreset !== presetId
        selectedPreset = presetId
        if (changed || previewName.length === 0)
            previewName = suggestedPresetName(presetId)
        invalidateCreatePlan()
    }

    function headline() {
        if (!tools.jls && !tools.bastille && !blackshipInfo.available)
            return "No Jail Tools"
        if (jails.length === 0)
            return "No Jails Yet"
        if (runningCount() > 0)
            return runningCount() + " Running"
        return "Jails Ready"
    }

    function headlineTone() {
        if (!tools.jls && !tools.bastille && !blackshipInfo.available)
            return "error"
        if (runningCount() > 0)
            return "success"
        if (jails.length > 0)
            return "warning"
        return "info"
    }

    function runningCount() {
        var count = 0
        for (var i = 0; i < jails.length; i += 1) {
            if ((jails[i].state || "").toLowerCase() === "running")
                count += 1
        }
        return count
    }

    function backendLabel(jail) {
        if (!jail)
            return "No backend"
        if (jail.backend === "blackship")
            return "Managed by Blackship"
        if (jail.backend === "bastille")
            return "Managed by Bastille"
        return "External jail"
    }

    function managerLabel(jail) {
        if (!jail)
            return "None"
        if (jail.backend === "blackship")
            return "Blackship"
        if (jail.backend === "bastille")
            return "Bastille"
        if (jail.backend === "native")
            return "Native"
        return "External"
    }

    function stateTone(jail) {
        if (!jail)
            return "info"
        var state = (jail.state || "").toLowerCase()
        if (state === "running")
            return "success"
        if (state === "configured" || state === "stopped")
            return "warning"
        return "info"
    }

    function compactTimestamp(value) {
        if (!value || value.length === 0)
            return ""
        var parts = value.split(" ")
        if (parts.length >= 2)
            return parts[1].replace(/:[0-9][0-9]$/, "")
        return value
    }

    function firstNonEmptyLine(value) {
        if (!value || value.length === 0)
            return ""
        var lines = value.split("\n")
        for (var i = 0; i < lines.length; i += 1) {
            var line = lines[i].replace(/^\s+|\s+$/g, "")
            if (line.length > 0)
                return line
        }
        return ""
    }

    function normalizedHostRelease(value) {
        var release = (value || "").replace(/^\s+|\s+$/g, "")
        if (!/^[0-9]+\.[0-9]+-RELEASE(-p[0-9]+)?$/.test(release))
            return ""
        return release.replace(/-p[0-9]+$/, "")
    }

    function defaultPreviewRelease() {
        var hostDefault = normalizedHostRelease(hostRelease)
        if (hostDefault.length > 0)
            return hostDefault
        if (bastilleReleases.length > 0)
            return bastilleReleases[bastilleReleases.length - 1]
        return "15.0-RELEASE"
    }

    function releaseIsBootstrapped(value) {
        for (var i = 0; i < bastilleReleases.length; i += 1) {
            if (bastilleReleases[i] === value)
                return true
        }
        return false
    }

    function releaseChoices() {
        var choices = []
        var seen = {}
        var hostDefault = normalizedHostRelease(hostRelease)
        if (hostDefault.length > 0) {
            choices.push({"value": hostDefault, "label": hostDefault, "detail": "Host match • Recommended", "custom": false})
            seen[hostDefault] = true
        }
        for (var i = bastilleReleases.length - 1; i >= 0; i -= 1) {
            var release = bastilleReleases[i]
            if (!release || seen[release])
                continue
            choices.push({"value": release, "label": release, "detail": "Bootstrapped • Ready", "custom": false})
            seen[release] = true
        }
        choices.push({"value": "", "label": "Custom release…", "detail": "Enter another compatible FreeBSD release", "custom": true})
        return choices
    }

    function releaseSelectionDetail() {
        if (previewReleaseCustom)
            return "Custom release"
        if (previewRelease === normalizedHostRelease(hostRelease))
            return "Host match • Recommended"
        if (releaseIsBootstrapped(previewRelease))
            return "Bootstrapped • Ready"
        return "Selected release"
    }

    function chooseRelease(choice) {
        releaseMenuOpen = false
        if (choice.custom) {
            previewReleaseCustom = true
            previewReleaseCustomized = true
            Qt.callLater(function () { previewReleaseInput.forceActiveFocus() })
            return
        }
        previewRelease = choice.value
        previewReleaseCustom = false
        previewReleaseCustomized = true
        invalidateCreatePlan()
    }

    function chooseJailType(jailType) {
        if (jailType !== "thick" && jailType !== "thin")
            return
        previewJailType = jailType
        invalidateCreatePlan()
    }

    function chooseOutboundPolicy(policy) {
        if (policy !== "internet-only" && policy !== "lan" && policy !== "none")
            return
        previewOutboundPolicy = policy
        invalidateCreatePlan()
    }

    function outboundPolicyFor(jail) {
        if (!jail)
            return "lan"
        for (var i = 0; i < outboundPolicies.length; i += 1) {
            var entry = outboundPolicies[i]
            if (entry.name === jail.name || (entry.ipv4 && entry.ipv4 === jail.ipv4))
                return entry.policy || "lan"
        }
        return "lan"
    }

    function outboundPolicyLabel(policy) {
        if (policy === "internet-only")
            return "Internet only"
        if (policy === "none")
            return "No outbound"
        return "LAN + Internet"
    }

    function portForwardsFor(jail) {
        var matches = []
        if (!jail)
            return matches
        for (var i = 0; i < portForwards.length; i += 1) {
            var entry = portForwards[i]
            if (entry.name === jail.name || (entry.ipv4 && entry.ipv4 === jail.ipv4))
                matches.push(entry)
        }
        return matches
    }

    function validForwardPort(value) {
        var text = String(value || "")
        if (!/^[0-9]+$/.test(text))
            return false
        var port = Number(text)
        return port >= 1 && port <= 65535
    }

    function forwardInputValid() {
        return validForwardPort(forwardHostPort) && validForwardPort(forwardJailPort)
    }

    function requestForwardAdd() {
        if (!forwardInputValid())
            return
        requestAction("forward-add|" + forwardProtocol + "|" + forwardHostPort + "|" + forwardJailPort,
                      "Add port forward",
                      "Expose host " + forwardHostPort + "/" + forwardProtocol.toUpperCase() + " to " + selectedJail.name + ":" + forwardJailPort + " and reload PF?")
    }

    function simpleServiceFor(jail, serviceName) {
        if (!jail)
            return null
        for (var i = 0; i < simpleServices.length; i += 1) {
            var entry = simpleServices[i]
            if (entry.service === serviceName && (entry.name === jail.name || (entry.ipv4 && entry.ipv4 === jail.ipv4)))
                return entry
        }
        return null
    }

    function serviceForwardsFor(jail, service) {
        var matches = []
        if (!jail || !service)
            return matches
        var jailForwards = portForwardsFor(jail)
        for (var i = 0; i < jailForwards.length; i += 1) {
            var entry = jailForwards[i]
            if (String(entry.protocol || "").toLowerCase() === "tcp" && Number(entry.jail_port) === Number(service.port))
                matches.push(entry)
        }
        return matches
    }

    function serviceForwardLabel(forwards, service) {
        if (!forwards || forwards.length === 0 || !service)
            return "Create port forward"
        var hostPorts = []
        for (var i = 0; i < forwards.length; i += 1)
            hostPorts.push(String(forwards[i].host_port))
        return "Host :" + hostPorts.join(", :") + " → nginx :" + service.port
    }

    function serviceVerbLabel(verb) {
        if (verb === "install")
            return "Install + start"
        if (verb === "enable")
            return "Enable at boot"
        if (verb === "disable")
            return "Disable at boot"
        return verb.charAt(0).toUpperCase() + verb.slice(1)
    }

    function requestServiceAction(verb) {
        if (!selectedSimpleService)
            return
        var label = serviceVerbLabel(verb)
        var description = verb === "install"
            ? "Install nginx in " + selectedJail.name + ", enable it at boot, and start it now? This downloads packages inside the jail."
            : label + " nginx in " + selectedJail.name + "?"
        requestAction("service-action|nginx|" + verb, label + " nginx", description)
    }

    function prepareServiceForward() {
        if (!selectedSimpleService)
            return
        forwardProtocol = "tcp"
        forwardJailPort = String(selectedSimpleService.port || 80)
        if (!validForwardPort(forwardHostPort))
            forwardHostPort = "8080"
        statusTone = "info"
        statusMessage = "Prepared TCP forwarding fields for nginx."
    }

    function statusDetailText() {
        if ((statusTone === "error" || lastResultTone === "error") && actionDetails.length > 0)
            return firstNonEmptyLine(actionDetails)
        if (lastResultTimestamp.length > 0)
            return "Updated " + compactTimestamp(lastResultTimestamp)
        return ""
    }

    function valueOrUnknown(value) {
        if (!value || value === "-" || value === "unknown")
            return "Unknown"
        return value
    }

    function canStart(jail) {
        return jail && (jail.state || "").toLowerCase() !== "running"
    }

    function canStop(jail) {
        return jail && (jail.state || "").toLowerCase() === "running"
    }

    function canConsole(jail) {
        return canStop(jail)
    }

    function actionAvailable(actionId) {
        if (!selectedJail || runningAction)
            return false
        if (actionId.indexOf("policy-set|") === 0)
            return (selectedJail.backend === "bastille" || selectedJail.backend === "blackship") && selectedJail.ipv4 && selectedJail.ipv4 !== "unknown"
        if (actionId.indexOf("forward-add|") === 0 || actionId.indexOf("forward-remove|") === 0)
            return (selectedJail.backend === "bastille" || selectedJail.backend === "blackship") && selectedJail.ipv4 && selectedJail.ipv4 !== "unknown"
        if (actionId.indexOf("service-action|") === 0)
            return selectedJail.backend === "bastille" && (selectedJail.state || "").toLowerCase() === "running" && selectedJail.ipv4 && selectedJail.ipv4 !== "unknown" && selectedSimpleService && selectedSimpleService.status_known
        if (actionId === "blackship-postgres-reset")
            return selectedJail.backend === "blackship" && selectedJail.preset === "postgres" && canStop(selectedJail)
        if (actionId.indexOf("blackship-autostart|") === 0)
            return selectedJail.backend === "blackship"
        if (actionId === "open-resource-limits")
            return selectedJail.backend === "blackship"
        if (actionId === "open-source-folders")
            return selectedJail.backend === "blackship" && (selectedJail.state || "").toLowerCase() === "running"
        if (actionId === "open-delete-jail")
            return selectedJail.backend === "blackship"
        if (actionId.indexOf("blackship-resources|") === 0)
            return selectedJail.backend === "blackship" && resourceInputsValid()
        if (actionId === "start")
            return canStart(selectedJail)
        if (actionId === "stop")
            return canStop(selectedJail)
        if (actionId === "restart")
            return selectedJail.state === "running"
        if (actionId === "console")
            return canConsole(selectedJail)
        return true
    }

    function requestAction(actionId, label, description) {
        if (!actionAvailable(actionId))
            return
        pendingActionId = actionId
        pendingActionLabel = label
        pendingActionDescription = description
    }

    function clearPendingAction() {
        pendingActionId = ""
        pendingActionLabel = ""
        pendingActionDescription = ""
    }

    function confirmPendingAction() {
        if (!pendingActionId || !selectedJail)
            return
        if (pendingActionId.indexOf("policy-set|") === 0) {
            activeActionId = "policy-set"
            activeActionPolicy = pendingActionId.split("|")[1]
            activeActionProtocol = ""
            activeActionHostPort = ""
            activeActionJailPort = ""
            activeActionService = ""
            activeActionServiceVerb = ""
        } else if (pendingActionId.indexOf("forward-add|") === 0 || pendingActionId.indexOf("forward-remove|") === 0) {
            var forwardParts = pendingActionId.split("|")
            activeActionId = forwardParts[0]
            activeActionPolicy = ""
            activeActionProtocol = forwardParts[1]
            activeActionHostPort = forwardParts[2]
            activeActionJailPort = forwardParts[3]
            activeActionService = ""
            activeActionServiceVerb = ""
        } else if (pendingActionId.indexOf("service-action|") === 0) {
            var serviceParts = pendingActionId.split("|")
            activeActionId = serviceParts[0]
            activeActionPolicy = ""
            activeActionProtocol = ""
            activeActionHostPort = ""
            activeActionJailPort = ""
            activeActionService = serviceParts[1]
            activeActionServiceVerb = serviceParts[2]
        } else if (pendingActionId.indexOf("blackship-autostart|") === 0) {
            activeActionId = "blackship-autostart"
            activeActionPolicy = pendingActionId.split("|")[1]
            activeActionProtocol = ""
            activeActionHostPort = ""
            activeActionJailPort = ""
            activeActionService = ""
            activeActionServiceVerb = ""
        } else if (pendingActionId.indexOf("blackship-resources|") === 0) {
            var resourceParts = pendingActionId.split("|")
            activeActionId = "blackship-resource-limits"
            activeActionResourceProfile = resourceParts[1]
            activeActionMemoryMiB = resourceParts[2]
            activeActionCpuCores = resourceParts[3]
            activeActionMaxProcesses = resourceParts[4]
            activeActionPolicy = ""
            activeActionProtocol = ""
            activeActionHostPort = ""
            activeActionJailPort = ""
            activeActionService = ""
            activeActionServiceVerb = ""
        } else {
            activeActionId = pendingActionId
            activeActionPolicy = ""
            activeActionProtocol = ""
            activeActionHostPort = ""
            activeActionJailPort = ""
            activeActionService = ""
            activeActionServiceVerb = ""
        }
        activeActionName = selectedJail.name
        activeActionBackend = activeActionId === "policy-set" || activeActionId.indexOf("forward-") === 0 || activeActionId === "service-action" ? selectedJail.ipv4 : selectedJail.backend || "native"
        activeActionLabel = pendingActionLabel
        clearPendingAction()
        runActionProcess()
    }

    function runActionProcess() {
        runningAction = true
        activityPaneVisible = true
        actionDetails = ""
        statusTone = "info"
        statusMessage = activeActionLabel + "..."
        actionStdoutText = ""
        actionStderrText = ""
        actionExitCode = 0
        actionExited = false
        actionStdoutFinished = false
        actionStderrFinished = false
        actionProcess.running = true
    }

    function openCreatePreview() {
        activeTab = "create"
        wizardStep = 0
        previewName = suggestedPresetName(selectedPreset)
        previewPayload = null
        previewError = ""
        creationStage = "idle"
        creationMessage = ""
        creationError = ""
        creationConfirmation = ""
        creationBootstrapped = false
        storageConfirmation = ""
        storageSetupStage = "idle"
        storageSetupMessage = ""
        storageSetupDetails = ""
        networkConfirmation = ""
        networkSetupStage = "idle"
        networkSetupMessage = ""
        networkSetupDetails = ""
        releaseMenuOpen = false
        chooseDefaultStoragePool()
        if (!previewAddressCustomized) {
            if (blackshipInfo && blackshipInfo.recommended_address)
                previewAddress = blackshipInfo.recommended_address
            else if (networkInfo && networkInfo.recommended_address)
                previewAddress = networkInfo.recommended_address
        }
    }

    function closeCreatePreview() {
        if (wizardBusy)
            return
        releaseMenuOpen = false
        activeTab = "jails"
    }

    function openManifestViewer() {
        if (!selectedJail || selectedJail.backend !== "blackship" || manifestProcess.running)
            return
        activeTab = "manifest"
        beginManifestLoad(false)
    }

    function beginManifestLoad(preserveResult) {
        if (manifestProcess.running)
            return
        manifestLoading = true
        manifestPath = "/usr/local/etc/bsdrunner/blackship.d/" + selectedJailName + ".toml"
        if (!preserveResult) {
            manifestContent = ""
            manifestOriginalContent = ""
            manifestRevision = ""
            manifestResultTone = "info"
            manifestResultMessage = ""
            manifestResultDetails = ""
        }
        manifestError = ""
        manifestStdoutText = ""
        manifestStderrText = ""
        manifestExitCode = 0
        manifestExited = false
        manifestStdoutFinished = false
        manifestStderrFinished = false
        manifestProcess.running = true
    }

    function closeManifestViewer() {
        if (manifestLoading || manifestBusy)
            return
        if (manifestContent !== manifestOriginalContent) {
            manifestResultTone = "warning"
            manifestResultMessage = "This manifest has unsaved changes."
            manifestResultDetails = "Apply the changes or choose Revert before leaving the editor."
            return
        }
        activeTab = "jails"
    }

    function revertManifestEdits() {
        if (manifestLoading || manifestBusy)
            return
        manifestContent = manifestOriginalContent
        manifestResultTone = "info"
        manifestResultMessage = "Reverted the unsaved edits."
        manifestResultDetails = "The installed manifest was not changed."
    }

    function startManifestOperation(operation) {
        if (manifestLoading || manifestBusy || manifestContent === manifestOriginalContent || manifestRevision.length === 0)
            return
        manifestOperation = operation
        manifestBusy = true
        manifestResultTone = "info"
        manifestResultMessage = operation === "apply" ? "Applying the candidate manifest…" : "Planning the candidate manifest…"
        manifestResultDetails = ""
        manifestEditStdoutText = ""
        manifestEditStderrText = ""
        manifestEditExitCode = 0
        manifestEditExited = false
        manifestEditStdoutFinished = false
        manifestEditStderrFinished = false
        manifestEditProcess.running = true
    }

    function maybeFinalizeManifest() {
        if (!manifestExited || !manifestStdoutFinished || !manifestStderrFinished)
            return
        manifestLoading = false
        var payload = null
        try {
            payload = JSON.parse(manifestStdoutText || "{}")
        } catch (error) {
            manifestError = manifestStderrText || "The manifest viewer received invalid JSON."
            return
        }
        if (manifestExitCode !== 0 || !payload.ok) {
            manifestError = payload.message || manifestStderrText || "Unable to load the Blackship manifest."
            return
        }
        manifestPath = payload.path || manifestPath
        manifestContent = payload.content || ""
        manifestOriginalContent = manifestContent
        manifestRevision = payload.revision || ""
    }

    function maybeFinalizeManifestEdit() {
        if (!manifestEditExited || !manifestEditStdoutFinished || !manifestEditStderrFinished)
            return
        manifestBusy = false
        var payload = null
        try {
            payload = JSON.parse(manifestEditStdoutText || "{}")
        } catch (error) {
            payload = null
        }
        if (payload && payload.ok && manifestEditExitCode === 0) {
            manifestResultTone = "success"
            manifestResultMessage = payload.message || "Manifest operation completed."
            manifestResultDetails = payload.details || ""
            if (manifestOperation === "apply") {
                manifestOriginalContent = manifestContent
                beginManifestLoad(true)
                refreshSnapshot()
            }
        } else if (payload) {
            manifestResultTone = "error"
            manifestResultMessage = payload.message || "Manifest operation failed."
            manifestResultDetails = payload.details || manifestEditStderrText || ""
        } else {
            manifestResultTone = "error"
            manifestResultMessage = "The manifest editor received invalid JSON."
            manifestResultDetails = manifestEditStderrText || manifestEditStdoutText || ""
        }
        manifestOperation = ""
    }

    function invalidateCreatePlan() {
        previewPayload = null
        previewError = ""
        creationConfirmation = ""
        creationStage = "idle"
        creationMessage = ""
        creationError = ""
    }

    function storagePools() {
        return storageInfo && storageInfo.pools ? storageInfo.pools : []
    }

    function storageReady() {
        return blackshipInfo && blackshipInfo.compatible && blackshipInfo.configured
    }

    function chooseDefaultStoragePool() {
        var pools = storagePools()
        if (storageInfo && storageInfo.zfs_pool && storageInfo.zfs_pool.length > 0) {
            selectedStoragePool = storageInfo.zfs_pool
            return
        }
        if (selectedStoragePool.length > 0 && pools.indexOf(selectedStoragePool) >= 0)
            return
        selectedStoragePool = pools.length > 0 ? pools[0] : ""
    }

    function cycleStoragePool() {
        if (storageSetupRunning)
            return
        var pools = storagePools()
        if (pools.length < 2)
            return
        var index = pools.indexOf(selectedStoragePool)
        selectedStoragePool = pools[(index + 1) % pools.length]
        storageConfirmation = ""
        storageSetupStage = "idle"
        storageSetupMessage = ""
        storageSetupDetails = ""
    }

    function storageTargetDataset() {
        if (selectedStoragePool.length > 0)
            return selectedStoragePool + "/bsdrunner/blackship"
        if (storageInfo && storageInfo.target_dataset && storageInfo.target_dataset.length > 0)
            return storageInfo.target_dataset
        if (selectedStoragePool.length === 0)
            return "No target available"
        var prefix = storageInfo && storageInfo.zfs_prefix ? storageInfo.zfs_prefix : "bastille"
        return selectedStoragePool + "/" + prefix
    }

    function canConfigureStorage() {
        if (demoMode || storageSetupRunning || storageReady())
            return false
        if (!blackshipInfo.compatible)
            return storageConfirmation === (blackshipInfo.minimum_version || "0.6.2")
        return selectedStoragePool.length > 0 && storageConfirmation === selectedStoragePool
    }

    function startStorageSetup() {
        if (!canConfigureStorage())
            return
        storageSetupRunning = true
        storageSetupStage = "configuring"
        storageSetupMessage = blackshipInfo.compatible ? "Configuring Blackship storage and private networking on " + selectedStoragePool + "…" : "Installing verified Blackship " + (blackshipInfo.minimum_version || "0.6.2") + "…"
        storageSetupDetails = ""
        storageStdoutText = ""
        storageStderrText = ""
        storageExitCode = 0
        storageExited = false
        storageStdoutFinished = false
        storageStderrFinished = false
        storageSetupProcess.running = true
    }

    function maybeFinalizeStorageSetup() {
        if (!storageExited || !storageStdoutFinished || !storageStderrFinished)
            return
        storageSetupRunning = false
        var payload = null
        try {
            payload = JSON.parse(storageStdoutText || "{}")
        } catch (error) {
            payload = null
        }
        if (storageExitCode !== 0 || !payload || !payload.ok) {
            storageSetupStage = "failed"
            storageSetupMessage = payload ? payload.message || "Storage setup failed." : "The Jails backend returned invalid storage data."
            storageSetupDetails = payload ? payload.details || storageStderrText : storageStderrText
            return
        }
        storageSetupStage = "complete"
        storageSetupMessage = payload.message || "Completed Blackship setup step."
        storageSetupDetails = payload.details || ""
        storageConfirmation = ""
        statusTone = "success"
        statusMessage = storageSetupMessage
        actionDetails = storageSetupDetails
        refreshSnapshot()
    }

    function networkReady() {
        return storageReady()
    }

    function canConfigureNetwork() {
        return false
    }

    function startNetworkSetup() {
        if (!canConfigureNetwork())
            return
        networkSetupRunning = true
        networkSetupStage = "configuring"
        networkSetupMessage = "Configuring Bastille loopback and BSDRunner PF jail rules…"
        networkSetupDetails = ""
        networkStdoutText = ""
        networkStderrText = ""
        networkExitCode = 0
        networkExited = false
        networkStdoutFinished = false
        networkStderrFinished = false
        networkSetupProcess.running = true
    }

    function maybeFinalizeNetworkSetup() {
        if (!networkExited || !networkStdoutFinished || !networkStderrFinished)
            return
        networkSetupRunning = false
        var payload = null
        try {
            payload = JSON.parse(networkStdoutText || "{}")
        } catch (error) {
            payload = null
        }
        if (networkExitCode !== 0 || !payload || !payload.ok) {
            networkSetupStage = "failed"
            networkSetupMessage = payload ? payload.message || "Jail network setup failed." : "The Jails backend returned invalid network data."
            networkSetupDetails = payload ? payload.details || networkStderrText : networkStderrText
            return
        }
        networkSetupStage = "complete"
        networkSetupMessage = payload.message || "Configured Bastille jail networking."
        networkSetupDetails = payload.details || ""
        networkConfirmation = ""
        statusTone = "success"
        statusMessage = networkSetupMessage
        actionDetails = networkSetupDetails
        refreshSnapshot()
    }

    function wizardCanContinue() {
        if (wizardBusy)
            return false
        if (wizardStep === 0)
            return storageReady()
        if (wizardStep === 1)
            return previewRelease.length > 0
        if (wizardStep === 2)
            return previewAddress.length > 0 && networkReady()
        if (wizardStep === 3)
            return previewName.length > 0 && previewAddress.length > 0
        return false
    }

    function previousWizardStep() {
        if (!wizardBusy && wizardStep > 0) {
            releaseMenuOpen = false
            wizardStep -= 1
            creationConfirmation = ""
            creationStage = "idle"
            creationMessage = ""
            creationError = ""
        }
    }

    function nextWizardStep() {
        if (!wizardCanContinue())
            return
        releaseMenuOpen = false
        if (wizardStep < 3) {
            wizardStep += 1
            return
        }
        wizardStep = 4
        creationConfirmation = ""
        creationStage = "idle"
        creationMessage = ""
        creationError = ""
        runCreatePreview()
    }

    function selectWizardStep(step) {
        if (wizardBusy || step < 0 || step >= wizardStep || creationStage === "complete")
            return
        wizardStep = step
        creationConfirmation = ""
        creationStage = "idle"
        creationMessage = ""
        creationError = ""
    }

    function runCreatePreview() {
        if (createPreviewProcess.running)
            return
        createPreviewLoading = true
        previewPayload = null
        previewError = ""
        previewStdoutText = ""
        previewStderrText = ""
        previewExitCode = 0
        previewExited = false
        previewStdoutFinished = false
        previewStderrFinished = false
        createPreviewProcess.running = true
    }

    function startGuidedCreation() {
        if (wizardBusy || demoMode || !previewPayload || !previewPayload.ready || creationConfirmation !== previewName)
            return
        creationRunning = true
        creationError = ""
        creationMessage = ""
        creationBootstrapped = false
        if (previewPayload.backend !== "blackship" && previewPayload.checks && !previewPayload.checks.release_bootstrapped) {
            creationStage = "bootstrapping"
            creationMessage = "Downloading and preparing " + previewRelease + "…"
            startProvisionAction("bootstrap")
        } else {
            creationStage = "creating"
            creationMessage = "Creating " + previewName + "…"
            startProvisionAction(previewPayload.backend === "blackship" ? "blackship-create" : "create")
        }
    }

    function startProvisionAction(actionId) {
        provisionAction = actionId
        provisionStdoutText = ""
        provisionStderrText = ""
        provisionExitCode = 0
        provisionExited = false
        provisionStdoutFinished = false
        provisionStderrFinished = false
        provisionProcess.running = true
    }

    function maybeFinalizeProvision() {
        if (!provisionExited || !provisionStdoutFinished || !provisionStderrFinished)
            return
        var payload = null
        try {
            payload = JSON.parse(provisionStdoutText || "{}")
        } catch (error) {
            payload = null
        }
        if (provisionExitCode !== 0 || !payload || !payload.ok) {
            creationRunning = false
            creationStage = "failed"
            creationError = payload ? payload.message || "Jail creation failed." : "The Jails backend returned invalid creation data."
            creationMessage = payload ? payload.details || provisionStderrText : provisionStderrText
            if (provisionAction === "blackship-create") {
                selectedJailName = previewName
                selectedJailBackend = "blackship"
                refreshSnapshot()
            }
            return
        }
        if (provisionAction === "bootstrap") {
            creationBootstrapped = true
            creationStage = "creating"
            creationMessage = "Release ready. Creating " + previewName + "…"
            provisionNextAction = "create"
            provisionContinueTimer.restart()
            return
        }
        creationRunning = false
        creationStage = "complete"
        creationMessage = payload.message || "Created " + previewName + "."
        creationError = ""
        statusTone = "success"
        statusMessage = creationMessage
        actionDetails = payload.details || ""
        selectedJailName = previewName
        selectedJailBackend = provisionAction === "blackship-create" ? "blackship" : "bastille"
        refreshSnapshot()
    }

    function wizardDetailText() {
        if (wizardStep === 0) {
            var storageLines = ["INSTALL + STORAGE", "", "New BSDRunner jails use one managed Blackship project. The first setup installs Blackship if needed, then places releases and jail roots under POOL/bsdrunner/blackship.", ""]
            if (storageReady()) {
                storageLines.push("[ok] Blackship " + (blackshipInfo.version || (blackshipInfo.minimum_version || "0.6.2") + "+") + " is compatible.")
                storageLines.push("[ok] Managed manifest: /usr/local/etc/bsdrunner/blackship.toml")
                storageLines.push("[ok] Dataset: " + storageTargetDataset())
            } else {
                storageLines.push("SELECTED PLAN")
                storageLines.push(blackshipInfo.compatible ? "[ok] Compatible Blackship installed" : "[ ] Install verified Blackship " + (blackshipInfo.minimum_version || "0.6.2"))
                storageLines.push("Pool: " + (selectedStoragePool || "No ZFS pool detected"))
                storageLines.push("Dataset: " + storageTargetDataset())
                storageLines.push("Private network: bsdrunner on blackship0")
                storageLines.push("")
                storageLines.push("The installer verifies the pinned SHA-256 and validates Blackship's capabilities. Project setup validates the candidate manifest before atomic installation and adds only the required PF NAT and anchors.")
            }
            if (storageSetupStage === "failed") {
                storageLines.push("")
                storageLines.push("[!] " + storageSetupMessage)
                if (storageSetupDetails.length > 0)
                    storageLines.push(storageSetupDetails)
            }
            return storageLines.join("\n")
        }
        if (wizardStep === 1)
            return "USERLAND\n\nChoose a FreeBSD release no newer than the host. Blackship validates the starter Jailfile and prepares an isolated root for the selected service.\n\nSelected starter: " + selectedPreset + "\nRelease: " + previewRelease + "\nHost: " + (hostRelease || "Unknown")
        if (wizardStep === 2) {
            var networkLines = ["NETWORK", "", "The jail gets a stable private address. It can make allowed outbound connections, but no LAN port is exposed unless you confirm a separate port-forward action.", ""]
            networkLines.push((networkReady() ? "[ok] " : "[!] ") + "Blackship network bsdrunner on blackship0")
            networkLines.push((networkReady() ? "[ok] " : "[!] ") + "BSDRunner PF NAT + Blackship anchors")
            networkLines.push("")
            networkLines.push("Jail address: " + previewAddress)
            networkLines.push("External interface: " + (networkInfo.external_interface || "Not detected"))
            networkLines.push("")
            networkLines.push("Project setup validates the generated manifest, creates the private network, then renders, validates, installs, and reloads BSDRunner's managed PF profile.")
            if (networkSetupStage === "failed") {
                networkLines.push("")
                networkLines.push("[!] " + networkSetupMessage)
                if (networkSetupDetails.length > 0)
                    networkLines.push(networkSetupDetails)
            }
            return networkLines.join("\n")
        }
        if (wizardStep === 3)
            return "CONFIG\n\nGive the jail a unique name and choose whether it starts at boot. The selected address is " + previewAddress + ". The backend rechecks the name, address, active routes, and network readiness immediately before creation."

        var progress = ""
        if (creationStage === "bootstrapping")
            progress = "PROGRESS\n[>] Bootstrapping " + previewRelease + "\n[ ] Creating " + previewName + "\n\n"
        else if (creationStage === "creating")
            progress = "PROGRESS\n" + (creationBootstrapped ? "[ok] Release bootstrapped\n" : "[ok] Release already available\n") + "[>] Creating " + previewName + "\n\n"
        else if (creationStage === "complete") {
            progress = "COMPLETE\n[ok] " + creationMessage + "\n\n"
            if (actionDetails.length > 0)
                progress += "RESULT — COPY ONE-TIME CREDENTIALS NOW\n" + actionDetails + "\n\n"
        }
        else if (creationStage === "failed")
            progress = "NEEDS ATTENTION\n[!] " + creationError + "\n" + creationMessage + "\n\n"
        return progress + createPreviewText()
    }

    function maybeFinalizeCreatePreview() {
        if (!previewExited || !previewStdoutFinished || !previewStderrFinished)
            return
        createPreviewLoading = false
        var payload = null
        try {
            payload = JSON.parse(previewStdoutText || "{}")
        } catch (error) {
            previewError = "The Jails backend returned invalid preview data."
            return
        }
        if (previewExitCode !== 0 || !payload.ok) {
            previewError = payload.message || previewStderrText || "Unable to build the create preview."
            return
        }
        previewPayload = payload
    }

    function createPreviewText() {
        if (previewError.length > 0)
            return previewError
        if (!previewPayload)
            return "Enter the proposed jail details, then generate a read-only plan. No commands will run."

        if (previewPayload.backend === "blackship") {
            var starterLines = [previewPayload.ready ? "READY TO CREATE" : "NEEDS ATTENTION"]
            starterLines.push("Starter: " + (previewPayload.label || selectedPreset))
            starterLines.push("Purpose: " + (previewPayload.description || "Managed FreeBSD service"))
            starterLines.push("Release: " + previewRelease)
            starterLines.push("Private address: " + previewAddress)
            starterLines.push("Outbound: " + outboundPolicyLabel(previewOutboundPolicy))
            starterLines.push("Starts at boot: " + (previewAutostart ? "Yes" : "No (recommended default)"))
            starterLines.push("Packages: " + ((previewPayload.packages || []).join(", ") || "None"))
            starterLines.push("Expected ports: " + ((previewPayload.ports || []).join(", ") || "None"))
            if (selectedPreset === "ollama")
                starterLines.push("Guidance: 8 GiB RAM minimum, 20 GiB free before models; CPU only; no GPU passthrough.")
            starterLines.push("")
            starterLines.push("BLACKSHIP OPERATIONS")
            var starterCommands = previewPayload.commands || []
            for (var c = 0; c < starterCommands.length; c += 1)
                starterLines.push("$ " + starterCommands[c])
            var starterNotes = previewPayload.notes || []
            for (var n = 0; n < starterNotes.length; n += 1)
                if (starterNotes[n]) starterLines.push("! " + starterNotes[n])
            return starterLines.join("\n")
        }
        var checks = previewPayload.checks || {}
        var lines = ["READINESS"]
        lines.push((checks.bastille_installed ? "[ok] " : "[!] ") + "Bastille installed")
        lines.push((checks.storage_configured ? "[ok] " : "[!] ") + "Bastille storage configured")
        lines.push((checks.network_ready ? "[ok] " : "[!] ") + "Bastille loopback and PF jail rules ready")
        lines.push((checks.dns_ready ? "[ok] " : "[!] ") + "Reachable DNS resolver available")
        lines.push((checks.bastille_setup ? "[ok] " : "[plan] ") + "Bastille inventory " + (checks.bastille_setup ? "readable" : "will initialize during bootstrap"))
        lines.push((checks.name_available ? "[ok] " : "[!] ") + "Jail name available")
        lines.push((checks.address_available ? "[ok] " : "[!] ") + "IP address available")
        lines.push((checks.address_route_safe ? "[ok] " : "[!] ") + "IP address does not overlap an active host route")
        lines.push("[plan] Outbound policy: " + outboundPolicyLabel(previewPayload.inputs ? previewPayload.inputs.outbound_policy : previewOutboundPolicy))
        lines.push((checks.host_compatible ? "[ok] " : "[!] ") + "Host release compatible" + (checks.host_release ? " (" + checks.host_release + ")" : ""))
        lines.push((checks.release_bootstrapped ? "[ok] " : "[plan] ") + "Release " + (checks.release_bootstrapped ? "already bootstrapped" : "will be bootstrapped"))
        lines.push("")
        lines.push("COMMANDS")
        var commands = previewPayload.commands || []
        for (var i = 0; i < commands.length; i += 1)
            lines.push("$ " + commands[i])
        lines.push("")
        lines.push("NOTES")
        var notes = previewPayload.notes || []
        for (var j = 0; j < notes.length; j += 1)
            lines.push("• " + notes[j])
        return lines.join("\n")
    }

    function refreshSnapshot() {
        if (snapshotProcess.running)
            return
        loading = true
        snapshotStdoutText = ""
        snapshotStderrText = ""
        snapshotExitCode = 0
        snapshotExited = false
        snapshotStdoutFinished = false
        snapshotStderrFinished = false
        snapshotProcess.running = true
    }

    function maybeFinalizeSnapshot() {
        if (!snapshotExited || !snapshotStdoutFinished || !snapshotStderrFinished)
            return
        applySnapshot(snapshotStdoutText, snapshotExitCode, snapshotStderrText)
    }

    function maybeFinalizeAction() {
        if (!actionExited || !actionStdoutFinished || !actionStderrFinished)
            return
        applyActionResult(actionStdoutText, actionExitCode, actionStderrText)
    }

    function applySnapshot(text, exitCode, stderrText) {
        loading = false
        var payload = null

        try {
            payload = JSON.parse(text || "{}")
        } catch (error) {
            statusTone = "error"
            statusMessage = "The Jails backend returned invalid JSON."
            actionDetails = stderrText || text || ""
            return
        }

        if (exitCode !== 0 || !payload.ok) {
            statusTone = "error"
            statusMessage = payload.message || stderrText || "Unable to load jail status."
            return
        }

        tools = payload.tools || {}
        services = payload.services || {}
        demoMode = payload.demo || false
        bastilleReleases = payload.bastille_releases || []
        bastilleSetup = payload.bastille_setup || false
        storageInfo = payload.storage || {"configured": bastilleSetup, "initialized": bastilleSetup, "prefix": "/usr/local/bastille", "zfs_pool": "", "zfs_prefix": "bastille", "target_dataset": "", "pools": []}
        chooseDefaultStoragePool()
        networkInfo = payload.network || {"ready": false, "loopback_ready": false, "pf_running": false, "nat_ready": false, "rdr_anchor_ready": false, "filter_anchor_ready": false, "loopback_interface": "bastille0", "external_interface": "", "recommended_address": "10.0.0.20/24"}
        if (!previewAddressCustomized && networkInfo.recommended_address)
            previewAddress = networkInfo.recommended_address
        hostRelease = payload.host_release || ""
        if (!previewReleaseCustomized) {
            previewRelease = defaultPreviewRelease()
            previewReleaseCustom = false
        }
        runningJails = payload.running || []
        configuredJails = payload.configured || []
        bastilleJails = payload.bastille || []
        outboundPolicies = payload.outbound_policies || []
        portForwards = payload.port_forwards || []
        simpleServices = payload.simple_services || []
        sourceAttachments = payload.source_attachments || []
        blackshipInfo = payload.blackship || {"available": false, "compatible": false, "configured": false, "minimum_version": "0.6.2"}
        blackshipJails = normalizedBlackshipJails(blackshipInfo)
        if (!previewAddressCustomized && blackshipInfo.recommended_address)
            previewAddress = blackshipInfo.recommended_address
        lastResultTone = payload.last_result ? payload.last_result.tone || "info" : "info"
        lastResultMessage = payload.last_result ? payload.last_result.message || payload.message : payload.message
        lastResultTimestamp = payload.last_result ? payload.last_result.timestamp || "" : ""
        statusTone = lastResultTone
        statusMessage = payload.message || "Loaded jail status."

        if (jails.length > 0 && !findJail(selectedJailName, selectedJailBackend))
            selectJail(jails[0])
        else if (jails.length === 0)
            selectJail(null)
    }

    function applyActionResult(text, exitCode, stderrText) {
        runningAction = false
        var completedDelete = activeActionId === "blackship-delete"
        var payload = null

        try {
            payload = JSON.parse(text || "{}")
        } catch (error) {
            payload = null
        }

        if (payload && payload.ok && exitCode === 0) {
            statusTone = activeActionId === "stop" ? "warning" : "success"
            statusMessage = payload.message || "Jail action completed."
            actionDetails = payload.details || ""
        } else if (payload) {
            statusTone = "error"
            statusMessage = payload.message || "Jail action failed."
            actionDetails = payload.details || stderrText || ""
        } else {
            statusTone = "error"
            statusMessage = "The Jails backend returned invalid JSON."
            actionDetails = stderrText || text || ""
        }

        activeActionId = ""
        activeActionName = ""
        activeActionBackend = ""
        activeActionPolicy = ""
        activeActionProtocol = ""
        activeActionHostPort = ""
        activeActionJailPort = ""
        activeActionService = ""
        activeActionServiceVerb = ""
        activeActionResourceProfile = ""
        activeActionMemoryMiB = "0"
        activeActionCpuCores = "0"
        activeActionMaxProcesses = "0"
        activeActionSourcePath = ""
        activeActionSourceTarget = ""
        activeActionLabel = ""
        if (completedDelete) {
            deleteConfirmation = ""
            activeTab = "jails"
        }
        refreshSnapshot()
    }

    Component.onCompleted: refreshSnapshot()

    Process {
        id: snapshotProcess
        property var controller: root

        command: ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "snapshot"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                snapshotProcess.controller.snapshotStdoutText = text
                snapshotProcess.controller.snapshotStdoutFinished = true
                snapshotProcess.controller.maybeFinalizeSnapshot()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                snapshotProcess.controller.snapshotStderrText = text
                snapshotProcess.controller.snapshotStderrFinished = true
                snapshotProcess.controller.maybeFinalizeSnapshot()
            }
        }
        onExited: function (exitCode) {
            snapshotProcess.controller.snapshotExitCode = exitCode
            snapshotProcess.controller.snapshotExited = true
            snapshotProcess.controller.maybeFinalizeSnapshot()
        }
    }

    Process {
        id: actionProcess
        property var controller: root

        command: root.activeActionId === "policy-set"
            ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "policy-set", root.activeActionName, root.activeActionBackend, root.activeActionPolicy, root.activeActionName]
            : root.activeActionId === "forward-add" || root.activeActionId === "forward-remove"
                ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", root.activeActionId, root.activeActionName, root.activeActionBackend, root.activeActionProtocol, root.activeActionHostPort, root.activeActionJailPort, root.activeActionName]
                : root.activeActionId === "service-action"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "service-action", root.activeActionName, root.activeActionBackend, root.activeActionService, root.activeActionServiceVerb, root.activeActionName]
                : root.activeActionId === "blackship-postgres-reset"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-postgres-reset", root.activeActionName, root.activeActionName]
                : root.activeActionId === "blackship-autostart"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-autostart", root.activeActionName, root.activeActionPolicy, root.activeActionName]
                : root.activeActionId === "blackship-resource-limits"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-resource-limits", root.activeActionName, root.activeActionResourceProfile, root.activeActionMemoryMiB, root.activeActionCpuCores, root.activeActionMaxProcesses, root.activeActionName]
                : root.activeActionId === "blackship-delete"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-delete", root.activeActionName, root.activeActionName]
                : root.activeActionId === "blackship-source-attach"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-source-attach", root.activeActionName, root.activeActionSourcePath, root.activeActionSourceTarget, root.activeActionName]
                : root.activeActionId === "blackship-source-detach"
                    ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-source-detach", root.activeActionName, root.activeActionSourceTarget, root.activeActionName]
                : ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", root.activeActionId, root.activeActionName, root.activeActionBackend]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                actionProcess.controller.actionStdoutText = text
                actionProcess.controller.actionStdoutFinished = true
                actionProcess.controller.maybeFinalizeAction()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                actionProcess.controller.actionStderrText = text
                actionProcess.controller.actionStderrFinished = true
                actionProcess.controller.maybeFinalizeAction()
            }
        }
        onExited: function (exitCode) {
            actionProcess.controller.actionExitCode = exitCode
            actionProcess.controller.actionExited = true
            actionProcess.controller.maybeFinalizeAction()
        }
    }

    Process {
        id: createPreviewProcess
        property var controller: root

        command: ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-preset-preview", root.selectedPreset, root.previewName, root.previewRelease, root.previewAddress, root.previewAutostart ? "yes" : "no", root.previewOutboundPolicy]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                createPreviewProcess.controller.previewStdoutText = text
                createPreviewProcess.controller.previewStdoutFinished = true
                createPreviewProcess.controller.maybeFinalizeCreatePreview()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                createPreviewProcess.controller.previewStderrText = text
                createPreviewProcess.controller.previewStderrFinished = true
                createPreviewProcess.controller.maybeFinalizeCreatePreview()
            }
        }
        onExited: function (exitCode) {
            createPreviewProcess.controller.previewExitCode = exitCode
            createPreviewProcess.controller.previewExited = true
            createPreviewProcess.controller.maybeFinalizeCreatePreview()
        }
    }

    Process {
        id: manifestProcess
        property var controller: root

        command: ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-manifest-view", root.selectedJailName]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                manifestProcess.controller.manifestStdoutText = text
                manifestProcess.controller.manifestStdoutFinished = true
                manifestProcess.controller.maybeFinalizeManifest()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                manifestProcess.controller.manifestStderrText = text
                manifestProcess.controller.manifestStderrFinished = true
                manifestProcess.controller.maybeFinalizeManifest()
            }
        }
        onExited: function (exitCode) {
            manifestProcess.controller.manifestExitCode = exitCode
            manifestProcess.controller.manifestExited = true
            manifestProcess.controller.maybeFinalizeManifest()
        }
    }

    Process {
        id: manifestEditProcess
        property var controller: root

        command: [
            "sh",
            themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh",
            root.manifestOperation === "apply" ? "blackship-manifest-apply" : "blackship-manifest-preview",
            root.selectedJailName,
            root.manifestRevision
        ]
        stdinEnabled: true
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                manifestEditProcess.controller.manifestEditStdoutText = text
                manifestEditProcess.controller.manifestEditStdoutFinished = true
                manifestEditProcess.controller.maybeFinalizeManifestEdit()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                manifestEditProcess.controller.manifestEditStderrText = text
                manifestEditProcess.controller.manifestEditStderrFinished = true
                manifestEditProcess.controller.maybeFinalizeManifestEdit()
            }
        }
        onStarted: {
            manifestEditProcess.write(JSON.stringify({"content": manifestEditProcess.controller.manifestContent}) + "\n")
        }
        onExited: function (exitCode) {
            manifestEditProcess.controller.manifestEditExitCode = exitCode
            manifestEditProcess.controller.manifestEditExited = true
            manifestEditProcess.controller.maybeFinalizeManifestEdit()
        }
    }

    Process {
        id: sourcePickerProcess

        property var controller: root

        command: [
            "sh",
            themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-files.sh",
            "--pick-directory",
            root.sourceFolderPath.indexOf("/") === 0 ? root.sourceFolderPath : themeLoader.homeDir
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                sourcePickerProcess.controller.sourcePickerStdoutText = this.text
                sourcePickerProcess.controller.sourcePickerStdoutFinished = true
                sourcePickerProcess.controller.maybeFinalizeSourcePicker()
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                sourcePickerProcess.controller.sourcePickerStderrText = this.text
                sourcePickerProcess.controller.sourcePickerStderrFinished = true
                sourcePickerProcess.controller.maybeFinalizeSourcePicker()
            }
        }

        onExited: function(exitCode, exitStatus) {
            sourcePickerProcess.controller.sourcePickerExitCode = exitCode
            sourcePickerProcess.controller.sourcePickerExited = true
            sourcePickerProcess.controller.maybeFinalizeSourcePicker()
        }
    }

    Process {
        id: storageSetupProcess
        property var controller: root

        command: root.blackshipInfo.compatible
            ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-project-setup", root.selectedStoragePool, root.previewAddress, root.storageConfirmation]
            : ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-install", root.storageConfirmation]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                storageSetupProcess.controller.storageStdoutText = text
                storageSetupProcess.controller.storageStdoutFinished = true
                storageSetupProcess.controller.maybeFinalizeStorageSetup()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                storageSetupProcess.controller.storageStderrText = text
                storageSetupProcess.controller.storageStderrFinished = true
                storageSetupProcess.controller.maybeFinalizeStorageSetup()
            }
        }
        onExited: function (exitCode) {
            storageSetupProcess.controller.storageExitCode = exitCode
            storageSetupProcess.controller.storageExited = true
            storageSetupProcess.controller.maybeFinalizeStorageSetup()
        }
    }

    Process {
        id: networkSetupProcess
        property var controller: root

        command: ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "network-setup", root.previewAddress, root.networkConfirmation]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                networkSetupProcess.controller.networkStdoutText = text
                networkSetupProcess.controller.networkStdoutFinished = true
                networkSetupProcess.controller.maybeFinalizeNetworkSetup()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                networkSetupProcess.controller.networkStderrText = text
                networkSetupProcess.controller.networkStderrFinished = true
                networkSetupProcess.controller.maybeFinalizeNetworkSetup()
            }
        }
        onExited: function (exitCode) {
            networkSetupProcess.controller.networkExitCode = exitCode
            networkSetupProcess.controller.networkExited = true
            networkSetupProcess.controller.maybeFinalizeNetworkSetup()
        }
    }

    Process {
        id: provisionProcess
        property var controller: root

        command: root.provisionAction === "bootstrap"
            ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "bootstrap", root.previewRelease, root.previewRelease]
            : root.provisionAction === "blackship-create"
                ? ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "blackship-preset-create", root.selectedPreset, root.previewName, root.previewRelease, root.previewAddress, root.previewAutostart ? "yes" : "no", root.creationConfirmation, root.previewOutboundPolicy]
                : ["sh", themeLoader.homeDir + "/.config/bsdrunner/scripts/bsdrunner-jails-backend.sh", "create", root.previewName, root.previewRelease, root.previewAddress, root.previewAutostart ? "yes" : "no", root.creationConfirmation, root.previewJailType, root.previewOutboundPolicy]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                provisionProcess.controller.provisionStdoutText = text
                provisionProcess.controller.provisionStdoutFinished = true
                provisionProcess.controller.maybeFinalizeProvision()
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                provisionProcess.controller.provisionStderrText = text
                provisionProcess.controller.provisionStderrFinished = true
                provisionProcess.controller.maybeFinalizeProvision()
            }
        }
        onExited: function (exitCode) {
            provisionProcess.controller.provisionExitCode = exitCode
            provisionProcess.controller.provisionExited = true
            provisionProcess.controller.maybeFinalizeProvision()
        }
    }

    Timer {
        id: provisionContinueTimer
        interval: 100
        onTriggered: {
            if (root.provisionNextAction.length === 0)
                return
            if (provisionProcess.running) {
                restart()
                return
            }
            var nextAction = root.provisionNextAction
            root.provisionNextAction = ""
            root.startProvisionAction(nextAction)
        }
    }

    Connections {
        target: Quickshell

        function onLastWindowClosed() {
            Qt.quit()
        }
    }

    FloatingWindow {
        visible: true
        title: "BSDRunner Jails"
        minimumSize: Qt.size(1080, 660)
        maximumSize: Qt.size(1080, 660)
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            color: root.palette.panelBackground

            Column {
                visible: root.activeTab === "jails"
                anchors.fill: parent
                anchors.margins: 18
                spacing: 14

                Row {
                    width: parent.width
                    height: 104
                    z: 10
                    spacing: 14

                    Rectangle {
                        width: 320
                        height: parent.height
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.toneColor(root.headlineTone())

                        Row {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 14

                            Rectangle {
                                width: 54
                                height: 54
                                radius: 27
                                y: 7
                                color: Qt.alpha(root.toneColor(root.headlineTone()), 0.18)
                                border.width: 2
                                border.color: root.toneColor(root.headlineTone())

                                Text {
                                    anchors.centerIn: parent
                                    text: "JLS"
                                    color: root.toneColor(root.headlineTone())
                                    font.pixelSize: 14
                                    font.bold: true
                                }
                            }

                            Column {
                                width: parent.width - 74
                                spacing: 4

                                Text {
                                    width: parent.width
                                    text: root.headline()
                                    color: root.palette.primaryText
                                    font.pixelSize: 27
                                    minimumPixelSize: 18
                                    fontSizeMode: Text.HorizontalFit
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: root.jails.length + " known, " + root.runningCount() + " running"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: root.blackshipInfo.compatible ? "Blackship " + (root.blackshipInfo.version || "ready") : root.tools.bastille ? "Legacy Bastille support" : "Blackship setup required"
                                    color: root.palette.mutedText
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 334
                        height: parent.height
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.toneColor(root.statusTone)

                        Row {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 12

                            Rectangle {
                                width: 8
                                height: parent.height
                                radius: 4
                                color: root.toneColor(root.statusTone)
                            }

                            Column {
                                width: parent.width - 352
                                spacing: 6

                                Text {
                                    width: parent.width
                                    text: root.statusMessage
                                    color: root.palette.primaryText
                                    font.pixelSize: 18
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: root.statusDetailText().length > 0 ? root.statusDetailText() : "Jails share the FreeBSD kernel. Each jail gets its own userland, network identity, and filesystem root."
                                    color: root.palette.secondaryText
                                    font.pixelSize: 13
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                id: activityToggle
                                width: 88
                                height: 38
                                radius: 7
                                color: activityToggleMouse.containsMouse || root.activityPaneVisible ? Qt.alpha(root.palette.accent, 0.24) : Qt.alpha(root.palette.accent, 0.12)
                                border.width: 1
                                border.color: root.activityPaneVisible ? root.toneColor(root.statusTone) : root.palette.accent
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: "Activity"
                                    color: root.activityPaneVisible ? root.toneColor(root.statusTone) : root.palette.accent
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: activityToggleMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.activityPaneVisible = !root.activityPaneVisible
                                }
                            }

                            Rectangle {
                                id: headerCreatePreviewButton
                                property bool tooltipVisible: false

                                width: 116
                                height: 38
                                z: tooltipVisible ? 30 : 0
                                radius: 7
                                color: headerCreatePreviewMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.accent, 0.18)
                                border.width: 1
                                border.color: root.palette.accent
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: "Create"
                                    color: root.palette.primaryText
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: headerCreatePreviewMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: previewTooltipTimer.restart()
                                    onExited: {
                                        previewTooltipTimer.stop()
                                        headerCreatePreviewButton.tooltipVisible = false
                                    }
                                    onClicked: root.openCreatePreview()
                                }

                                Timer {
                                    id: previewTooltipTimer
                                    interval: 350
                                    onTriggered: headerCreatePreviewButton.tooltipVisible = true
                                }

                                Rectangle {
                                    visible: headerCreatePreviewButton.tooltipVisible
                                    width: 276
                                    height: 48
                                    x: (parent.width - width) / 2
                                    y: parent.height + 7
                                    radius: 6
                                    color: root.palette.cardBackground
                                    border.width: 1
                                    border.color: root.palette.accent

                                    Text {
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        text: "Pick a starter and review storage, networking, packages, ports, resources, and exact Blackship operations."
                                        color: root.palette.primaryText
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }
                            }

                            Rectangle {
                                width: 92
                                height: 38
                                radius: 7
                                color: refreshMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.panelBorder
                                anchors.verticalCenter: parent.verticalCenter

                                Text {
                                    anchors.centerIn: parent
                                    text: root.loading ? "Loading" : "Refresh"
                                    color: root.palette.primaryText
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: refreshMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.loading && !root.runningAction
                                    onClicked: root.refreshSnapshot()
                                }
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    height: parent.height - 118
                    spacing: 14

                    Rectangle {
                        width: 316
                        height: parent.height
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.palette.frameBorder

                        Column {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Row {
                                width: parent.width
                                height: 26
                                spacing: 8

                                Text {
                                    width: parent.width - 120
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Jail Inventory"
                                    color: root.palette.accent
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Rectangle {
                                    width: 112
                                    height: 26
                                    radius: 6
                                    color: mapToggleMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.beginnerMapVisible ? root.palette.accent : root.palette.panelBorder

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.beginnerMapVisible ? "Hide Map" : "Show Map"
                                        color: root.beginnerMapVisible ? root.palette.accent : root.palette.primaryText
                                        font.pixelSize: 11
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: mapToggleMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.beginnerMapVisible = !root.beginnerMapVisible
                                            root.activityPaneVisible = false
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 38
                                radius: 7
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    text: root.jails.length === 0 ? "No configured jails found" : "Select a jail to inspect it • Drag to reorder"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                            }

                            Flickable {
                                id: jailListFlick
                                property var dragRow: null
                                property real dragPointerY: 0
                                readonly property int dropIndex: dragRow ? Math.max(0, Math.min(root.jails.length - 1, Math.floor((dragRow.y + dragRow.dragOffset + dragRow.height / 2) / (dragRow.height + jailListColumn.spacing)))) : -1
                                width: parent.width
                                height: parent.height - 90
                                contentHeight: jailListColumn.height
                                clip: true
                                interactive: false

                                function scrollWheel(event) {
                                    var delta = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y
                                    contentY = Math.max(0, Math.min(Math.max(0, contentHeight - height), contentY - delta))
                                    event.accepted = true
                                }

                                ScrollBar.vertical: ScrollBar {
                                    policy: ScrollBar.AsNeeded
                                }

                                WheelHandler {
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: function(event) { jailListFlick.scrollWheel(event) }
                                }

                                Timer {
                                    interval: 30
                                    repeat: true
                                    running: jailListFlick.dragRow !== null
                                    onTriggered: {
                                        var step = jailListFlick.dragPointerY < 30 ? -8 : jailListFlick.dragPointerY > jailListFlick.height - 30 ? 8 : 0
                                        var previous = jailListFlick.contentY
                                        jailListFlick.contentY = Math.max(0, Math.min(Math.max(0, jailListFlick.contentHeight - jailListFlick.height), previous + step))
                                        jailListFlick.dragRow.dragOffset += jailListFlick.contentY - previous
                                    }
                                }

                                Column {
                                    id: jailListColumn
                                    width: parent.width
                                    spacing: 8

                                    Repeater {
                                        model: root.jails

                                        Rectangle {
                                            id: jailRow
                                            required property var modelData
                                            required property int index
                                            property real dragOffset: 0
                                            property bool dragging: false

                                            width: jailListColumn.width
                                            height: 78
                                            radius: 8
                                            color: root.selectedJailName === jailRow.modelData.name && root.selectedJailBackend === jailRow.modelData.backend ? root.palette.cardHover : root.palette.panelBackground
                                            border.width: 1
                                            border.color: root.selectedJailName === jailRow.modelData.name && root.selectedJailBackend === jailRow.modelData.backend ? root.toneColor(root.stateTone(jailRow.modelData)) : root.palette.frameBorder
                                            z: dragging ? 1 : 0
                                            opacity: dragging ? 0.85 : 1
                                            transform: Translate { y: jailRow.dragOffset }

                                            Rectangle {
                                                visible: jailListFlick.dragRow !== null && jailListFlick.dropIndex === jailRow.index && jailListFlick.dragRow !== jailRow
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.top: jailListFlick.dragRow && jailListFlick.dragRow.index < jailRow.index ? undefined : parent.top
                                                anchors.bottom: jailListFlick.dragRow && jailListFlick.dragRow.index < jailRow.index ? parent.bottom : undefined
                                                height: 4
                                                radius: 2
                                                color: root.palette.accent
                                                z: 2
                                            }

                                            Row {
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                spacing: 10

                                                Rectangle {
                                                    width: 12
                                                    height: 12
                                                    radius: 6
                                                    color: root.toneColor(root.stateTone(jailRow.modelData))
                                                    anchors.verticalCenter: parent.verticalCenter
                                                }

                                                Column {
                                                    width: parent.width - 22
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 3

                                                    Text {
                                                        width: parent.width
                                                        text: jailRow.modelData.name || "Unnamed jail"
                                                        color: root.palette.primaryText
                                                        font.pixelSize: 15
                                                        font.bold: true
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        width: parent.width
                                                        text: root.backendLabel(jailRow.modelData) + " / " + root.valueOrUnknown(jailRow.modelData.state)
                                                        color: root.palette.secondaryText
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        width: parent.width
                                                        text: root.valueOrUnknown(jailRow.modelData.ipv4)
                                                        color: root.palette.mutedText
                                                        font.pixelSize: 11
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: jailRowMouse
                                                anchors.fill: parent
                                                preventStealing: true
                                                cursorShape: jailRow.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                property real pressY: 0
                                                onWheel: function(wheel) { jailListFlick.scrollWheel(wheel) }
                                                onPressed: function(mouse) {
                                                    pressY = mapToItem(jailListColumn, mouse.x, mouse.y).y
                                                }
                                                onPositionChanged: function(mouse) {
                                                    if (!pressed)
                                                        return
                                                    var delta = mapToItem(jailListColumn, mouse.x, mouse.y).y - pressY
                                                    if (Math.abs(delta) >= 6)
                                                        jailRow.dragging = true
                                                    if (jailRow.dragging) {
                                                        jailRow.dragOffset = delta
                                                        jailListFlick.dragRow = jailRow
                                                        jailListFlick.dragPointerY = mapToItem(jailListFlick, mouse.x, mouse.y).y
                                                    }
                                                }
                                                onReleased: function(mouse) {
                                                    if (jailRow.dragging) {
                                                        var target = jailListFlick.dropIndex
                                                        jailListFlick.dragRow = null
                                                        jailRow.dragOffset = 0
                                                        jailRow.dragging = false
                                                        root.moveJail(jailRow.index, target)
                                                    }
                                                }
                                                onCanceled: {
                                                    jailListFlick.dragRow = null
                                                    jailRow.dragOffset = 0
                                                    jailRow.dragging = false
                                                }
                                                onClicked: root.selectJail(jailRow.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 382
                        height: parent.height
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.palette.frameBorder

                        Flickable {
                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: centerContent.height
                            clip: true

                            Column {
                                id: centerContent

                                width: parent.width
                                spacing: 12

                            Text {
                                width: parent.width
                                text: root.selectedJail ? root.selectedJail.name : "Select a jail"
                                color: root.palette.primaryText
                                font.pixelSize: 24
                                minimumPixelSize: 16
                                fontSizeMode: Text.HorizontalFit
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                text: root.selectedJail ? root.backendLabel(root.selectedJail) + " / " + root.valueOrUnknown(root.selectedJail.state) : "A jail is a lightweight FreeBSD system boundary."
                                color: root.selectedJail ? root.toneColor(root.stateTone(root.selectedJail)) : root.palette.secondaryText
                                font.pixelSize: 13
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: root.selectedJail ? (root.selectedJail.purpose || "FreeBSD service") + "\nPrivate address: " + root.valueOrUnknown(root.selectedJail.ipv4) + "  •  Health: " + (root.selectedJail.health || ((root.selectedJail.state || "").toLowerCase() === "running" ? "Checking" : "Stopped")) + "\nResources: " + (root.selectedJail.resources || "Managed limits") + "  •  Starts at boot: " + root.valueOrUnknown(root.selectedJail.autostart) : "Select a jail to see its purpose and status."
                                color: root.palette.secondaryText
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }

                            Rectangle {
                                visible: root.beginnerMapVisible
                                width: parent.width
                                height: 34
                                radius: 6
                                color: technicalMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: (root.technicalDetailsVisible ? "Hide" : "Show") + " technical details"
                                    color: root.palette.accent
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: technicalMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.technicalDetailsVisible = !root.technicalDetailsVisible
                                }
                            }

                            Grid {
                                visible: root.beginnerMapVisible && root.technicalDetailsVisible
                                width: parent.width
                                columns: 2
                                rowSpacing: 8
                                columnSpacing: 8

                                Repeater {
                                    model: [
                                        {"label": "Manager", "value": root.managerLabel(root.selectedJail)},
                                        {"label": "JID", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.jid) : "None"},
                                        {"label": "Runtime name", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.full_name || root.selectedJail.name) : "None"},
                                        {"label": "Hostname", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.hostname) : "None"},
                                        {"label": "Release", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.release) : "None"},
                                        {"label": "Dataset / root", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.path) : "None"},
                                        {"label": "Manifest", "value": root.selectedJail && root.selectedJail.backend === "blackship" ? "/usr/local/etc/bsdrunner/blackship.toml" : "External"},
                                        {"label": "Dependencies", "value": root.selectedJail && root.selectedJail.dependencies && root.selectedJail.dependencies.length > 0 ? root.selectedJail.dependencies.join(", ") : "None"},
                                        {"label": "Resource ceilings", "value": root.selectedJail && root.selectedJail.backend === "blackship" ? root.resourceLimitsSummary(root.selectedJail) : "External"}
                                    ]

                                    Rectangle {
                                        id: detailCell
                                        required property var modelData

                                        width: (parent.width - 8) / 2
                                        height: 58
                                        radius: 7
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.frameBorder
                                        ToolTip.visible: detailValueMouse.containsMouse
                                        ToolTip.text: String(detailCell.modelData.value)
                                        ToolTip.delay: 350
                                        ToolTip.timeout: 10000

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 3

                                            Text {
                                                width: parent.width
                                                text: detailCell.modelData.label
                                                color: root.palette.mutedText
                                                font.pixelSize: 10
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: detailCell.modelData.value
                                                color: detailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship" ? root.palette.accent : root.palette.primaryText
                                                font.pixelSize: 13
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: detailValueMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton
                                            cursorShape: detailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship" ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: {
                                                if (detailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship")
                                                    root.openManifestViewer()
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: root.beginnerMapVisible && root.technicalDetailsVisible && root.selectedJail && root.selectedJail.backend === "blackship"
                                width: parent.width
                                height: visible ? 78 : 0
                                radius: 7
                                color: Qt.alpha(root.palette.danger, 0.08)
                                border.width: 1
                                border.color: root.palette.danger

                                Row {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 10

                                    Column {
                                        width: parent.width - 132
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4

                                        Text {
                                            width: parent.width
                                            text: "Danger zone"
                                            color: root.palette.danger
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        Text {
                                            width: parent.width
                                            text: "Permanently remove this jail and its internal data."
                                            color: root.palette.secondaryText
                                            font.pixelSize: 11
                                            wrapMode: Text.WordWrap
                                        }
                                    }

                                    Rectangle {
                                        width: 122
                                        height: 34
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 6
                                        color: dangerDeleteMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.danger, 0.16)
                                        border.width: 1
                                        border.color: root.palette.danger

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Delete jail…"
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: dangerDeleteMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !root.demoMode && !root.runningAction
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.openDeleteJail()
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                text: "Outbound policy"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                text: root.selectedJail ? "Current: " + root.outboundPolicyLabel(root.outboundPolicyFor(root.selectedJail)) : "Select a managed jail to control outbound access."
                                color: root.palette.secondaryText
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }

                            Row {
                                width: parent.width
                                height: 92
                                spacing: 6

                                Repeater {
                                    model: root.outboundPolicyChoices

                                    Rectangle {
                                        id: outboundPolicyCard
                                        required property var modelData
                                        readonly property bool selected: root.selectedJail && root.outboundPolicyFor(root.selectedJail) === modelData.id
                                        readonly property string actionId: "policy-set|" + modelData.id

                                        width: (parent.width - 12) / 3
                                        height: parent.height
                                        radius: 7
                                        clip: true
                                        color: outboundPolicyMouse.containsMouse && root.actionAvailable(actionId) ? root.palette.cardHover : selected ? Qt.alpha(root.palette.accent, 0.16) : root.palette.panelBackground
                                        opacity: root.actionAvailable(actionId) ? 1.0 : 0.45
                                        border.width: 1
                                        border.color: selected ? root.palette.accent : root.palette.panelBorder

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 7
                                            spacing: 4

                                            Text {
                                                width: parent.width
                                                text: (outboundPolicyCard.selected ? "✓ " : "") + outboundPolicyCard.modelData.label
                                                color: outboundPolicyCard.selected ? root.palette.accent : root.palette.primaryText
                                                font.pixelSize: 13
                                                font.bold: true
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: outboundPolicyCard.modelData.detail
                                                color: root.palette.mutedText
                                                font.pixelSize: 12
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: outboundPolicyMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.actionAvailable(outboundPolicyCard.actionId) && !outboundPolicyCard.selected
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.requestAction(outboundPolicyCard.actionId, "Change outbound policy", "Apply " + outboundPolicyCard.modelData.label + " to " + root.selectedJail.name + " and reload PF?")
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                visible: root.pendingActionId.indexOf("policy-set|") === 0
                                width: parent.width
                                height: visible ? 108 : 0
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.warning

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    Text {
                                        width: parent.width
                                        text: root.pendingActionLabel
                                        color: root.palette.primaryText
                                        font.pixelSize: 14
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.pendingActionDescription
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }

                                    Row {
                                        width: parent.width
                                        height: 28
                                        spacing: 8

                                        Rectangle {
                                            width: 92
                                            height: parent.height
                                            radius: 6
                                            color: policyConfirmMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.18)
                                            border.width: 1
                                            border.color: root.palette.warning

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Confirm"
                                                color: root.palette.primaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: policyConfirmMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: root.confirmPendingAction()
                                            }
                                        }

                                        Rectangle {
                                            width: 80
                                            height: parent.height
                                            radius: 6
                                            color: policyCancelMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                            border.width: 1
                                            border.color: root.palette.panelBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Cancel"
                                                color: root.palette.secondaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: policyCancelMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: root.clearPendingAction()
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: root.selectedSourceAttachments.length > 0
                                width: parent.width
                                height: visible ? implicitHeight : 0
                                text: "Attached source folders"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Column {
                                visible: root.selectedSourceAttachments.length > 0
                                width: parent.width
                                height: visible ? implicitHeight : 0
                                spacing: 6

                                Repeater {
                                    model: root.selectedSourceAttachments

                                    Rectangle {
                                        id: attachedSourceCard

                                        required property var modelData

                                        width: parent.width
                                        height: 66
                                        radius: 7
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.frameBorder
                                        ToolTip.visible: attachedSourceMouse.containsMouse
                                        ToolTip.text: String(attachedSourceCard.modelData.source) + " → " + String(attachedSourceCard.modelData.target)
                                        ToolTip.delay: 350
                                        ToolTip.timeout: 10000

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 3

                                            Text {
                                                width: parent.width
                                                text: attachedSourceCard.modelData.source + "  →  " + attachedSourceCard.modelData.target
                                                color: root.palette.primaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                                elide: Text.ElideMiddle
                                            }

                                            Text {
                                                width: parent.width
                                                text: "Read-only • noexec • nosuid • detached when the jail stops"
                                                color: root.palette.mutedText
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: attachedSourceMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.NoButton
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                text: "Port forwarding"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                text: root.selectedJail && root.selectedJail.backend === "bastille"
                                    ? "Expose a port on " + (root.networkInfo.external_interface || "the host uplink") + " to this jail. Only add services you intend other machines to reach."
                                    : "Select a managed jail to manage inbound ports."
                                color: root.palette.secondaryText
                                font.pixelSize: 12
                                wrapMode: Text.WordWrap
                            }

                            Row {
                                width: parent.width
                                height: 58
                                spacing: 6
                                opacity: root.actionAvailable("forward-add|draft") ? 1.0 : 0.45

                                Column {
                                    width: 72
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                        text: "Protocol"
                                        color: root.palette.mutedText
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: 38
                                        radius: 6
                                        color: forwardProtocolMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.forwardProtocol.toUpperCase()
                                            color: root.palette.primaryText
                                            font.pixelSize: 13
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: forwardProtocolMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.actionAvailable("forward-add|draft")
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.forwardProtocol = root.forwardProtocol === "tcp" ? "udp" : "tcp"
                                        }
                                    }
                                }

                                Column {
                                    width: (parent.width - 96) / 2
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                        text: "Host port"
                                        color: root.palette.mutedText
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: 38
                                        radius: 6
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: forwardHostPortInput.activeFocus ? root.palette.accent : root.validForwardPort(root.forwardHostPort) ? root.palette.panelBorder : root.palette.danger

                                        TextInput {
                                            id: forwardHostPortInput

                                            anchors.fill: parent
                                            anchors.margins: 9
                                            text: root.forwardHostPort
                                            enabled: root.actionAvailable("forward-add|draft")
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: 13
                                            maximumLength: 5
                                            inputMethodHints: Qt.ImhDigitsOnly
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: root.forwardHostPort = text
                                        }
                                    }
                                }

                                Text {
                                    width: 6
                                    height: parent.height
                                    text: "→"
                                    color: root.palette.mutedText
                                    font.pixelSize: 13
                                    verticalAlignment: Text.AlignBottom
                                    bottomPadding: 10
                                }

                                Column {
                                    width: (parent.width - 96) / 2
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                        text: "Jail port"
                                        color: root.palette.mutedText
                                        font.pixelSize: 10
                                        font.bold: true
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: 38
                                        radius: 6
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: forwardJailPortInput.activeFocus ? root.palette.accent : root.validForwardPort(root.forwardJailPort) ? root.palette.panelBorder : root.palette.danger

                                        TextInput {
                                            id: forwardJailPortInput

                                            anchors.fill: parent
                                            anchors.margins: 9
                                            text: root.forwardJailPort
                                            enabled: root.actionAvailable("forward-add|draft")
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: 13
                                            maximumLength: 5
                                            inputMethodHints: Qt.ImhDigitsOnly
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: root.forwardJailPort = text
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 36
                                radius: 6
                                color: forwardAddMouse.enabled ? (forwardAddMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.success, 0.18)) : root.palette.panelBackground
                                border.width: 1
                                border.color: forwardAddMouse.enabled ? root.palette.success : root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Add port forward"
                                    color: forwardAddMouse.enabled ? root.palette.primaryText : root.palette.mutedText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: forwardAddMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.actionAvailable("forward-add|draft") && root.forwardInputValid()
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.requestForwardAdd()
                                }
                            }

                            Text {
                                visible: root.portForwardsFor(root.selectedJail).length === 0
                                width: parent.width
                                text: "No port forwards for this jail."
                                color: root.palette.mutedText
                                font.pixelSize: 12
                            }

                            Repeater {
                                model: root.portForwardsFor(root.selectedJail)

                                Rectangle {
                                    id: forwardRow
                                    required property var modelData
                                    readonly property string removeActionId: "forward-remove|" + modelData.protocol + "|" + modelData.host_port + "|" + modelData.jail_port

                                    width: parent.width
                                    height: 46
                                    radius: 7
                                    color: root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.palette.frameBorder

                                    Row {
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        spacing: 8

                                        Text {
                                            width: parent.width - 74
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: forwardRow.modelData.host_port + "/" + forwardRow.modelData.protocol.toUpperCase() + "  →  " + forwardRow.modelData.ipv4 + ":" + forwardRow.modelData.jail_port
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Rectangle {
                                            width: 66
                                            height: 28
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 6
                                            color: forwardRemoveMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.danger, 0.12)
                                            border.width: 1
                                            border.color: root.palette.danger

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Remove"
                                                color: root.palette.primaryText
                                                font.pixelSize: 11
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: forwardRemoveMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: root.actionAvailable(forwardRow.removeActionId)
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.requestAction(forwardRow.removeActionId,
                                                                              "Remove port forward",
                                                                              "Stop forwarding host " + forwardRow.modelData.host_port + "/" + forwardRow.modelData.protocol.toUpperCase() + " to " + root.selectedJail.name + ":" + forwardRow.modelData.jail_port + " and reload PF?")
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                visible: root.selectedJail && root.selectedJail.backend === "bastille"
                                text: "Simple services"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Rectangle {
                                id: simpleServiceCard

                                width: parent.width
                                visible: root.selectedJail && root.selectedJail.backend === "bastille"
                                height: !root.selectedSimpleService ? 92 : !root.selectedSimpleService.status_known ? 122 : root.selectedSimpleService.installed ? 202 : 154
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.selectedSimpleService && root.selectedSimpleService.running ? root.palette.success : root.palette.frameBorder

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 7

                                    Row {
                                        width: parent.width
                                        height: 22
                                        spacing: 8

                                        Text {
                                            width: parent.width - 90
                                            text: root.selectedSimpleService ? "nginx" : "nginx web server"
                                            color: root.palette.primaryText
                                            font.pixelSize: 14
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: 82
                                            horizontalAlignment: Text.AlignRight
                                            text: root.selectedSimpleService && root.selectedSimpleService.status_known
                                                ? (root.selectedJail.state || "").toLowerCase() !== "running" ? "Jail stopped" : root.selectedSimpleService.running ? "Running" : root.selectedSimpleService.installed ? "Stopped" : "Available"
                                                : ""
                                            color: root.selectedSimpleService && root.selectedSimpleService.running ? root.palette.success : root.palette.mutedText
                                            font.pixelSize: 11
                                            font.bold: true
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        text: !root.selectedJail || root.selectedJail.backend !== "bastille"
                                            ? "Guided service controls are available for supported legacy jails."
                                            : (root.selectedJail.state || "").toLowerCase() !== "running"
                                                ? "Start this jail to inspect and manage nginx."
                                                : !root.selectedSimpleService || !root.selectedSimpleService.status_known
                                                    ? "Service status is temporarily unavailable. Refresh to try again."
                                                : root.selectedSimpleService.installed
                                                    ? "Static web server and reverse proxy • TCP 80"
                                                    : "Install nginx, enable it at boot, and start it with one confirmed action."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }

                                    Text {
                                        visible: root.selectedSimpleService && root.selectedSimpleService.status_known
                                        width: parent.width
                                        text: root.selectedSimpleService
                                            ? (root.selectedSimpleService.installed ? "Installed" : "Not installed") + "  •  " + (root.selectedSimpleService.enabled ? "Boot enabled" : "Boot disabled")
                                            : ""
                                        color: root.selectedSimpleService && root.selectedSimpleService.installed ? root.palette.primaryText : root.palette.mutedText
                                        font.pixelSize: 11
                                        font.bold: true
                                    }

                                    Row {
                                        visible: root.selectedSimpleService && root.selectedSimpleService.status_known
                                        width: parent.width
                                        height: visible ? 34 : 0
                                        spacing: 6

                                        Rectangle {
                                            readonly property string verb: root.selectedSimpleService && !root.selectedSimpleService.installed ? "install" : root.selectedSimpleService && root.selectedSimpleService.running ? "restart" : "start"
                                            readonly property bool available: root.actionAvailable("service-action|nginx|" + verb)

                                            width: root.selectedSimpleService && root.selectedSimpleService.running ? (parent.width - 6) / 2 : parent.width
                                            height: parent.height
                                            opacity: available ? 1.0 : 0.45
                                            radius: 6
                                            color: available ? (servicePrimaryMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.accent, 0.14)) : root.palette.panelBackground
                                            border.width: 1
                                            border.color: available ? root.palette.accent : root.palette.panelBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: root.selectedJail && (root.selectedJail.state || "").toLowerCase() !== "running"
                                                    ? "Start jail first"
                                                    : root.selectedSimpleService && !root.selectedSimpleService.installed ? "Install + start"
                                                    : root.selectedSimpleService && root.selectedSimpleService.running ? "Restart" : "Start"
                                                color: parent.available ? root.palette.primaryText : root.palette.mutedText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: servicePrimaryMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: parent.available
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.requestServiceAction(parent.verb)
                                            }
                                        }

                                        Rectangle {
                                            visible: root.selectedSimpleService && root.selectedSimpleService.running
                                            width: visible ? (parent.width - 6) / 2 : 0
                                            height: parent.height
                                            radius: 6
                                            color: serviceStopMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.14)
                                            border.width: 1
                                            border.color: root.palette.warning

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Stop " + (root.selectedSimpleService ? (root.selectedSimpleService.label || root.selectedSimpleService.service || "service") : "service")
                                                color: root.palette.primaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: serviceStopMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: root.actionAvailable("service-action|nginx|stop")
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.requestServiceAction("stop")
                                            }
                                        }
                                    }

                                    Row {
                                        visible: root.selectedSimpleService && root.selectedSimpleService.status_known && root.selectedSimpleService.installed
                                        width: parent.width
                                        height: visible ? 32 : 0
                                        spacing: 6

                                        Rectangle {
                                            readonly property bool available: root.actionAvailable("service-action|nginx|boot")

                                            width: (parent.width - 6) / 2
                                            height: parent.height
                                            opacity: available ? 1.0 : 0.45
                                            radius: 6
                                            color: available && serviceBootMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                            border.width: 1
                                            border.color: root.palette.panelBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: root.selectedSimpleService && root.selectedSimpleService.enabled ? "Disable at boot" : "Enable at boot"
                                                color: parent.available ? root.palette.secondaryText : root.palette.mutedText
                                                font.pixelSize: 11
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: serviceBootMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: parent.available
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.requestServiceAction(root.selectedSimpleService.enabled ? "disable" : "enable")
                                            }
                                        }

                                        Rectangle {
                                            readonly property bool published: root.selectedServiceForwards.length > 0

                                            width: (parent.width - 6) / 2
                                            height: parent.height
                                            radius: 6
                                            color: published ? Qt.alpha(root.palette.success, 0.14) : serviceForwardMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                            border.width: 1
                                            border.color: published ? root.palette.success : root.palette.panelBorder

                                            Text {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.leftMargin: 6
                                                anchors.rightMargin: 6
                                                text: root.serviceForwardLabel(root.selectedServiceForwards, root.selectedSimpleService)
                                                color: parent.published ? root.palette.success : root.palette.secondaryText
                                                font.pixelSize: parent.published ? 10 : 11
                                                font.bold: true
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: serviceForwardMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: !parent.published && root.actionAvailable("forward-add|draft")
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.prepareServiceForward()
                                            }
                                        }
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: root.beginnerMapVisible && root.pendingActionId.length > 0 && root.pendingActionId.indexOf("policy-set|") !== 0 ? 108 : 0
                                visible: root.beginnerMapVisible && root.pendingActionId.length > 0 && root.pendingActionId.indexOf("policy-set|") !== 0
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.toneColor("warning")

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 8

                                    Text {
                                        width: parent.width
                                        text: root.pendingActionLabel
                                        color: root.palette.primaryText
                                        font.pixelSize: 14
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.pendingActionDescription
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }

                                    Row {
                                        width: parent.width
                                        height: 28
                                        spacing: 8

                                        Rectangle {
                                            width: 92
                                            height: parent.height
                                            radius: 6
                                            color: confirmMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.18)
                                            border.width: 1
                                            border.color: root.palette.warning

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Confirm"
                                                color: root.palette.primaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: confirmMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: root.confirmPendingAction()
                                            }
                                        }

                                        Rectangle {
                                            width: 80
                                            height: parent.height
                                            radius: 6
                                            color: cancelMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                            border.width: 1
                                            border.color: root.palette.panelBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Cancel"
                                                color: root.palette.secondaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: cancelMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                onClicked: root.clearPendingAction()
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: root.beginnerMapVisible
                                width: parent.width
                                text: "Actions"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Grid {
                                visible: root.beginnerMapVisible
                                width: parent.width
                                columns: 2
                                rowSpacing: 8
                                columnSpacing: 8

                                Repeater {
                                    model: [
                                        {"id": "start", "label": "Start", "detail": "Boot this jail userland"},
                                        {"id": "stop", "label": "Stop", "detail": "Shut the jail down"},
                                        {"id": "restart", "label": "Restart", "detail": "Stop, then start again"},
                                        {"id": "console", "label": "Console", "detail": "Open a root shell"},
                                        {"id": "open-source-folders", "label": "Attach source folder", "detail": "Read-only workspace access"},
                                        {"id": "open-resource-limits", "label": "Resource limits", "detail": "Cap memory, CPU, and processes"},
                                        {"id": root.selectedJail && root.selectedJail.autostart === "On" ? "blackship-autostart|no" : "blackship-autostart|yes", "label": root.selectedJail && root.selectedJail.autostart === "On" ? "Stop starting at boot" : "Start at boot", "detail": "Reconcile tagged jails at boot"},
                                        {"id": "blackship-postgres-reset", "label": "Reset DB password", "detail": "Show a new app password once"}
                                    ]

                                    Rectangle {
                                        id: actionCell
                                        required property var modelData

                                        width: (parent.width - 8) / 2
                                        height: 58
                                        radius: 7
                                        color: actionMouse.containsMouse && root.actionAvailable(actionCell.modelData.id) ? root.palette.cardHover : root.palette.panelBackground
                                        opacity: root.actionAvailable(actionCell.modelData.id) ? 1.0 : 0.45
                                        border.width: 1
                                        border.color: root.palette.panelBorder

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 8
                                            spacing: 3

                                            Text {
                                                width: parent.width
                                                text: actionCell.modelData.label
                                                color: root.palette.primaryText
                                                font.pixelSize: 13
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: actionCell.modelData.detail
                                                color: root.palette.secondaryText
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }

                                        MouseArea {
                                            id: actionMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.actionAvailable(actionCell.modelData.id)
                                            onClicked: {
                                                if (actionCell.modelData.id === "open-resource-limits")
                                                    root.openResourceLimits()
                                                else if (actionCell.modelData.id === "open-source-folders")
                                                    root.openSourceFolders()
                                                else
                                                    root.requestAction(actionCell.modelData.id, actionCell.modelData.label, actionCell.modelData.label + " " + root.selectedJail.name + "?")
                                            }
                                        }
                                    }
                                }
                            }

                            }
                        }
                    }

                    Rectangle {
                        width: parent.width - 726
                        height: parent.height
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.palette.frameBorder

                        Item {
                            visible: root.activityPaneVisible
                            anchors.fill: parent
                            anchors.margins: 14

                            Column {
                                anchors.fill: parent
                                spacing: 10

                                Row {
                                    width: parent.width
                                    height: 30
                                    spacing: 8

                                    Text {
                                        width: parent.width - 72
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Activity Log"
                                        color: root.palette.accent
                                        font.pixelSize: 15
                                        font.bold: true
                                    }

                                    Rectangle {
                                        width: 64
                                        height: 30
                                        radius: 6
                                        color: activityCloseMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.panelBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Close"
                                            color: root.palette.secondaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: activityCloseMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.activityPaneVisible = false
                                        }
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 76
                                    radius: 8
                                    color: Qt.alpha(root.toneColor(root.statusTone), 0.10)
                                    border.width: 1
                                    border.color: root.toneColor(root.statusTone)

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 5

                                        Text {
                                            width: parent.width
                                            text: root.runningAction ? "Working" : root.statusTone === "error" ? "Needs attention" : "Last action"
                                            color: root.toneColor(root.statusTone)
                                            font.pixelSize: 11
                                            font.bold: true
                                        }

                                        Text {
                                            width: parent.width
                                            text: root.statusMessage
                                            color: root.palette.primaryText
                                            font.pixelSize: 14
                                            font.bold: true
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: "Technical output"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Rectangle {
                                    width: parent.width
                                    height: Math.max(120, parent.height - 156)
                                    radius: 8
                                    color: root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.palette.frameBorder

                                    Flickable {
                                        id: activityLogFlickable
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        contentWidth: width
                                        contentHeight: activityLogText.implicitHeight
                                        clip: true

                                        TextEdit {
                                            id: activityLogText
                                            width: activityLogFlickable.width
                                            text: root.runningAction ? "Waiting for backend output…" : root.actionDetails.length > 0 ? root.actionDetails : "No technical output is available for the last action."
                                            readOnly: true
                                            selectByMouse: true
                                            wrapMode: TextEdit.Wrap
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.family: "monospace"
                                            font.pixelSize: 13
                                        }
                                    }
                                }
                            }
                        }

                        Flickable {
                            visible: root.beginnerMapVisible && !root.activityPaneVisible
                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: beginnerContent.height
                            clip: true

                            Column {
                                id: beginnerContent

                                width: parent.width
                                spacing: 12

                            Text {
                                width: parent.width
                                text: "Beginner Map"
                                color: root.palette.accent
                                font.pixelSize: 14
                                font.bold: true
                            }

                            Rectangle {
                                width: parent.width
                                height: Math.max(76, beginnerTipText.implicitHeight + 20)
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Text {
                                    id: beginnerTipText

                                    anchors.fill: parent
                                    anchors.margins: 10
                                    text: root.selectedJail ? "Tip: start with a service jail for things like Postgres, Redis, nginx, or a development daemon. Desktop app jails need extra display, audio, and file permissions." : "Pick a jail from the inventory to see safe lifecycle actions."
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                }
                            }

                            Repeater {
                                model: root.beginnerTopics

                                Rectangle {
                                    id: mapCard
                                    required property var modelData
                                    readonly property bool selected: root.selectedBeginnerTopic === modelData.id

                                    width: parent.width
                                    height: 78
                                    radius: 8
                                    color: mapMouse.containsMouse ? root.palette.cardHover : (selected ? Qt.alpha(root.palette.accent, 0.14) : root.palette.panelBackground)
                                    border.width: 1
                                    border.color: selected ? root.palette.accent : root.palette.frameBorder

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 4

                                        Text {
                                            width: parent.width
                                            text: mapCard.modelData.title
                                            color: root.palette.primaryText
                                            font.pixelSize: 13
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: mapCard.modelData.body
                                            color: root.palette.secondaryText
                                            font.pixelSize: 11
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 3
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: mapMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.selectedBeginnerTopic = mapCard.modelData.id
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 124
                                radius: 8
                                color: Qt.alpha(root.palette.accent, 0.10)
                                border.width: 1
                                border.color: root.palette.accent

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6

                                    Text {
                                        width: parent.width
                                        text: "Selected step details"
                                        color: root.palette.primaryText
                                        font.pixelSize: 13
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.selectedBeginner ? root.selectedBeginner.detail : ""
                                        color: root.palette.secondaryText
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 5
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            Rectangle {
                                id: blackshipSetupCard

                                width: parent.width
                                height: 112
                                radius: 8
                                color: blackshipSetupMouse.containsMouse ? root.palette.cardHover : root.blackshipInfo.compatible ? Qt.alpha(root.palette.success, 0.12) : root.palette.panelBackground
                                border.width: 1
                                border.color: root.blackshipInfo.compatible ? root.palette.success : root.palette.warning

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                        text: root.blackshipInfo.compatible ? "Blackship " + (root.blackshipInfo.version || "ready") : "Set up Blackship"
                                        color: root.blackshipInfo.compatible ? root.palette.success : root.palette.warning
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.blackshipInfo.compatible ? (root.blackshipInfo.configured ? "Installed and configured for new BSDRunner service jails." : "Installed. Click to choose storage and create the private network.") : "Click to install the pinned, verified " + (root.blackshipInfo.minimum_version || "0.6.2") + " FreeBSD amd64 binary. Existing Bastille/native jails remain operable."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                MouseArea {
                                    id: blackshipSetupMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.storageReady()
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.openCreatePreview()
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 86
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 4

                                    Text {
                                        width: parent.width
                                    text: "Create a Service Jail"
                                        color: root.palette.primaryText
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                    text: "Pick Blank FreeBSD, nginx, PostgreSQL, or experimental Ollama. New jails are private and Blackship-managed."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.openCreatePreview()
                                }
                            }
                            }
                        }

                        Flickable {
                            visible: !root.beginnerMapVisible && !root.activityPaneVisible
                            anchors.fill: parent
                            anchors.margins: 14
                            contentWidth: width
                            contentHeight: compactActionsContent.height
                            clip: true

                            Column {
                                id: compactActionsContent

                                width: parent.width
                                spacing: 12

                                Text {
                                    width: parent.width
                                    text: "Actions"
                                    color: root.palette.accent
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Grid {
                                    width: parent.width
                                    columns: 2
                                    rowSpacing: 8
                                    columnSpacing: 8

                                    Repeater {
                                        model: [
                                            {"id": "start", "label": "Start", "detail": "Boot this jail userland"},
                                            {"id": "stop", "label": "Stop", "detail": "Shut the jail down"},
                                            {"id": "restart", "label": "Restart", "detail": "Stop, then start again"},
                                            {"id": "console", "label": "Console", "detail": "Open a root shell"},
                                            {"id": "open-source-folders", "label": "Attach source folder", "detail": "Read-only workspace access"},
                                            {"id": "open-resource-limits", "label": "Resource limits", "detail": "Cap memory, CPU, and processes"},
                                            {"id": root.selectedJail && root.selectedJail.autostart === "On" ? "blackship-autostart|no" : "blackship-autostart|yes", "label": root.selectedJail && root.selectedJail.autostart === "On" ? "Stop starting at boot" : "Start at boot", "detail": "Reconcile tagged jails at boot"},
                                            {"id": "blackship-postgres-reset", "label": "Reset DB password", "detail": "Show a new app password once"}
                                        ]

                                        Rectangle {
                                            id: compactActionCell
                                            required property var modelData

                                            width: (parent.width - 8) / 2
                                            height: 58
                                            radius: 7
                                            color: compactActionMouse.containsMouse && root.actionAvailable(compactActionCell.modelData.id) ? root.palette.cardHover : root.palette.panelBackground
                                            opacity: root.actionAvailable(compactActionCell.modelData.id) ? 1.0 : 0.45
                                            border.width: 1
                                            border.color: root.palette.panelBorder

                                            Column {
                                                anchors.fill: parent
                                                anchors.margins: 8
                                                spacing: 3

                                                Text {
                                                    width: parent.width
                                                    text: compactActionCell.modelData.label
                                                    color: root.palette.primaryText
                                                    font.pixelSize: 13
                                                    font.bold: true
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: compactActionCell.modelData.detail
                                                    color: root.palette.secondaryText
                                                    font.pixelSize: 11
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: compactActionMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: root.actionAvailable(compactActionCell.modelData.id)
                                                onClicked: {
                                                    if (compactActionCell.modelData.id === "open-resource-limits")
                                                        root.openResourceLimits()
                                                    else if (compactActionCell.modelData.id === "open-source-folders")
                                                        root.openSourceFolders()
                                                    else
                                                        root.requestAction(compactActionCell.modelData.id, compactActionCell.modelData.label, compactActionCell.modelData.label + " " + root.selectedJail.name + "?")
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: root.pendingActionId.length > 0 && root.pendingActionId.indexOf("policy-set|") !== 0 ? 108 : 0
                                    visible: root.pendingActionId.length > 0 && root.pendingActionId.indexOf("policy-set|") !== 0
                                    radius: 8
                                    color: root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.toneColor("warning")

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8

                                        Text {
                                            width: parent.width
                                            text: root.pendingActionLabel
                                            color: root.palette.primaryText
                                            font.pixelSize: 14
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: root.pendingActionDescription
                                            color: root.palette.secondaryText
                                            font.pixelSize: 12
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                        }

                                        Row {
                                            width: parent.width
                                            height: 28
                                            spacing: 8

                                            Rectangle {
                                                width: 92
                                                height: parent.height
                                                radius: 6
                                                color: compactConfirmMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.18)
                                                border.width: 1
                                                border.color: root.palette.warning

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Confirm"
                                                    color: root.palette.primaryText
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: compactConfirmMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: root.confirmPendingAction()
                                                }
                                            }

                                            Rectangle {
                                                width: 80
                                                height: parent.height
                                                radius: 6
                                                color: compactCancelMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                                border.width: 1
                                                border.color: root.palette.panelBorder

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Cancel"
                                                    color: root.palette.secondaryText
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: compactCancelMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: root.clearPendingAction()
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 34
                                    radius: 6
                                    color: compactTechnicalMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.palette.panelBorder

                                    Text {
                                        anchors.centerIn: parent
                                        text: (root.technicalDetailsVisible ? "Hide" : "Show") + " technical details"
                                        color: root.palette.accent
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: compactTechnicalMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.technicalDetailsVisible = !root.technicalDetailsVisible
                                    }
                                }

                                Grid {
                                    id: compactTechnicalDetails

                                    visible: root.technicalDetailsVisible
                                    width: parent.width
                                    columns: 2
                                    rowSpacing: 8
                                    columnSpacing: 8

                                    Repeater {
                                        model: [
                                            {"label": "Manager", "value": root.managerLabel(root.selectedJail)},
                                            {"label": "JID", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.jid) : "None"},
                                            {"label": "Runtime name", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.full_name || root.selectedJail.name) : "None"},
                                            {"label": "Hostname", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.hostname) : "None"},
                                            {"label": "Release", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.release) : "None"},
                                            {"label": "Dataset / root", "value": root.selectedJail ? root.valueOrUnknown(root.selectedJail.path) : "None"},
                                            {"label": "Manifest", "value": root.selectedJail && root.selectedJail.backend === "blackship" ? "/usr/local/etc/bsdrunner/blackship.toml" : "External"},
                                            {"label": "Dependencies", "value": root.selectedJail && root.selectedJail.dependencies && root.selectedJail.dependencies.length > 0 ? root.selectedJail.dependencies.join(", ") : "None"},
                                            {"label": "Resource ceilings", "value": root.selectedJail && root.selectedJail.backend === "blackship" ? root.resourceLimitsSummary(root.selectedJail) : "External"}
                                        ]

                                        Rectangle {
                                            id: compactDetailCell
                                            required property var modelData

                                            width: (parent.width - 8) / 2
                                            height: 58
                                            radius: 7
                                            color: root.palette.panelBackground
                                            border.width: 1
                                            border.color: root.palette.frameBorder
                                            ToolTip.visible: compactDetailValueMouse.containsMouse
                                            ToolTip.text: String(compactDetailCell.modelData.value)
                                            ToolTip.delay: 350
                                            ToolTip.timeout: 10000

                                            Column {
                                                anchors.fill: parent
                                                anchors.margins: 8
                                                spacing: 3

                                                Text {
                                                    width: parent.width
                                                    text: compactDetailCell.modelData.label
                                                    color: root.palette.mutedText
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: compactDetailCell.modelData.value
                                                    color: compactDetailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship" ? root.palette.accent : root.palette.primaryText
                                                    font.pixelSize: 13
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            MouseArea {
                                                id: compactDetailValueMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                acceptedButtons: Qt.LeftButton
                                                cursorShape: compactDetailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship" ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    if (compactDetailCell.modelData.label === "Manifest" && root.selectedJail && root.selectedJail.backend === "blackship")
                                                        root.openManifestViewer()
                                                }
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: root.technicalDetailsVisible && root.selectedJail && root.selectedJail.backend === "blackship"
                                    width: parent.width
                                    height: visible ? 78 : 0
                                    radius: 7
                                    color: Qt.alpha(root.palette.danger, 0.08)
                                    border.width: 1
                                    border.color: root.palette.danger

                                    Row {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 10

                                        Column {
                                            width: parent.width - 132
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 4

                                            Text {
                                                width: parent.width
                                                text: "Danger zone"
                                                color: root.palette.danger
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                text: "Permanently remove this jail and its internal data."
                                                color: root.palette.secondaryText
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                        }

                                        Rectangle {
                                            width: 122
                                            height: 34
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 6
                                            color: compactDangerDeleteMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.danger, 0.16)
                                            border.width: 1
                                            border.color: root.palette.danger

                                            Text {
                                                anchors.centerIn: parent
                                                text: "Delete jail…"
                                                color: root.palette.primaryText
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: compactDangerDeleteMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: !root.demoMode && !root.runningAction
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: root.openDeleteJail()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeTab === "sources"
                anchors.fill: parent
                z: 20
                color: root.palette.panelBackground

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: width
                    contentHeight: sourceFoldersContent.height
                    clip: true

                    Column {
                        id: sourceFoldersContent
                        width: parent.width
                        spacing: 12

                        Row {
                            width: parent.width
                            height: 44
                            spacing: 12

                            Column {
                                width: parent.width - 112
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: "Source folders for " + (root.selectedJail ? root.selectedJail.name : "jail")
                                    color: root.palette.primaryText
                                    font.pixelSize: 22
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: "Temporary, read-only access to one host folder"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 11
                                }
                            }

                            Rectangle {
                                width: 100
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: sourceBackMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Back to Jails"
                                    color: root.palette.primaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: sourceBackMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.runningAction
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.closeSourceFolders()
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 84
                            radius: 8
                            color: Qt.alpha(root.palette.accent, 0.10)
                            border.width: 1
                            border.color: root.palette.accent

                            Column {
                                anchors.fill: parent
                                anchors.margins: 11
                                spacing: 5

                                Text {
                                    text: "What this allows"
                                    color: root.palette.accent
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: "The jail can read this folder at /workspace, but cannot change it, run programs directly from it, or see the folder's parent. Ollama only sees file contents that you explicitly put into a prompt."
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        Text {
                            text: "Currently attached"
                            color: root.palette.primaryText
                            font.pixelSize: 14
                            font.bold: true
                        }

                        Text {
                            visible: root.selectedSourceAttachments.length === 0
                            width: parent.width
                            text: "No source folders are attached to this running jail."
                            color: root.palette.mutedText
                            font.pixelSize: 12
                        }

                        Repeater {
                            model: root.selectedSourceAttachments

                            Rectangle {
                                id: sourceAttachmentRow
                                required property var modelData
                                width: parent.width
                                height: 68
                                radius: 8
                                color: root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Row {
                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 10

                                    Column {
                                        width: parent.width - 126
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4

                                        Text {
                                            width: parent.width
                                            text: sourceAttachmentRow.modelData.target
                                            color: root.palette.primaryText
                                            font.pixelSize: 13
                                            font.bold: true
                                            elide: Text.ElideMiddle
                                        }

                                        Text {
                                            width: parent.width
                                            text: sourceAttachmentRow.modelData.source + "  •  read-only • noexec • temporary"
                                            color: root.palette.secondaryText
                                            font.pixelSize: 11
                                            elide: Text.ElideMiddle
                                        }
                                    }

                                    Rectangle {
                                        width: 116
                                        height: 34
                                        anchors.verticalCenter: parent.verticalCenter
                                        radius: 6
                                        color: detachSourceMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.warning

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Detach"
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: detachSourceMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !root.demoMode && !root.runningAction
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.detachSourceFolder(sourceAttachmentRow.modelData)
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 142
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 7

                                Text {
                                    text: "Choose a host folder"
                                    color: root.palette.primaryText
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Row {
                                    width: parent.width
                                    height: 38
                                    spacing: 8

                                    Rectangle {
                                        width: parent.width - 128
                                        height: parent.height
                                        radius: 6
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: sourcePathInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                        TextInput {
                                            id: sourcePathInput
                                            anchors.fill: parent
                                            anchors.margins: 9
                                            text: root.sourceFolderPath
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: 12
                                            verticalAlignment: TextInput.AlignVCenter
                                            selectByMouse: true
                                            clip: true
                                            onTextEdited: root.chooseSourceFolder(text)
                                        }
                                    }

                                    Rectangle {
                                        width: 120
                                        height: parent.height
                                        radius: 6
                                        color: sourceBrowseMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.accent, 0.15)
                                        border.width: 1
                                        border.color: root.palette.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Browse…"
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: sourceBrowseMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !root.runningAction && !sourcePickerProcess.running
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.browseSourceFolder()
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: "BSDRunner accepts an existing folder inside " + themeLoader.homeDir + ", but refuses the home directory itself."
                                    color: root.palette.mutedText
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }

                                Row {
                                    width: parent.width
                                    height: 30
                                    spacing: 8

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Inside jail: /workspace/"
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                    }

                                    Rectangle {
                                        width: 260
                                        height: parent.height
                                        radius: 5
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.panelBorder

                                        TextInput {
                                            anchors.fill: parent
                                            anchors.margins: 7
                                            text: root.sourceFolderName
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            verticalAlignment: TextInput.AlignVCenter
                                            selectByMouse: true
                                            clip: true
                                            onTextEdited: root.sourceFolderName = text
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 94
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: root.sourceAttachmentReady() ? root.palette.success : root.palette.frameBorder

                            Row {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Column {
                                    width: parent.width - 188
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5

                                    Text {
                                        text: "Review"
                                        color: root.palette.primaryText
                                        font.pixelSize: 14
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.sourceAttachmentReady()
                                            ? root.sourceFolderPath + " → /workspace/" + root.sourceFolderName + "\nRead-only • noexec • nosuid • removed on stop/restart"
                                            : "Choose a folder and a simple destination name. The jail must be running."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 11
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideMiddle
                                    }
                                }

                                Rectangle {
                                    width: 176
                                    height: 38
                                    anchors.verticalCenter: parent.verticalCenter
                                    radius: 7
                                    opacity: attachSourceMouse.enabled ? 1.0 : 0.45
                                    color: attachSourceMouse.containsMouse && attachSourceMouse.enabled ? root.palette.cardHover : Qt.alpha(root.palette.success, 0.16)
                                    border.width: 1
                                    border.color: root.palette.success

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.runningAction ? "Attaching…" : "Attach read-only"
                                        color: root.palette.primaryText
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: attachSourceMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !root.demoMode && !root.runningAction && root.sourceAttachmentReady()
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.attachSourceFolder()
                                    }
                                }
                            }
                        }

                        Text {
                            visible: root.runningAction || root.actionDetails.length > 0
                            width: parent.width
                            text: root.runningAction ? root.statusMessage : root.statusMessage + (root.actionDetails.length > 0 ? "\n" + root.actionDetails : "")
                            color: root.runningAction ? root.palette.accent : root.toneColor(root.statusTone)
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeTab === "delete"
                anchors.fill: parent
                z: 20
                color: root.palette.panelBackground

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 18
                    contentWidth: width
                    contentHeight: deleteContent.height
                    clip: true

                    Column {
                        id: deleteContent
                        width: parent.width
                        spacing: 12

                        Row {
                            width: parent.width
                            height: 38
                            spacing: 12

                            Rectangle {
                                width: 82
                                height: parent.height
                                radius: 6
                                color: deleteBackMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "← Back"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: deleteBackMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.runningAction
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.closeDeleteJail()
                                }
                            }

                            Text {
                                width: parent.width - 94
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Delete " + (root.selectedJail ? root.selectedJail.name : "jail")
                                color: root.palette.primaryText
                                font.pixelSize: 22
                                font.bold: true
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 112
                            radius: 8
                            color: Qt.alpha(root.palette.danger, 0.10)
                            border.width: 1
                            border.color: root.palette.danger

                            Column {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 7

                                Text {
                                    width: parent.width
                                    text: "This is permanent"
                                    color: root.palette.danger
                                    font.pixelSize: 16
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: root.selectedJail
                                        ? "Deleting “" + root.selectedJail.name + "” removes " + root.deleteDataDescription(root.selectedJail) + "."
                                        : "Select a managed Blackship jail before deleting."
                                    color: root.palette.primaryText
                                    font.pixelSize: 13
                                    wrapMode: Text.WordWrap
                                }

                                Text {
                                    width: parent.width
                                    text: "It does not remove FreeBSD itself, Blackship, BSDRunner, shared releases, or any other jail."
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 122
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            Column {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 6

                                Text {
                                    text: "BSDRunner will remove"
                                    color: root.palette.accent
                                    font.pixelSize: 14
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: "• The jail's FreeBSD filesystem and associated ZFS storage\n• Its Blackship manifest entry and generated build context\n• Its starts-at-boot tag, outbound policy, and port forwards"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    lineHeight: 1.25
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 72
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: root.palette.frameBorder
                            ToolTip.visible: deleteStorageMouse.containsMouse
                            ToolTip.text: root.selectedJail ? String(root.selectedJail.path || "Storage path unavailable") : "Storage path unavailable"
                            ToolTip.delay: 350
                            ToolTip.timeout: 10000

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                Text {
                                    text: "Storage being deleted"
                                    color: root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: root.selectedJail ? root.valueOrUnknown(root.selectedJail.path) : "Unknown"
                                    color: root.palette.primaryText
                                    font.pixelSize: 13
                                    elide: Text.ElideMiddle
                                }
                            }

                            MouseArea {
                                id: deleteStorageMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.NoButton
                            }
                        }

                        Rectangle {
                            id: deleteStateCard
                            readonly property bool jailRunning: root.selectedJail && (root.selectedJail.state || "").toLowerCase() === "running"
                            width: parent.width
                            height: 82
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: jailRunning ? root.palette.warning : root.palette.success

                            Row {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 12

                                Column {
                                    width: parent.width - (deleteStateCard.jailRunning ? 170 : 0)
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5

                                    Text {
                                        text: deleteStateCard.jailRunning ? "Stop the jail first" : "Jail is stopped"
                                        color: deleteStateCard.jailRunning ? root.palette.warning : root.palette.success
                                        font.pixelSize: 14
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: deleteStateCard.jailRunning
                                            ? "BSDRunner will not force-delete a running jail. Stop it cleanly before continuing."
                                            : "Its processes are off. You can now confirm permanent deletion."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                Rectangle {
                                    visible: deleteStateCard.jailRunning
                                    width: visible ? 158 : 0
                                    height: 38
                                    anchors.verticalCenter: parent.verticalCenter
                                    radius: 6
                                    color: deleteStopMouse.enabled ? (deleteStopMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.16)) : root.palette.panelBackground
                                    border.width: 1
                                    border.color: root.palette.warning

                                    Text {
                                        anchors.centerIn: parent
                                        text: root.runningAction ? "Stopping…" : "Stop jail first"
                                        color: root.palette.primaryText
                                        font.pixelSize: 12
                                        font.bold: true
                                    }

                                    MouseArea {
                                        id: deleteStopMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: !root.demoMode && !root.runningAction
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.stopJailBeforeDelete()
                                    }
                                }
                            }
                        }

                        Rectangle {
                            readonly property bool jailStopped: root.selectedJail && (root.selectedJail.state || "").toLowerCase() !== "running"
                            visible: jailStopped
                            width: parent.width
                            height: visible ? 142 : 0
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: deleteConfirmationInput.activeFocus ? root.palette.danger : root.palette.frameBorder

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 7

                                Text {
                                    width: parent.width
                                    text: "Type “" + (root.selectedJail ? root.selectedJail.name : "") + "” to confirm"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                Row {
                                    width: parent.width
                                    height: 40
                                    spacing: 8

                                    Rectangle {
                                        width: parent.width - 254
                                        height: parent.height
                                        radius: 6
                                        color: root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.deleteConfirmation === (root.selectedJail ? root.selectedJail.name : "") ? root.palette.danger : root.palette.panelBorder

                                        TextInput {
                                            id: deleteConfirmationInput
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            text: root.deleteConfirmation
                                            enabled: !root.runningAction
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.danger
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: 13
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: root.deleteConfirmation = text
                                        }
                                    }

                                    Rectangle {
                                        readonly property bool ready: !root.demoMode && !root.runningAction && root.selectedJail && root.deleteConfirmation === root.selectedJail.name
                                        width: 246
                                        height: parent.height
                                        radius: 6
                                        opacity: ready ? 1.0 : 0.45
                                        color: ready ? (permanentDeleteMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.danger, 0.18)) : root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.danger

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.selectedJail ? "Permanently delete " + root.selectedJail.name : "Permanently delete jail"
                                            color: root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: permanentDeleteMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: parent.ready
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.permanentlyDeleteJail()
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: "There is no undo. A future backup-and-restore workflow can add a safer archive option."
                                    color: root.palette.mutedText
                                    font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                }
                            }
                        }

                        Text {
                            visible: root.runningAction || root.actionDetails.length > 0
                            width: parent.width
                            text: root.runningAction ? root.statusMessage : root.statusMessage + (root.actionDetails.length > 0 ? "\n" + root.actionDetails : "")
                            color: root.runningAction ? root.palette.accent : root.toneColor(root.statusTone)
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeTab === "resources"
                anchors.fill: parent
                z: 20
                color: root.palette.panelBackground

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 18
                    color: root.palette.panelBackground

                    Column {
                        anchors.fill: parent
                        spacing: 12

                        Row {
                            width: parent.width
                            height: 48
                            spacing: 12

                            Column {
                                width: parent.width - 110
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: "Resource limits for " + (root.selectedJail ? root.selectedJail.name : "jail")
                                    color: root.palette.primaryText
                                    font.pixelSize: 22
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: "Set ceilings that protect the host. Unused memory and CPU remain available to everything else."
                                    color: root.palette.secondaryText
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                width: 98
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: resourceBackMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                opacity: root.runningAction ? 0.45 : 1.0
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Back to Jails"
                                    color: root.palette.primaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: resourceBackMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.runningAction
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.closeResourceLimits()
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: parent.height - 60
                            spacing: 12

                            Rectangle {
                                width: 300
                                height: parent.height
                                radius: 8
                                color: root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 12

                                    Text {
                                        width: parent.width
                                        text: "Currently configured"
                                        color: root.palette.accent
                                        font.pixelSize: 14
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.resourceLimitsSummary(root.selectedJail)
                                        color: root.palette.primaryText
                                        font.pixelSize: 15
                                        font.bold: true
                                        wrapMode: Text.WordWrap
                                    }

                                    Text {
                                        width: parent.width
                                        text: root.selectedJail ? root.selectedJail.resources : "No current usage"
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: 1
                                        color: root.palette.panelBorder
                                    }

                                    Text {
                                        width: parent.width
                                        text: "How limits work"
                                        color: root.palette.primaryText
                                        font.pixelSize: 13
                                        font.bold: true
                                    }

                                    Text {
                                        width: parent.width
                                        text: "Memory is the jail's maximum resident memory. CPU 100% means one full core, so the UI asks for cores. The process ceiling limits how many processes the jail can create."
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: 74
                                        radius: 7
                                        color: Qt.alpha(root.blackshipInfo.rctl_enabled ? root.palette.success : root.palette.warning, 0.12)
                                        border.width: 1
                                        border.color: root.blackshipInfo.rctl_enabled ? root.palette.success : root.palette.warning

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 9
                                            spacing: 4

                                            Text {
                                                width: parent.width
                                                text: root.blackshipInfo.rctl_enabled ? "RCTL ready" : "RCTL is not enabled"
                                                color: root.blackshipInfo.rctl_enabled ? root.palette.success : root.palette.warning
                                                font.pixelSize: 12
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                text: root.blackshipInfo.rctl_enabled ? "FreeBSD can enforce these ceilings." : "Enable kern.racct.enable=1 and reboot before adding limits."
                                                color: root.palette.secondaryText
                                                font.pixelSize: 11
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    Text {
                                        visible: root.selectedJail && root.selectedJail.limits && root.selectedJail.limits.advanced
                                        width: parent.width
                                        text: "Advanced resource settings are present in the manifest. BSDRunner leaves them untouched; use the advanced manifest editor to review or change them."
                                        color: root.palette.warning
                                        font.pixelSize: 12
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width - 312
                                height: parent.height
                                radius: 8
                                color: root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Flickable {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    contentWidth: width
                                    contentHeight: resourceEditorContent.height
                                    clip: true

                                    Column {
                                        id: resourceEditorContent
                                        width: parent.width
                                        spacing: 12

                                        Text {
                                            width: parent.width
                                            text: "Choose a profile"
                                            color: root.palette.accent
                                            font.pixelSize: 14
                                            font.bold: true
                                        }

                                        Row {
                                            width: parent.width
                                            height: 92
                                            spacing: 8

                                            Repeater {
                                                model: [
                                                    {"id": "none", "label": "No limits", "detail": "Share host resources without managed ceilings"},
                                                    {"id": "recommended", "label": "Recommended", "detail": "A practical starting point for this service"},
                                                    {"id": "custom", "label": "Custom", "detail": "Choose memory, CPU, and process ceilings"}
                                                ]

                                                Rectangle {
                                                    id: resourceProfileCard
                                                    required property var modelData
                                                    readonly property bool allowed: root.resourceProfileAllowed(modelData.id)
                                                    readonly property bool selected: root.resourceProfile === modelData.id

                                                    width: (parent.width - 16) / 3
                                                    height: parent.height
                                                    radius: 8
                                                    color: selected ? Qt.alpha(root.palette.accent, 0.16) : resourceProfileMouse.containsMouse && allowed ? root.palette.cardHover : root.palette.panelBackground
                                                    opacity: allowed ? 1.0 : 0.45
                                                    border.width: selected ? 2 : 1
                                                    border.color: selected ? root.palette.accent : root.palette.panelBorder

                                                    Column {
                                                        anchors.fill: parent
                                                        anchors.margins: 10
                                                        spacing: 5

                                                        Text {
                                                            width: parent.width
                                                            text: resourceProfileCard.modelData.label
                                                            color: root.palette.primaryText
                                                            font.pixelSize: 13
                                                            font.bold: true
                                                            elide: Text.ElideRight
                                                        }

                                                        Text {
                                                            width: parent.width
                                                            text: resourceProfileCard.modelData.detail
                                                            color: root.palette.secondaryText
                                                            font.pixelSize: 11
                                                            wrapMode: Text.WordWrap
                                                            maximumLineCount: 3
                                                            elide: Text.ElideRight
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: resourceProfileMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        enabled: resourceProfileCard.allowed && !root.runningAction
                                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                        onClicked: {
                                                            root.resourceProfile = resourceProfileCard.modelData.id
                                                            root.clearPendingAction()
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            visible: root.selectedJail && root.selectedJail.preset === "ollama"
                                            width: parent.width
                                            text: "Ollama must keep a memory ceiling, so No limits is unavailable. Custom Ollama memory is capped at 75% of host RAM."
                                            color: root.palette.warning
                                            font.pixelSize: 11
                                            wrapMode: Text.WordWrap
                                        }

                                        Rectangle {
                                            visible: root.resourceProfile === "custom"
                                            width: parent.width
                                            height: 112
                                            radius: 8
                                            color: root.palette.panelBackground
                                            border.width: 1
                                            border.color: root.resourceInputsValid() ? root.palette.panelBorder : root.palette.warning

                                            Row {
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                spacing: 8

                                                Column {
                                                    width: (parent.width - 16) / 3
                                                    spacing: 6

                                                    Text {
                                                        text: "Memory cap (GiB)"
                                                        color: root.palette.secondaryText
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }

                                                    Rectangle {
                                                        width: parent.width
                                                        height: 38
                                                        radius: 6
                                                        color: root.palette.cardBackground
                                                        border.width: 1
                                                        border.color: resourceMemoryInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                                        TextInput {
                                                            id: resourceMemoryInput
                                                            anchors.fill: parent
                                                            anchors.margins: 9
                                                            text: root.resourceMemoryGiB
                                                            color: root.palette.primaryText
                                                            font.pixelSize: 14
                                                            selectByMouse: true
                                                            validator: DoubleValidator { bottom: 0.1; top: 1024; decimals: 1 }
                                                            onTextEdited: {
                                                                root.resourceMemoryGiB = text
                                                                root.clearPendingAction()
                                                            }
                                                        }
                                                    }

                                                    Text {
                                                        text: root.selectedJail && root.selectedJail.preset === "ollama" ? "Minimum 4 GiB" : "Minimum 0.125 GiB"
                                                        color: root.palette.mutedText
                                                        font.pixelSize: 10
                                                    }
                                                }

                                                Column {
                                                    width: (parent.width - 16) / 3
                                                    spacing: 6

                                                    Text {
                                                        text: "CPU cores"
                                                        color: root.palette.secondaryText
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }

                                                    Rectangle {
                                                        width: parent.width
                                                        height: 38
                                                        radius: 6
                                                        color: root.palette.cardBackground
                                                        border.width: 1
                                                        border.color: resourceCpuInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                                        TextInput {
                                                            id: resourceCpuInput
                                                            anchors.fill: parent
                                                            anchors.margins: 9
                                                            text: root.resourceCpuCores
                                                            color: root.palette.primaryText
                                                            font.pixelSize: 14
                                                            selectByMouse: true
                                                            validator: IntValidator { bottom: 1; top: Math.max(1, root.hostCpuCount()) }
                                                            onTextEdited: {
                                                                root.resourceCpuCores = text
                                                                root.clearPendingAction()
                                                            }
                                                        }
                                                    }

                                                    Text {
                                                        text: "Host has " + root.hostCpuCount() + " logical CPUs"
                                                        color: root.palette.mutedText
                                                        font.pixelSize: 10
                                                    }
                                                }

                                                Column {
                                                    width: (parent.width - 16) / 3
                                                    spacing: 6

                                                    Text {
                                                        text: "Maximum processes"
                                                        color: root.palette.secondaryText
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                    }

                                                    Rectangle {
                                                        width: parent.width
                                                        height: 38
                                                        radius: 6
                                                        color: root.palette.cardBackground
                                                        border.width: 1
                                                        border.color: resourceProcessInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                                        TextInput {
                                                            id: resourceProcessInput
                                                            anchors.fill: parent
                                                            anchors.margins: 9
                                                            text: root.resourceMaxProcesses
                                                            color: root.palette.primaryText
                                                            font.pixelSize: 14
                                                            selectByMouse: true
                                                            validator: IntValidator { bottom: 32; top: 4096 }
                                                            onTextEdited: {
                                                                root.resourceMaxProcesses = text
                                                                root.clearPendingAction()
                                                            }
                                                        }
                                                    }

                                                    Text {
                                                        text: "32–4096"
                                                        color: root.palette.mutedText
                                                        font.pixelSize: 10
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            width: parent.width
                                            height: 104
                                            radius: 8
                                            color: Qt.alpha(root.palette.accent, 0.10)
                                            border.width: 1
                                            border.color: root.palette.accent

                                            Column {
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                spacing: 5

                                                Text {
                                                    width: parent.width
                                                    text: "Review"
                                                    color: root.palette.primaryText
                                                    font.pixelSize: 13
                                                    font.bold: true
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: root.resourceReviewText()
                                                    color: root.palette.secondaryText
                                                    font.pixelSize: 12
                                                    wrapMode: Text.WordWrap
                                                    maximumLineCount: 2
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: root.selectedJail && (root.selectedJail.state || "").toLowerCase() === "running" ? "Blackship operation: validate manifest → save → eva live update" : "Blackship operation: validate manifest → save → enforce on next start"
                                                    color: root.palette.mutedText
                                                    font.pixelSize: 10
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }

                                        Row {
                                            width: parent.width
                                            height: 36
                                            spacing: 8

                                            Rectangle {
                                                width: 158
                                                height: parent.height
                                                radius: 7
                                                color: resourceApplyMouse.containsMouse && resourceApplyMouse.enabled ? Qt.alpha(root.palette.accent, 0.24) : Qt.alpha(root.palette.accent, 0.14)
                                                opacity: resourceApplyMouse.enabled ? 1.0 : 0.45
                                                border.width: 1
                                                border.color: root.palette.accent

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: "Review and apply"
                                                    color: root.palette.primaryText
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: resourceApplyMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: !root.demoMode && root.resourceInputsValid() && !root.runningAction && root.pendingActionId.length === 0
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: root.prepareResourceAction()
                                                }
                                            }

                                            Text {
                                                width: parent.width - 166
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.demoMode ? "Demo mode is read-only." : !root.resourceInputsValid() ? "Choose valid limits before continuing." : root.runningAction ? "Applying and verifying…" : "A final confirmation appears below."
                                                color: root.resourceInputsValid() ? root.palette.secondaryText : root.palette.warning
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Rectangle {
                                            visible: root.pendingActionId.indexOf("blackship-resources|") === 0
                                            width: parent.width
                                            height: 112
                                            radius: 8
                                            color: root.palette.panelBackground
                                            border.width: 1
                                            border.color: root.palette.warning

                                            Column {
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                spacing: 7

                                                Text {
                                                    width: parent.width
                                                    text: root.pendingActionLabel
                                                    color: root.palette.primaryText
                                                    font.pixelSize: 13
                                                    font.bold: true
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: root.pendingActionDescription
                                                    color: root.palette.secondaryText
                                                    font.pixelSize: 11
                                                    wrapMode: Text.WordWrap
                                                    maximumLineCount: 2
                                                    elide: Text.ElideRight
                                                }

                                                Row {
                                                    height: 28
                                                    spacing: 8

                                                    Rectangle {
                                                        width: 92
                                                        height: parent.height
                                                        radius: 6
                                                        color: resourceConfirmMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.warning, 0.18)
                                                        border.width: 1
                                                        border.color: root.palette.warning

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "Confirm"
                                                            color: root.palette.primaryText
                                                            font.pixelSize: 12
                                                            font.bold: true
                                                        }

                                                        MouseArea {
                                                            id: resourceConfirmMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            onClicked: root.confirmPendingAction()
                                                        }
                                                    }

                                                    Rectangle {
                                                        width: 80
                                                        height: parent.height
                                                        radius: 6
                                                        color: resourceCancelMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                                        border.width: 1
                                                        border.color: root.palette.panelBorder

                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "Cancel"
                                                            color: root.palette.secondaryText
                                                            font.pixelSize: 12
                                                            font.bold: true
                                                        }

                                                        MouseArea {
                                                            id: resourceCancelMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            onClicked: root.clearPendingAction()
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            visible: root.runningAction || root.actionDetails.length > 0
                                            width: parent.width
                                            text: root.runningAction ? "Applying resource limits…" : root.statusMessage + (root.actionDetails.length > 0 ? "\n" + root.actionDetails : "")
                                            color: root.runningAction ? root.palette.accent : root.toneColor(root.statusTone)
                                            font.pixelSize: 12
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeTab === "manifest"
                anchors.fill: parent
                z: 20
                color: root.palette.panelBackground

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 18
                    color: root.palette.panelBackground

                    Column {
                        anchors.fill: parent
                        spacing: 12

                        Row {
                            width: parent.width
                            height: 48
                            spacing: 12

                            Column {
                                width: parent.width - 222
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: "Blackship jail manifest"
                                    color: root.palette.primaryText
                                    font.pixelSize: 22
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: root.manifestPath
                                    color: root.palette.mutedText
                                    font.pixelSize: 11
                                    elide: Text.ElideMiddle
                                }
                            }

                            Rectangle {
                                width: 100
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.manifestDirty ? root.palette.warning : root.palette.success

                                Text {
                                    anchors.centerIn: parent
                                    text: root.manifestLoading ? "Loading…" : root.manifestBusy ? "Working…" : root.manifestDirty ? "Unsaved" : "Current"
                                    color: root.manifestDirty ? root.palette.warning : root.palette.success
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                width: 98
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: manifestBackMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                opacity: root.manifestLoading ? 0.45 : 1.0
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Back to Jails"
                                    color: root.palette.primaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: manifestBackMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.manifestLoading && !root.manifestBusy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.closeManifestViewer()
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: 40
                            spacing: 8

                            Text {
                                width: parent.width - 304
                                height: parent.height
                                text: "Edit desired state directly. Dry Run validates TOML and shows the Eva plan; Apply validates again, installs the candidate, and reconciles running jails."
                                color: root.palette.secondaryText
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                                verticalAlignment: Text.AlignVCenter
                            }

                            Rectangle {
                                width: 88
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: manifestRevertMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                opacity: root.manifestDirty && !root.manifestBusy ? 1.0 : 0.45
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Revert"
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: manifestRevertMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.manifestDirty && !root.manifestLoading && !root.manifestBusy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.revertManifestEdits()
                                }
                            }

                            Rectangle {
                                width: 96
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: manifestDryRunMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                opacity: root.manifestDirty && !root.manifestBusy ? 1.0 : 0.45
                                border.width: 1
                                border.color: root.palette.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "Dry Run"
                                    color: root.palette.accent
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: manifestDryRunMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.manifestDirty && !root.manifestLoading && !root.manifestBusy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.startManifestOperation("preview")
                                }
                            }

                            Rectangle {
                                width: 96
                                height: 34
                                anchors.verticalCenter: parent.verticalCenter
                                radius: 7
                                color: manifestApplyMouse.containsMouse ? Qt.lighter(root.palette.accent, 1.08) : root.palette.accent
                                opacity: root.manifestDirty && !root.manifestBusy ? 1.0 : 0.45

                                Text {
                                    anchors.centerIn: parent
                                    text: "Apply"
                                    color: root.palette.panelBackground
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: manifestApplyMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: root.manifestDirty && !root.manifestLoading && !root.manifestBusy
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: root.startManifestOperation("apply")
                                }
                            }
                        }

                        Rectangle {
                            visible: root.manifestResultMessage.length > 0
                            width: parent.width
                            height: visible ? 122 : 0
                            radius: 7
                            color: Qt.alpha(root.toneColor(root.manifestResultTone), 0.08)
                            border.width: 1
                            border.color: root.toneColor(root.manifestResultTone)

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 10
                                text: root.manifestResultMessage
                                color: root.toneColor(root.manifestResultTone)
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            ScrollView {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                anchors.topMargin: 32
                                anchors.bottomMargin: 6
                                clip: true
                                ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                TextArea {
                                    text: root.manifestResultDetails
                                    readOnly: true
                                    selectByMouse: true
                                    wrapMode: TextEdit.NoWrap
                                    color: root.palette.secondaryText
                                    selectionColor: root.palette.accent
                                    selectedTextColor: root.palette.panelBackground
                                    font.family: "monospace"
                                    font.pixelSize: 11
                                    padding: 4
                                    background: null
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: parent.height - 112 - (root.manifestResultMessage.length > 0 ? 134 : 0)
                            radius: 8
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: root.manifestError.length > 0 ? root.palette.danger : root.palette.frameBorder

                            Text {
                                visible: root.manifestLoading || root.manifestError.length > 0
                                anchors.centerIn: parent
                                width: parent.width - 48
                                text: root.manifestLoading ? "Loading this jail’s manifest…" : root.manifestError
                                color: root.manifestError.length > 0 ? root.palette.danger : root.palette.secondaryText
                                font.pixelSize: 14
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }

                            ScrollView {
                                id: manifestScrollView

                                visible: !root.manifestLoading && root.manifestError.length === 0
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true
                                ScrollBar.horizontal.policy: ScrollBar.AsNeeded
                                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                                TextArea {
                                    id: manifestEditor
                                    text: root.manifestContent
                                    readOnly: root.manifestLoading || root.manifestBusy
                                    selectByMouse: true
                                    wrapMode: TextEdit.NoWrap
                                    color: root.palette.primaryText
                                    selectionColor: root.palette.accent
                                    selectedTextColor: root.palette.panelBackground
                                    font.family: "monospace"
                                    font.pixelSize: 13
                                    padding: 12
                                    background: null
                                    onTextChanged: {
                                        if (!root.manifestLoading && !root.manifestBusy && root.manifestContent !== text)
                                            root.manifestContent = text
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: root.activeTab === "create"
                anchors.fill: parent
                z: 20
                color: root.palette.panelBackground

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 18
                    color: root.palette.panelBackground

                    Column {
                        anchors.fill: parent
                        spacing: 12

                        Row {
                            width: parent.width
                            height: 42
                            spacing: 12

                            Column {
                                width: parent.width - 228
                                spacing: 2

                                Text {
                                    width: parent.width
                                    text: "Create a Service Jail"
                                    color: root.palette.primaryText
                                    font.pixelSize: 22
                                    font.bold: true
                                }

                                Text {
                                    width: parent.width
                                    text: "Blackship-managed • private by default • typed confirmation before changes"
                                    color: root.palette.accent
                                    font.pixelSize: root.wizardControlFontSize
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                width: 88
                                height: 34
                                radius: 7
                                color: closePreviewMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                                border.width: 1
                                border.color: root.palette.panelBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: "Jails"
                                    color: root.palette.primaryText
                                    font.pixelSize: 13
                                    font.bold: true
                                }

                                MouseArea {
                                    id: closePreviewMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: !root.wizardBusy
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.closeCreatePreview()
                                }
                            }

                            Rectangle {
                                width: 116
                                height: 34
                                radius: 7
                                color: Qt.alpha(root.palette.accent, 0.18)
                                border.width: 1
                                border.color: root.palette.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: "Create"
                                    color: root.palette.accent
                                    font.pixelSize: 13
                                    font.bold: true
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: 58
                            spacing: 8

                            Repeater {
                                model: root.starterChoices

                                Rectangle {
                                    id: starterCard
                                    required property var modelData
                                    readonly property bool selected: root.selectedPreset === modelData.id
                                    width: (parent.width - 24) / 4
                                    height: 58
                                    radius: 7
                                    color: selected ? Qt.alpha(root.palette.accent, 0.18) : root.palette.panelBackground
                                    border.width: 1
                                    border.color: selected ? root.palette.accent : root.palette.panelBorder

                                    Column {
                                        anchors.fill: parent
                                        anchors.margins: 7
                                        spacing: 2

                                        Text {
                                            width: parent.width
                                            text: starterCard.modelData.label
                                            color: starterCard.selected ? root.palette.accent : root.palette.primaryText
                                            font.pixelSize: 12
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: starterCard.modelData.detail
                                            color: root.palette.mutedText
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: !root.wizardBusy
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.selectStarterPreset(starterCard.modelData.id)
                                        }
                                    }
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: 46
                            spacing: 8

                            Repeater {
                                model: root.wizardSteps

                                Rectangle {
                                    id: wizardStepCard
                                    required property string modelData
                                    required property int index
                                    readonly property bool active: root.wizardStep === index
                                    readonly property bool complete: root.wizardStep > index || root.creationStage === "complete"

                                    width: (parent.width - 32) / 5
                                    height: 46
                                    radius: 7
                                    color: active ? Qt.alpha(root.palette.accent, 0.18) : root.palette.panelBackground
                                    border.width: 1
                                    border.color: active ? root.palette.accent : complete ? root.palette.success : root.palette.panelBorder

                                    Text {
                                        anchors.centerIn: parent
                                        text: (wizardStepCard.complete ? "✓ " : (wizardStepCard.index + 1) + ". ") + wizardStepCard.modelData
                                        color: wizardStepCard.active ? root.palette.accent : wizardStepCard.complete ? root.palette.success : root.palette.secondaryText
                                        font.pixelSize: root.wizardControlFontSize
                                        font.bold: true
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: wizardStepCard.index < root.wizardStep && !root.wizardBusy
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: root.selectWizardStep(wizardStepCard.index)
                                    }
                                }
                            }
                        }

                        Row {
                            width: parent.width
                            height: parent.height - 182
                            spacing: 14

                            Rectangle {
                                width: 320
                                height: parent.height
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 9

                                    Text {
                                        width: parent.width
                                        text: (root.wizardStep + 1) + ". " + root.wizardSteps[root.wizardStep]
                                        color: root.palette.accent
                                        font.pixelSize: root.wizardHeadingFontSize
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 0
                                        width: parent.width
                                        height: root.storageReady() ? 190 : 330
                                        radius: 7
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: root.storageReady() ? root.palette.success : root.storageSetupStage === "failed" ? root.palette.danger : root.palette.warning

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 8

                                            Text {
                                                width: parent.width
                                                text: root.storageReady() ? "Blackship project ready" : root.blackshipInfo.compatible ? "Choose a ZFS pool" : "Install Blackship " + (root.blackshipInfo.minimum_version || "0.6.2")
                                                color: root.palette.primaryText
                                                font.pixelSize: root.wizardHeadingFontSize
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                text: root.storageReady() ? "BSDRunner owns one Blackship project, its private network, and the service jail datasets." : root.blackshipInfo.compatible ? "BSDRunner will use POOL/bsdrunner/blackship and create a route-safe private network." : "The official FreeBSD amd64 binary is pinned and SHA-256 verified. Compatible newer versions are never downgraded."
                                                color: root.palette.secondaryText
                                                font.pixelSize: root.wizardBodyFontSize
                                                wrapMode: Text.WordWrap
                                            }

                                            Text {
                                                visible: root.storageReady()
                                                width: parent.width
                                                text: "✓ " + root.storageTargetDataset()
                                                color: root.palette.success
                                                font.pixelSize: root.wizardBodyFontSize
                                                font.bold: true
                                                wrapMode: Text.WordWrap
                                            }

                                            Text {
                                                visible: root.storageReady()
                                                width: parent.width
                                                text: "Manifest and private network configured"
                                                color: root.palette.mutedText
                                                font.pixelSize: root.wizardCaptionFontSize
                                                wrapMode: Text.WordWrap
                                            }

                                            Rectangle {
                                                visible: !root.storageReady()
                                                width: parent.width
                                                height: 42
                                                radius: 6
                                                color: storagePoolMouse.containsMouse && root.storagePools().length > 1 ? root.palette.cardHover : root.palette.panelBackground
                                                border.width: 1
                                                border.color: root.selectedStoragePool.length > 0 ? root.palette.accent : root.palette.danger

                                                Row {
                                                    anchors.fill: parent
                                                    anchors.margins: 10

                                                    Text {
                                                        width: parent.width - 58
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: root.selectedStoragePool.length > 0 ? "Pool: " + root.selectedStoragePool : "No ZFS pool detected"
                                                        color: root.palette.primaryText
                                                        font.pixelSize: root.wizardControlFontSize
                                                        font.bold: true
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        width: 58
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        horizontalAlignment: Text.AlignRight
                                                        text: root.storagePools().length > 1 ? "Next ›" : ""
                                                        color: root.palette.accent
                                                        font.pixelSize: root.wizardCaptionFontSize
                                                        font.bold: true
                                                    }
                                                }

                                                MouseArea {
                                                    id: storagePoolMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: root.storagePools().length > 1 && !root.storageSetupRunning
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: root.cycleStoragePool()
                                                }
                                            }

                                            Text {
                                                visible: !root.storageReady()
                                                width: parent.width
                                                text: "Target: " + root.storageTargetDataset()
                                                color: root.palette.mutedText
                                                font.pixelSize: root.wizardCaptionFontSize
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                visible: !root.storageReady()
                                                width: parent.width
                                                text: "Type “" + (root.blackshipInfo.compatible ? root.selectedStoragePool : (root.blackshipInfo.minimum_version || "0.6.2")) + "” to confirm"
                                                color: root.palette.secondaryText
                                                font.pixelSize: root.wizardCaptionFontSize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Rectangle {
                                                visible: !root.storageReady()
                                                width: parent.width
                                                height: 38
                                                radius: 6
                                                color: root.palette.panelBackground
                                                border.width: 1
                                                border.color: storageConfirmationInput.activeFocus ? root.palette.accent : root.storageConfirmation === (root.blackshipInfo.compatible ? root.selectedStoragePool : (root.blackshipInfo.minimum_version || "0.6.2")) ? root.palette.success : root.palette.panelBorder

                                                TextInput {
                                                    id: storageConfirmationInput
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    text: root.storageConfirmation
                                                    enabled: !root.storageSetupRunning && (!root.blackshipInfo.compatible || root.selectedStoragePool.length > 0)
                                                    color: root.palette.primaryText
                                                    selectionColor: root.palette.accent
                                                    selectedTextColor: root.palette.panelBackground
                                                    font.pixelSize: root.wizardControlFontSize
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    clip: true
                                                    onTextEdited: root.storageConfirmation = text
                                                }
                                            }

                                            Rectangle {
                                                id: storageSetupButton

                                                visible: !root.storageReady()
                                                width: parent.width
                                                height: 42
                                                radius: 7
                                                color: root.canConfigureStorage() ? (storageSetupMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.success, 0.18)) : root.palette.panelBackground
                                                border.width: 1
                                                border.color: root.canConfigureStorage() ? root.palette.success : root.palette.panelBorder

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: root.demoMode ? "Setup Disabled in Demo" : root.storageSetupRunning ? "Working…" : !root.canConfigureStorage() ? "Type the confirmation above to continue" : root.blackshipInfo.compatible ? "Create Blackship Project" : "Install Verified Blackship"
                                                    color: root.canConfigureStorage() ? root.palette.success : root.palette.mutedText
                                                    font.pixelSize: root.wizardBodyFontSize
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: storageSetupMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: !root.demoMode && !root.storageSetupRunning && !root.storageReady()
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: {
                                                        if (root.canConfigureStorage()) {
                                                            root.startStorageSetup()
                                                            return
                                                        }
                                                        root.storageSetupStage = "failed"
                                                        root.storageSetupMessage = "Type “" + (root.blackshipInfo.compatible ? root.selectedStoragePool : (root.blackshipInfo.minimum_version || "0.6.2")) + "” exactly in the confirmation field first."
                                                        storageConfirmationInput.forceActiveFocus()
                                                    }
                                                }
                                            }

                                            Text {
                                                visible: !root.storageReady() && root.storageSetupMessage.length > 0
                                                width: parent.width
                                                text: root.storageSetupMessage
                                                color: root.storageSetupStage === "failed" ? root.palette.danger : root.palette.accent
                                                font.pixelSize: root.wizardCaptionFontSize
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 2
                                        width: parent.width
                                        height: root.networkReady() ? 142 : 248
                                        radius: 7
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: root.networkReady() ? root.palette.success : root.networkSetupStage === "failed" ? root.palette.danger : root.palette.warning

                                        Column {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 7

                                            Text {
                                                width: parent.width
                                                text: root.networkReady() ? "Blackship private network ready" : "Configure private jail networking"
                                                color: root.palette.primaryText
                                                font.pixelSize: root.wizardHeadingFontSize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: root.networkReady() ? "✓ blackship0   ✓ PF NAT + Blackship anchors" : "! Finish Blackship project setup in Storage"
                                                color: root.networkReady() ? root.palette.success : root.palette.warning
                                                font.pixelSize: root.wizardBodyFontSize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                width: parent.width
                                                text: "Uplink: " + (root.networkInfo.external_interface || "not detected") + " • address checked against host routes"
                                                color: root.palette.mutedText
                                                font.pixelSize: root.wizardCaptionFontSize
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                visible: !root.networkReady()
                                                width: parent.width
                                                text: "Type “" + root.previewAddress + "” to confirm"
                                                color: root.palette.secondaryText
                                                font.pixelSize: root.wizardCaptionFontSize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Rectangle {
                                                visible: !root.networkReady()
                                                width: parent.width
                                                height: 38
                                                radius: 6
                                                color: root.palette.panelBackground
                                                border.width: 1
                                                border.color: networkConfirmationInput.activeFocus ? root.palette.accent : root.networkConfirmation === root.previewAddress && root.previewAddress.length > 0 ? root.palette.success : root.palette.panelBorder

                                                TextInput {
                                                    id: networkConfirmationInput
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    text: root.networkConfirmation
                                                    enabled: !root.networkSetupRunning && root.previewAddress.length > 0
                                                    color: root.palette.primaryText
                                                    selectionColor: root.palette.accent
                                                    selectedTextColor: root.palette.panelBackground
                                                    font.pixelSize: root.wizardControlFontSize
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    clip: true
                                                    onTextEdited: root.networkConfirmation = text
                                                }
                                            }

                                            Rectangle {
                                                visible: !root.networkReady()
                                                width: parent.width
                                                height: 42
                                                radius: 7
                                                color: networkSetupMouse.enabled ? (networkSetupMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.success, 0.18)) : root.palette.panelBackground
                                                border.width: 1
                                                border.color: networkSetupMouse.enabled ? root.palette.success : root.palette.panelBorder

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: root.demoMode ? "Setup Disabled in Demo" : root.networkSetupRunning ? "Configuring Networking…" : "Configure Jail Networking"
                                                    color: networkSetupMouse.enabled ? root.palette.success : root.palette.mutedText
                                                    font.pixelSize: root.wizardBodyFontSize
                                                    font.bold: true
                                                }

                                                MouseArea {
                                                    id: networkSetupMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: root.canConfigureNetwork()
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: root.startNetworkSetup()
                                                }
                                            }

                                            Text {
                                                visible: !root.networkReady() && root.networkSetupMessage.length > 0
                                                width: parent.width
                                                text: root.networkSetupMessage
                                                color: root.networkSetupStage === "failed" ? root.palette.danger : root.palette.accent
                                                font.pixelSize: root.wizardCaptionFontSize
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    Text {
                                        visible: root.wizardStep === 3
                                        width: parent.width
                                        text: "Jail name" + (root.selectedPreset === "blank" ? " • required" : "")
                                        color: root.palette.secondaryText
                                        font.pixelSize: root.wizardBodyFontSize
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 3
                                        width: parent.width
                                        height: 40
                                        radius: 6
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: previewNameInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                        TextInput {
                                            id: previewNameInput
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            text: root.previewName
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: root.wizardControlFontSize
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: {
                                                root.previewName = text
                                                root.invalidateCreatePlan()
                                            }
                                        }
                                    }

                                    Text {
                                        visible: root.wizardStep === 3
                                        width: parent.width
                                        text: "Outbound access"
                                        color: root.palette.secondaryText
                                        font.pixelSize: root.wizardBodyFontSize
                                        font.bold: true
                                    }

                                    Row {
                                        visible: root.wizardStep === 3
                                        width: parent.width
                                        height: 92
                                        spacing: 6

                                        Repeater {
                                            model: root.outboundPolicyChoices

                                            Rectangle {
                                                id: previewPolicyCard
                                                required property var modelData
                                                readonly property bool selected: root.previewOutboundPolicy === modelData.id

                                                width: (parent.width - 12) / 3
                                                height: parent.height
                                                radius: 7
                                                clip: true
                                                color: previewPolicyMouse.containsMouse ? root.palette.cardHover : selected ? Qt.alpha(root.palette.accent, 0.16) : root.palette.cardBackground
                                                border.width: 1
                                                border.color: selected ? root.palette.accent : root.palette.panelBorder

                                                Column {
                                                    anchors.fill: parent
                                                    anchors.margins: 7
                                                    spacing: 4

                                                    Text {
                                                        width: parent.width
                                                        text: (previewPolicyCard.selected ? "✓ " : "") + previewPolicyCard.modelData.label
                                                        color: previewPolicyCard.selected ? root.palette.accent : root.palette.primaryText
                                                        font.pixelSize: root.wizardBodyFontSize
                                                        font.bold: true
                                                        wrapMode: Text.WordWrap
                                                        maximumLineCount: 2
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        width: parent.width
                                                        text: previewPolicyCard.modelData.detail
                                                        color: root.palette.mutedText
                                                        font.pixelSize: root.wizardCaptionFontSize
                                                        wrapMode: Text.WordWrap
                                                        maximumLineCount: 2
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                MouseArea {
                                                    id: previewPolicyMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.chooseOutboundPolicy(previewPolicyCard.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: root.wizardStep === 1
                                        width: parent.width
                                        text: "FreeBSD release"
                                        color: root.palette.secondaryText
                                        font.pixelSize: root.wizardBodyFontSize
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 1
                                        width: parent.width
                                        height: 52
                                        z: root.releaseMenuOpen ? 30 : 0
                                        radius: 6
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: root.releaseMenuOpen ? root.palette.accent : root.palette.panelBorder

                                        Row {
                                            anchors.fill: parent
                                            anchors.margins: 10

                                            Column {
                                                width: parent.width - 28
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 1

                                                Text {
                                                    width: parent.width
                                                    text: root.previewRelease
                                                    color: root.palette.primaryText
                                                    font.pixelSize: root.wizardControlFontSize
                                                    font.bold: true
                                                    elide: Text.ElideRight
                                                }

                                                Text {
                                                    width: parent.width
                                                    text: root.releaseSelectionDetail()
                                                    color: root.palette.mutedText
                                                    font.pixelSize: root.wizardCaptionFontSize
                                                    elide: Text.ElideRight
                                                }
                                            }

                                            Text {
                                                width: 28
                                                anchors.verticalCenter: parent.verticalCenter
                                                horizontalAlignment: Text.AlignRight
                                                text: root.releaseMenuOpen ? "⌃" : "⌄"
                                                color: root.palette.accent
                                                font.pixelSize: 14
                                                font.bold: true
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.releaseMenuOpen = !root.releaseMenuOpen
                                        }

                                        Rectangle {
                                            visible: root.releaseMenuOpen
                                            x: 0
                                            y: parent.height + 4
                                            width: parent.width
                                            height: Math.min(root.releaseChoices().length * 50 + 8, 164)
                                            z: 40
                                            radius: 7
                                            color: root.palette.cardBackground
                                            border.width: 1
                                            border.color: root.palette.accent

                                            Flickable {
                                                anchors.fill: parent
                                                anchors.margins: 4
                                                contentWidth: width
                                                contentHeight: releaseChoiceColumn.height
                                                clip: true

                                                Column {
                                                    id: releaseChoiceColumn
                                                    width: parent.width

                                                    Repeater {
                                                        model: root.releaseChoices()

                                                        Rectangle {
                                                            id: releaseChoice
                                                            required property var modelData

                                                            width: parent.width
                                                            height: 50
                                                            radius: 5
                                                            color: releaseChoiceMouse.containsMouse ? root.palette.cardHover : "transparent"

                                                            Column {
                                                                anchors.fill: parent
                                                                anchors.margins: 7
                                                                spacing: 2

                                                                Text {
                                                                    width: parent.width
                                                                    text: releaseChoice.modelData.label
                                                                    color: root.palette.primaryText
                                                                    font.pixelSize: root.wizardControlFontSize
                                                                    font.bold: true
                                                                    elide: Text.ElideRight
                                                                }

                                                                Text {
                                                                    width: parent.width
                                                                    text: releaseChoice.modelData.detail
                                                                    color: root.palette.mutedText
                                                                    font.pixelSize: root.wizardCaptionFontSize
                                                                    elide: Text.ElideRight
                                                                }
                                                            }

                                                            MouseArea {
                                                                id: releaseChoiceMouse
                                                                anchors.fill: parent
                                                                hoverEnabled: true
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: root.chooseRelease(releaseChoice.modelData)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 1 && root.previewReleaseCustom
                                        width: parent.width
                                        height: visible ? 40 : 0
                                        radius: 6
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: previewReleaseInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                        TextInput {
                                            id: previewReleaseInput
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            text: root.previewRelease
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: root.wizardControlFontSize
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: {
                                                root.previewRelease = text
                                                root.previewReleaseCustomized = true
                                                root.invalidateCreatePlan()
                                            }
                                        }
                                    }

                                    Text {
                                        visible: root.wizardStep === 1
                                        width: parent.width
                                        text: root.bastilleReleases.length > 0 ? "Ready releases: " + root.bastilleReleases.join(", ") : "Selected release will be downloaded before creation."
                                        color: root.bastilleReleases.length > 0 ? root.palette.mutedText : root.palette.warning
                                        font.pixelSize: root.wizardCaptionFontSize
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        visible: root.wizardStep === 2
                                        width: parent.width
                                        text: "IP address / CIDR"
                                        color: root.palette.secondaryText
                                        font.pixelSize: root.wizardBodyFontSize
                                        font.bold: true
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 2
                                        width: parent.width
                                        height: 40
                                        radius: 6
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: previewAddressInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                        TextInput {
                                            id: previewAddressInput
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            text: root.previewAddress
                                            color: root.palette.primaryText
                                            selectionColor: root.palette.accent
                                            selectedTextColor: root.palette.panelBackground
                                            font.pixelSize: root.wizardControlFontSize
                                            verticalAlignment: TextInput.AlignVCenter
                                            clip: true
                                            onTextEdited: {
                                                root.previewAddress = text
                                                root.previewAddressCustomized = true
                                                root.networkConfirmation = ""
                                                root.networkSetupStage = "idle"
                                                root.networkSetupMessage = ""
                                                root.networkSetupDetails = ""
                                                root.invalidateCreatePlan()
                                            }
                                        }
                                    }

                                    Row {
                                        visible: root.wizardStep === 3
                                        width: parent.width
                                        height: 44
                                        spacing: 10

                                        Column {
                                            width: parent.width - 104
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 2

                                            Text {
                                                width: parent.width
                                                text: "Start at boot"
                                                color: root.palette.primaryText
                                                font.pixelSize: root.wizardControlFontSize
                                                font.bold: true
                                            }

                                            Text {
                                                width: parent.width
                                                text: root.previewAutostart ? "Starts through BSDRunner's Blackship boot service" : "Off by default"
                                                color: root.palette.mutedText
                                                font.pixelSize: root.wizardCaptionFontSize
                                            }
                                        }

                                        Rectangle {
                                            width: 94
                                            height: 32
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 16
                                            color: root.previewAutostart ? Qt.alpha(root.palette.success, 0.22) : root.palette.cardBackground
                                            border.width: 1
                                            border.color: root.previewAutostart ? root.palette.success : root.palette.panelBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: root.previewAutostart ? "Enabled" : "Disabled"
                                                color: root.previewAutostart ? root.palette.success : root.palette.secondaryText
                                                font.pixelSize: root.wizardBodyFontSize
                                                font.bold: true
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    root.previewAutostart = !root.previewAutostart
                                                    root.invalidateCreatePlan()
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 4
                                        width: parent.width
                                        height: creationConfirmationContent.implicitHeight + 20
                                        radius: 7
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: root.creationConfirmation === root.previewName ? root.palette.success : root.palette.panelBorder

                                        Column {
                                            id: creationConfirmationContent

                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.margins: 10
                                            spacing: 6

                                            Text {
                                                width: parent.width
                                                text: "Type “" + root.previewName + "” to confirm"
                                                color: root.palette.primaryText
                                                font.pixelSize: root.wizardBodyFontSize
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            Rectangle {
                                                width: parent.width
                                                height: 40
                                                radius: 6
                                                color: root.palette.panelBackground
                                                border.width: 1
                                                border.color: creationConfirmationInput.activeFocus ? root.palette.accent : root.palette.panelBorder

                                                TextInput {
                                                    id: creationConfirmationInput
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    text: root.creationConfirmation
                                                    enabled: !root.wizardBusy && root.creationStage !== "complete"
                                                    color: root.palette.primaryText
                                                    selectionColor: root.palette.accent
                                                    selectedTextColor: root.palette.panelBackground
                                                    font.pixelSize: root.wizardControlFontSize
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    clip: true
                                                    onTextEdited: root.creationConfirmation = text
                                                }
                                            }

                                            Text {
                                                width: parent.width
                                                text: "Creation may download a release and write jail storage/configuration."
                                                color: root.palette.warning
                                                font.pixelSize: root.wizardCaptionFontSize
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep > 0 && root.creationStage !== "complete"
                                        width: parent.width
                                        height: 32
                                        radius: 6
                                        color: backWizardMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                        border.width: 1
                                        border.color: root.palette.panelBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: "Back"
                                            color: root.palette.secondaryText
                                            font.pixelSize: root.wizardBodyFontSize
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: backWizardMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !root.wizardBusy
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.previousWizardStep()
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep < 4
                                        width: parent.width
                                        height: 46
                                        radius: 7
                                        color: generatePreviewMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.accent, 0.18)
                                        border.width: 1
                                        border.color: root.palette.accent

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.wizardStep === 0 ? "Continue to Userland" : root.wizardStep === 1 ? "Continue to Network" : root.wizardStep === 2 ? "Continue to Config" : "Review Creation Plan"
                                            color: root.palette.primaryText
                                            font.pixelSize: root.wizardControlFontSize
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: generatePreviewMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: root.wizardCanContinue()
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.nextWizardStep()
                                        }
                                    }

                                    Rectangle {
                                        visible: root.wizardStep === 4
                                        width: parent.width
                                        height: 46
                                        radius: 7
                                        color: createJailMouse.enabled ? (createJailMouse.containsMouse ? root.palette.cardHover : Qt.alpha(root.palette.success, 0.18)) : root.palette.cardBackground
                                        border.width: 1
                                        border.color: createJailMouse.enabled ? root.palette.success : root.palette.panelBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: root.demoMode ? "Creation Disabled in Demo" : root.creationStage === "complete" ? "Jail Created" : root.creationRunning ? (root.creationStage === "bootstrapping" ? "Bootstrapping Release…" : "Creating Jail…") : root.creationStage === "failed" ? "Retry Setup" : "Create Jail"
                                            color: createJailMouse.enabled ? root.palette.success : root.palette.mutedText
                                            font.pixelSize: root.wizardControlFontSize
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: createJailMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: !root.demoMode && !root.wizardBusy && root.creationStage !== "complete" && root.previewPayload && root.previewPayload.ready && root.creationConfirmation === root.previewName
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: root.startGuidedCreation()
                                        }
                                    }

                                    Text {
                                        visible: root.wizardStep !== 2
                                        width: parent.width
                                        text: root.demoMode ? "Demo mode shows the full workflow but blocks mutations." : !root.blackshipInfo.compatible ? "Install the verified Blackship " + (root.blackshipInfo.minimum_version || "0.6.2") + " binary to create new service jails." : !root.storageReady() ? (root.storagePools().length > 0 ? "Select a pool to create the BSDRunner Blackship project and private network." : "Blackship is installed, but no ZFS pool was detected.") : "Blackship storage and private networking are ready" + (root.hostRelease.length > 0 ? " • Host " + root.hostRelease : "")
                                        color: !root.demoMode && root.tools.bastille && root.storageReady() && root.networkReady() ? root.palette.success : root.palette.warning
                                        font.pixelSize: root.wizardCaptionFontSize
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }

                            Rectangle {
                                width: parent.width - 334
                                height: parent.height
                                radius: 8
                                color: root.palette.panelBackground
                                border.width: 1
                                border.color: root.creationStage === "complete" ? root.palette.success : root.creationStage === "failed" || root.previewError.length > 0 ? root.palette.danger : root.previewPayload && root.previewPayload.ready === false ? root.palette.warning : root.palette.frameBorder

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10

                                    Text {
                                        width: parent.width
                                        text: root.wizardStep < 4 ? root.wizardSteps[root.wizardStep] + " explained" : root.creationStage === "complete" ? "Jail created" : root.creationStage === "failed" ? "Creation needs attention" : root.previewPayload ? root.previewPayload.message : "Checking creation plan…"
                                        color: root.creationStage === "complete" ? root.palette.success : root.creationStage === "failed" || root.previewError.length > 0 ? root.palette.danger : root.previewPayload && root.previewPayload.ready === false ? root.palette.warning : root.palette.accent
                                        font.pixelSize: root.wizardHeadingFontSize
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        width: parent.width
                                        height: parent.height - 34
                                        radius: 7
                                        color: root.palette.cardBackground
                                        border.width: 1
                                        border.color: root.palette.panelBorder

                                        Flickable {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            contentWidth: width
                                            contentHeight: Math.max(height, previewPlanText.contentHeight)
                                            clip: true

                                            TextEdit {
                                                id: previewPlanText
                                                width: parent.width
                                                height: Math.max(parent.height, contentHeight)
                                                text: root.wizardDetailText()
                                                readOnly: true
                                                selectByMouse: true
                                                wrapMode: TextEdit.Wrap
                                                textFormat: TextEdit.PlainText
                                                color: root.creationStage === "failed" || root.previewError.length > 0 ? root.palette.danger : root.palette.primaryText
                                                selectionColor: root.palette.accent
                                                selectedTextColor: root.palette.panelBackground
                                                font.family: "monospace"
                                                font.pixelSize: root.wizardPlanFontSize
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
