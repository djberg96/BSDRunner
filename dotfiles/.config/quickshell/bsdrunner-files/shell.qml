pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick

ShellRoot {
    id: root

    ThemeLoader {
        id: themeLoader
    }

    readonly property var palette: themeLoader.palette
    readonly property string homeDir: themeLoader.homeDir
    readonly property string backendScript: homeDir + "/.config/bsdrunner/scripts/bsdrunner-files-backend.sh"
    readonly property bool directoryPickerMode: Quickshell.env("BSDRUNNER_FILES_PICK_MODE") === "directory"
    readonly property string pickerResultPath: Quickshell.env("BSDRUNNER_FILES_PICK_RESULT") || ""
    readonly property string initialPath: Quickshell.env("BSDRUNNER_FILES_INITIAL_PATH") || homeDir
    property string currentPath: homeDir
    property string currentPathRef: homeDir
    property string parentPath: homeDir
    property string parentPathRef: homeDir
    property string pathInputText: homeDir
    property string filterText: ""
    property string statusMessage: "Loading files..."
    property string statusTone: "info"
    property bool loading: false
    property bool showHidden: false
    property var entries: []
    property var baseShortcuts: []
    property var discoveredShortcuts: []
    readonly property var shortcuts: discoveredShortcuts.length > 0 ? discoveredShortcuts : baseShortcuts
    property var recentPaths: []
    property string selectedPath: ""
    property string transferPath: ""
    property string transferName: ""
    property string transferMode: ""
    property string refreshActionMessage: ""
    property bool detailsOpen: false
    property string sortColumn: "name"
    property bool sortAscending: true
    property real nameColumnWidth: 260
    property real sizeColumnWidth: 118
    property real typeColumnWidth: 108
    property real modifiedColumnWidth: 132
    property var history: []
    property int historyIndex: -1
    property string queuedPath: ""
    property bool queuedHistory: true
    property string pendingSnapshotPath: ""
    property string snapshotStdoutText: ""
    property string snapshotStderrText: ""
    property int snapshotExitCode: 0
    property bool snapshotExited: false
    property bool snapshotStdoutFinished: false
    property bool snapshotStderrFinished: false
    property string pendingOpenPath: ""
    property string openStdoutText: ""
    property string openStderrText: ""
    property int openExitCode: 0
    property bool openExited: false
    property bool openStdoutFinished: false
    property bool openStderrFinished: false
    property bool actionDialogOpen: false
    property string actionDialogMode: ""
    property string actionDialogTitle: ""
    property string actionDialogMessage: ""
    property string actionDialogValue: ""
    property string actionDialogTargetPath: ""
    property string actionDialogTargetName: ""
    property bool gpgMenuOpen: false
    property bool gpgResultOpen: false
    property string gpgResultText: ""
    property string gpgResultTitle: "GPG Verification"
    property string pendingActionId: ""
    property string pendingActionArg1: ""
    property string pendingActionArg2: ""
    property string actionStdoutText: ""
    property string actionStderrText: ""
    property int actionExitCode: 0
    property bool actionExited: false
    property bool actionStdoutFinished: false
    property bool actionStderrFinished: false
    property bool runningAction: false
    property string pickerStdoutText: ""
    property string pickerStderrText: ""
    property int pickerExitCode: 0
    property bool pickerExited: false
    property bool pickerStdoutFinished: false
    property bool pickerStderrFinished: false
    property bool pickerRunning: false
    property bool contextMenuOpen: false
    property real contextMenuX: 0
    property real contextMenuY: 0
    property string contextMenuKind: ""
    property string contextMenuTargetPath: ""
    property string contextMenuTargetName: ""
    property string contextMenuTargetKind: ""
    readonly property var visibleEntries: filteredEntries()
    readonly property var breadcrumbs: breadcrumbEntries()
    readonly property var recentShortcuts: recentEntries()
    readonly property var placeShortcuts: shortcutEntriesWithoutTrash()
    readonly property var trashShortcut: shortcutEntry("Trash")
    readonly property bool inTrash: isTrashPath(currentPath)
    readonly property var contextMenuActions: buildContextMenuActions()
    readonly property int contextMenuWidth: 188
    readonly property int contextMenuHeight: 10 + (contextMenuKind === "item" ? 38 : 0) + (contextMenuActions.length * 34)

    function cleanPath(value) {
        var text = String(value || "").trim()
        if (text.length === 0)
            return currentPathRef || currentPath
        if (text.indexOf("@hex:") === 0)
            return text
        if (text === "~")
            return homeDir
        if (text.indexOf("~/") === 0)
            return homeDir + text.slice(1)
        if (text.charAt(0) === "/")
            return text
        if (currentPath === "/")
            return "/" + text
        return currentPath + "/" + text
    }

    function trashFilesPath() {
        return homeDir + "/.local/share/Trash/files"
    }

    function isTrashPath(path) {
        var text = String(path || "")
        var trashPath = trashFilesPath()
        return text === trashPath || text.indexOf(trashPath + "/") === 0
    }

    function shortcutEntry(label) {
        for (var i = 0; i < shortcuts.length; i += 1) {
            if (shortcuts[i].label === label)
                return shortcuts[i]
        }
        if (label === "Trash")
            return {"label": "Trash", "path": trashFilesPath()}
        return {"label": label, "path": homeDir}
    }

    function shortcutEntriesWithoutTrash() {
        var result = []
        var trashPath = trashFilesPath()
        for (var i = 0; i < shortcuts.length; i += 1) {
            if (shortcuts[i].label === "Trash" || shortcuts[i].path === trashPath)
                continue
            result.push(shortcuts[i])
        }
        return result
    }

    function destructiveActionId() {
        return inTrash ? "delete" : "trash"
    }

    function destructiveLabel() {
        return inTrash ? "Permanently Delete" : "Move to Trash"
    }

    function destructiveDialogTitle() {
        return inTrash ? "Permanently Delete" : "Move to Trash"
    }

    function destructiveDialogMessage(name) {
        return inTrash
            ? "Permanently delete " + name + "?"
            : "Move " + name + " to trash?"
    }

    function actionDialogIsConfirmation() {
        return actionDialogMode === "trash" || actionDialogMode === "delete" || actionDialogMode === "gpg-sign" || actionDialogMode === "gpg-verify"
    }

    function actionDialogIsDanger() {
        return actionDialogMode === "trash" || actionDialogMode === "delete"
    }

    function actionDialogHelpText() {
        if (actionDialogMode === "gpg-encrypt")
            return "Enter a recipient email, key ID, or fingerprint from your GPG keyring."
        if (actionDialogMode === "gpg-decrypt")
            return "The output is saved in this folder. Existing files are not overwritten."
        if (actionDialogMode === "gpg-sign")
            return "Creates a detached .sig file beside the original. GPG may ask for your passphrase."
        if (actionDialogMode === "gpg-verify")
            return "For a detached .sig or .asc, keep the original file beside the signature."
        if (actionDialogMode === "delete")
            return "This permanently deletes the item and cannot be undone."
        if (actionDialogMode === "trash")
            return "This moves the item to trash, not permanent deletion."
        return "Names cannot be empty or contain '/'."
    }

    function actionDialogConfirmText() {
        if (actionDialogMode.indexOf("gpg-") === 0)
            return actionDialogMode.slice(4).replace(/^./, function(c) { return c.toUpperCase() })
        if (actionDialogMode === "delete")
            return "Delete"
        if (actionDialogMode === "trash")
            return "Move"
        return "Apply"
    }

    function filteredEntries() {
        var query = filterText.trim().toLowerCase()
        var result = []

        for (var i = 0; i < entries.length; i += 1) {
            var entry = entries[i]
            if (!showHidden && entry.hidden)
                continue
            if (query.length > 0 && String(entry.name || "").toLowerCase().indexOf(query) === -1)
                continue
            result.push(entry)
        }

        result.sort(function(left, right) {
            return compareEntries(left, right)
        })
        return result
    }

    function entrySizeBytes(entry) {
        if (!entry || entry.kind === "directory")
            return -1
        if (entry.size_bytes !== undefined)
            return Number(entry.size_bytes) || 0

        var text = String(entry.size_label || "").trim()
        var match = /^([0-9]+(?:\.[0-9]+)?)\s*([KMGT]?i?B|B)?$/i.exec(text)
        if (!match)
            return 0

        var value = Number(match[1]) || 0
        var unit = String(match[2] || "B").toLowerCase()
        var multiplier = 1
        if (unit === "kib" || unit === "kb")
            multiplier = 1024
        else if (unit === "mib" || unit === "mb")
            multiplier = 1024 * 1024
        else if (unit === "gib" || unit === "gb")
            multiplier = 1024 * 1024 * 1024
        else if (unit === "tib" || unit === "tb")
            multiplier = 1024 * 1024 * 1024 * 1024
        return value * multiplier
    }

    function compareText(left, right) {
        var a = String(left || "").toLowerCase()
        var b = String(right || "").toLowerCase()
        if (a < b)
            return -1
        if (a > b)
            return 1
        return 0
    }

    function compareEntries(left, right) {
        var leftDir = left.kind === "directory"
        var rightDir = right.kind === "directory"
        if (leftDir !== rightDir)
            return leftDir ? -1 : 1

        var result = 0
        if (sortColumn === "size") {
            result = entrySizeBytes(left) - entrySizeBytes(right)
            if (result === 0)
                result = compareText(left.name, right.name)
        } else if (sortColumn === "type") {
            result = compareText(entryTypeLabel(left), entryTypeLabel(right))
            if (result === 0)
                result = compareText(left.name, right.name)
        } else if (sortColumn === "modified") {
            result = compareText(left.mtime_label, right.mtime_label)
            if (result === 0)
                result = compareText(left.name, right.name)
        } else {
            result = compareText(left.name, right.name)
        }

        return sortAscending ? result : -result
    }

    function sortBy(column) {
        if (sortColumn === column)
            sortAscending = !sortAscending
        else {
            sortColumn = column
            sortAscending = true
        }
    }

    function sortIndicator(column) {
        if (sortColumn !== column)
            return ""
        return sortAscending ? " ^" : " v"
    }

    function entryByPath(path) {
        for (var i = 0; i < visibleEntries.length; i += 1) {
            if (entryRef(visibleEntries[i]) === path)
                return visibleEntries[i]
        }

        return null
    }

    function entryRef(entry) {
        return entry ? (entry.path_token || entry.path || "") : ""
    }

    function entryDisplayName(entry) {
        return entry ? (entry.display_name || entry.name || "") : ""
    }

    function entryDisplayPath(entry) {
        return entry ? (entry.display_path || entry.path || "") : ""
    }

    function metaText(entry) {
        var parts = []
        if (entry.kind === "directory")
            parts.push("Folder")
        else
            parts.push(entry.size_label || "")
        if (entry.mtime_label && entry.mtime_label.length > 0)
            parts.push(entry.mtime_label)
        return parts.join("  ")
    }

    function entryTypeLabel(entry) {
        if (!entry)
            return "--"
        switch (entry.kind) {
        case "directory":
            return "Folder"
        case "symlink":
            return "Link"
        case "other":
            return "Object"
        default:
            return "File"
        }
    }

    function entrySizeLabel(entry) {
        if (!entry || entry.kind === "directory")
            return ""
        return entry.size_label || "--"
    }

    function entryModifiedLabel(entry) {
        if (!entry)
            return "--"
        return entry.mtime_label || "--"
    }

    function baseName(path) {
        var text = String(path || "")
        if (text === "/")
            return "/"
        var pieces = text.split("/")
        for (var i = pieces.length - 1; i >= 0; i -= 1) {
            if (pieces[i].length > 0)
                return pieces[i]
        }
        return text
    }

    function displayPath(path) {
        if (path === homeDir)
            return "Home"
        if (path.indexOf(homeDir + "/") === 0)
            return "~/" + path.slice(homeDir.length + 1)
        return path
    }

    function rememberPath(path) {
        if (!path || path.length === 0)
            return

        var next = [path]
        for (var i = 0; i < recentPaths.length && next.length < 8; i += 1) {
            if (recentPaths[i] !== path)
                next.push(recentPaths[i])
        }
        recentPaths = next
    }

    function recentEntries() {
        var result = []
        for (var i = 0; i < recentPaths.length; i += 1) {
            var path = recentPaths[i]
            if (path === currentPath)
                continue
            result.push({
                "label": displayPath(path),
                "path": path
            })
            if (result.length >= 5)
                break
        }
        return result
    }

    function breadcrumbEntries() {
        var path = currentPath || "/"
        var result = []

        if (path === "/")
            return [{"label": "/", "path": "/"}]

        if (path === homeDir || path.indexOf(homeDir + "/") === 0) {
            result.push({"label": "Home", "path": homeDir})
            var relative = path === homeDir ? "" : path.slice(homeDir.length + 1)
            var relativeParts = relative.length > 0 ? relative.split("/") : []
            var homeWalk = homeDir
            for (var h = 0; h < relativeParts.length; h += 1) {
                if (relativeParts[h].length === 0)
                    continue
                homeWalk += "/" + relativeParts[h]
                result.push({"label": relativeParts[h], "path": homeWalk})
            }
            return result
        }

        result.push({"label": "/", "path": "/"})
        var parts = path.split("/")
        var walk = ""
        for (var i = 0; i < parts.length; i += 1) {
            if (parts[i].length === 0)
                continue
            walk += "/" + parts[i]
            result.push({"label": parts[i], "path": walk})
        }
        return result
    }

    function pushHistory(path) {
        var next = []
        for (var i = 0; i <= historyIndex && i < history.length; i += 1)
            next.push(history[i])
        if (next.length === 0 || next[next.length - 1] !== path)
            next.push(path)
        history = next
        historyIndex = history.length - 1
    }

    function requestSnapshot(path, recordHistory) {
        var nextPath = cleanPath(path)
        if (snapshotProcess.running) {
            queuedPath = nextPath
            queuedHistory = recordHistory
            return
        }

        pendingSnapshotPath = nextPath
        selectedPath = ""
        detailsOpen = false
        loading = true
        statusTone = "info"
        statusMessage = "Loading folder..."
        snapshotStdoutText = ""
        snapshotStderrText = ""
        snapshotExitCode = 0
        snapshotExited = false
        snapshotStdoutFinished = false
        snapshotStderrFinished = false
        if (recordHistory)
            pushHistory(nextPath)
        snapshotProcess.running = true
    }

    function navigate(path) {
        requestSnapshot(path, true)
    }

    function refreshCurrent() {
        requestSnapshot(currentPathRef || currentPath, false)
    }

    function goHome() {
        navigate(homeDir)
    }

    function goUp() {
        navigate(parentPathRef || parentPath || "/")
    }

    function goBack() {
        if (historyIndex <= 0)
            return
        historyIndex -= 1
        requestSnapshot(history[historyIndex], false)
    }

    function goForward() {
        if (historyIndex >= history.length - 1)
            return
        historyIndex += 1
        requestSnapshot(history[historyIndex], false)
    }

    function activate(entry) {
        if (!entry)
            return
        selectedPath = entryRef(entry)
        if (entry.kind === "directory") {
            navigate(entryRef(entry))
            return
        }
        openFile(entryRef(entry))
    }

    function activateSelected() {
        if (selectedPath.length === 0 && visibleEntries.length > 0)
            selectedPath = entryRef(visibleEntries[0])
        activate(entryByPath(selectedPath))
    }

    function focusList() {
        entryList.forceActiveFocus()
    }

    function focusPathInput() {
        pathInput.forceActiveFocus()
        pathInput.selectAll()
    }

    function focusFilter() {
        filterInput.forceActiveFocus()
        filterInput.selectAll()
    }

    function clearFilter() {
        filterText = ""
        focusList()
    }

    function selectedEntry() {
        if (selectedPath.length === 0)
            return null
        return entryByPath(selectedPath)
    }

    function selectedKindLabel() {
        var entry = selectedEntry()
        return entry ? entryTypeLabel(entry) : "No Selection"
    }

    function selectedSizeLabel() {
        var entry = selectedEntry()
        if (!entry)
            return "--"
        return entry.kind === "directory" ? "--" : entrySizeLabel(entry)
    }

    function selectedPermissionLabel() {
        var entry = selectedEntry()
        if (!entry)
            return "--"

        var parts = []
        if (entry.readable)
            parts.push("Read")
        if (entry.writable)
            parts.push("Write")
        if (entry.executable)
            parts.push("Execute")
        return parts.length > 0 ? parts.join(" / ") : "No access"
    }

    function detailsValue(key) {
        var entry = selectedEntry()
        if (!entry)
            return "--"

        switch (key) {
        case "type":
            return selectedKindLabel()
        case "size":
            return selectedSizeLabel()
        case "modified":
            return entry.mtime_label || "--"
        case "permissions":
            return selectedPermissionLabel()
        case "hidden":
            return entry.hidden ? "Yes" : "No"
        default:
            return "--"
        }
    }

    function detailsRows() {
        var entry = selectedEntry()
        var rows = [
            {"label": "Type", "key": "type"}
        ]

        if (!entry || entry.kind !== "directory")
            rows.push({"label": "Size", "key": "size"})

        rows.push({"label": "Modified", "key": "modified"})
        rows.push({"label": "Access", "key": "permissions"})
        rows.push({"label": "Hidden", "key": "hidden"})
        return rows
    }

    function actionButtonEnabled(action) {
        if (runningAction || loading)
            return false
        if (action === "rename" || action === "trash" || action === "delete" || action.indexOf("gpg-") === 0)
            return selectedEntry() !== null
        return true
    }

    function openActionDialog(mode) {
        if (contextMenuOpen)
            closeContextMenu()
        if (!actionButtonEnabled(mode))
            return

        var entry = selectedEntry()
        actionDialogMode = mode
        actionDialogValue = ""
        actionDialogTargetPath = entry ? entryRef(entry) : ""
        actionDialogTargetName = entry ? entryDisplayName(entry) : ""

        switch (mode) {
        case "mkdir":
            actionDialogTitle = "New Folder"
            actionDialogMessage = "Create a folder in " + displayPath(currentPath)
            actionDialogValue = "New Folder"
            break
        case "rename":
            actionDialogTitle = "Rename"
            actionDialogMessage = "Rename " + actionDialogTargetName
            // Display labels escape non-ASCII bytes and backslashes; they are not filenames.
            actionDialogValue = actionDialogTargetName.indexOf("\\x") >= 0 ? "" : actionDialogTargetName
            break
        case "trash":
            actionDialogTitle = destructiveDialogTitle()
            actionDialogMessage = destructiveDialogMessage(actionDialogTargetName)
            break
        case "delete":
            actionDialogTitle = destructiveDialogTitle()
            actionDialogMessage = destructiveDialogMessage(actionDialogTargetName)
            break
        case "gpg-encrypt":
            actionDialogTitle = "GPG Encrypt"
            actionDialogMessage = "Encrypt " + actionDialogTargetName + " for a recipient."
            break
        case "gpg-decrypt":
            actionDialogTitle = "GPG Decrypt"
            actionDialogMessage = "Choose an output name for " + actionDialogTargetName
            if (actionDialogTargetName.indexOf("\\x") < 0) {
                actionDialogValue = actionDialogTargetName.replace(/\.(gpg|pgp|asc)$/i, "")
                if (actionDialogValue === actionDialogTargetName)
                    actionDialogValue += ".decrypted"
            }
            break
        case "gpg-sign":
            actionDialogTitle = "GPG Sign"
            actionDialogMessage = "Sign " + actionDialogTargetName + " with your default signing key?"
            break
        case "gpg-verify":
            actionDialogTitle = "GPG Verify"
            actionDialogMessage = "Verify the signature in " + actionDialogTargetName + "?"
            break
        default:
            return
        }

        actionDialogOpen = true
        actionDialogTimer.restart()
    }

    function closeActionDialog() {
        actionDialogOpen = false
        actionDialogMode = ""
        actionDialogValue = ""
        actionDialogTargetPath = ""
        actionDialogTargetName = ""
        focusList()
    }

    function runDialogAction() {
        if (!actionDialogOpen || runningAction)
            return

        switch (actionDialogMode) {
        case "mkdir":
            runBackendAction("mkdir", currentPathRef || currentPath, actionDialogValue)
            break
        case "rename":
            runBackendAction("rename", actionDialogTargetPath, actionDialogValue)
            break
        case "trash":
            runBackendAction("trash", actionDialogTargetPath, "")
            break
        case "delete":
            runBackendAction("delete", actionDialogTargetPath, "")
            break
        case "gpg-encrypt":
        case "gpg-decrypt":
        case "gpg-sign":
        case "gpg-verify":
            runBackendAction(actionDialogMode, actionDialogTargetPath, actionDialogValue)
            break
        }

        actionDialogOpen = false
    }

    function openTerminalHere() {
        if (runningAction)
            return
        var entry = selectedEntry()
        var path = currentPath
        if (entry && entry.kind === "directory")
            path = entryRef(entry)
        runBackendAction("terminal", path, "")
    }

    function copySelectedPath() {
        if (runningAction)
            return
        var entry = selectedEntry()
        if (!entry)
            return
        runBackendAction("copy-path", entryRef(entry), "")
    }

    function stageTransfer(mode) {
        var entry = selectedEntry()
        if (!entry || runningAction || loading)
            return
        transferPath = entryRef(entry)
        transferName = entryDisplayName(entry)
        transferMode = mode
        statusTone = "info"
        statusMessage = (mode === "copy" ? "Ready to copy " : "Ready to move ") + transferName + ". Open a destination and choose Paste."
    }

    function pasteTransfer(destination) {
        if (!transferPath || runningAction || loading)
            return
        runBackendAction(transferMode, transferPath, destination || currentPathRef || currentPath)
    }

    function buildContextMenuActions() {
        if (!contextMenuOpen)
            return []

        if (contextMenuKind === "background") {
            var backgroundActions = [
                {"label": "New Folder", "action": "mkdir", "tone": "normal"},
                {"label": "Add Current to Places", "action": "add-place", "tone": "normal"},
                {"label": "Open Terminal Here", "action": "terminal-current", "tone": "normal"},
                {"label": "Refresh", "action": "refresh", "tone": "normal"}
            ]
            if (transferPath.length > 0)
                backgroundActions.unshift({"label": "Paste Here", "action": "paste-current", "tone": "normal"})
            return backgroundActions
        }

        var actions = [
            {"label": contextMenuTargetKind === "directory" ? "Open Folder" : "Open", "action": "open", "tone": "normal"},
            {"label": "Copy", "action": "copy", "tone": "normal"},
            {"label": "Cut", "action": "cut", "tone": "normal"},
            {"label": "Rename", "action": "rename", "tone": "normal"},
            {"label": "Copy Path", "action": "copy-path", "tone": "normal"},
            {"label": "Show Details", "action": "show-details", "tone": "normal"}
        ]

        if (contextMenuTargetKind === "directory") {
            if (transferPath.length > 0)
                actions.push({"label": "Paste into Folder", "action": "paste-target", "tone": "normal"})
            actions.push({"label": "Add to Places", "action": "add-place", "tone": "normal"})
            actions.push({"label": "Open Terminal Here", "action": "terminal-target", "tone": "normal"})
        }

        if (contextMenuTargetKind === "file" || contextMenuTargetKind === "symlink")
            actions.push({"label": "GPG  ›", "action": "gpg-menu", "tone": "normal"})

        actions.push({"label": destructiveLabel(), "action": destructiveActionId(), "tone": "danger"})
        return actions
    }

    function contextMenuActionCount(kind, targetKind) {
        if (kind === "background")
            return transferPath.length > 0 ? 5 : 4
        return (targetKind === "directory" ? 9 : 7) + (targetKind === "directory" && transferPath.length > 0 ? 1 : 0) + (targetKind === "file" || targetKind === "symlink" ? 1 : 0)
    }

    function contextMenuHeightFor(kind, targetKind) {
        return 10 + (kind === "item" ? 38 : 0) + (contextMenuActionCount(kind, targetKind) * 34)
    }

    function openContextMenu(kind, x, y, entry) {
        closeActionDialog()
        contextMenuKind = kind

        if (entry) {
            selectedPath = entryRef(entry)
            contextMenuTargetPath = entryRef(entry)
            contextMenuTargetName = entryDisplayName(entry)
            contextMenuTargetKind = entry.kind
        } else {
            contextMenuTargetPath = currentPathRef || currentPath
            contextMenuTargetName = baseName(currentPath)
            contextMenuTargetKind = "directory"
        }

        var menuHeight = contextMenuHeightFor(contextMenuKind, contextMenuTargetKind)
        contextMenuX = Math.max(8, Math.min(x, window.width - contextMenuWidth - 8))
        contextMenuY = Math.max(8, Math.min(y, window.height - menuHeight - 8))
        contextMenuOpen = true
    }

    function closeContextMenu() {
        contextMenuOpen = false
        gpgMenuOpen = false
        contextMenuKind = ""
        contextMenuTargetPath = ""
        contextMenuTargetName = ""
        contextMenuTargetKind = ""
    }

    function runContextMenuAction(actionId) {
        if (actionId === "gpg-menu") {
            gpgMenuOpen = !gpgMenuOpen
            return
        }
        var targetPath = contextMenuTargetPath
        var targetEntry = entryByPath(targetPath)
        closeContextMenu()

        switch (actionId) {
        case "open":
            if (targetEntry)
                activate(targetEntry)
            break
        case "rename":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                openActionDialog("rename")
            }
            break
        case "gpg-encrypt":
        case "gpg-decrypt":
        case "gpg-sign":
        case "gpg-verify":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                openActionDialog(actionId)
            }
            break
        case "copy":
        case "cut":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                stageTransfer(actionId === "copy" ? "copy" : "move")
            }
            break
        case "paste-current":
            pasteTransfer(currentPathRef || currentPath)
            break
        case "paste-target":
            if (targetEntry && targetEntry.kind === "directory")
                pasteTransfer(entryRef(targetEntry))
            break
        case "trash":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                openActionDialog("trash")
            }
            break
        case "delete":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                openActionDialog("delete")
            }
            break
        case "copy-path":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                copySelectedPath()
            }
            break
        case "show-details":
            if (targetEntry) {
                selectedPath = entryRef(targetEntry)
                detailsOpen = true
                focusList()
            }
            break
        case "add-place":
            runBackendAction("add-place", targetPath, "")
            break
        case "terminal-target":
            runBackendAction("terminal", targetPath, "")
            break
        case "terminal-current":
            runBackendAction("terminal", currentPath, "")
            break
        case "mkdir":
            openActionDialog("mkdir")
            break
        case "refresh":
            refreshCurrent()
            break
        }
    }

    function runBackendAction(actionId, arg1, arg2) {
        if (actionProcess.running)
            return

        pendingActionId = actionId
        pendingActionArg1 = arg1 || ""
        pendingActionArg2 = arg2 || ""
        runningAction = true
        statusTone = "info"
        statusMessage = "Running " + actionId + "..."
        actionStdoutText = ""
        actionStderrText = ""
        actionExitCode = 0
        actionExited = false
        actionStdoutFinished = false
        actionStderrFinished = false
        actionProcess.running = true
    }

    function selectOffset(delta) {
        if (visibleEntries.length === 0)
            return

        var index = 0
        for (var i = 0; i < visibleEntries.length; i += 1) {
            if (entryRef(visibleEntries[i]) === selectedPath) {
                index = i
                break
            }
        }

        index = Math.max(0, Math.min(visibleEntries.length - 1, index + delta))
        selectedPath = entryRef(visibleEntries[index])
        entryList.positionViewAtIndex(index, ListView.Contain)
    }

    function openFile(path) {
        if (openProcess.running)
            return
        pendingOpenPath = path
        statusTone = "info"
        statusMessage = "Opening file..."
        openStdoutText = ""
        openStderrText = ""
        openExitCode = 0
        openExited = false
        openStdoutFinished = false
        openStderrFinished = false
        openProcess.running = true
    }

    function maybeFinalizeSnapshot() {
        if (!snapshotExited || !snapshotStdoutFinished || !snapshotStderrFinished)
            return
        applySnapshot(snapshotStdoutText, snapshotExitCode, snapshotStderrText)
    }

    function applySnapshot(text, exitCode, stderrText) {
        var payload = null

        try {
            payload = JSON.parse(text || "{}")
        } catch (error) {
            payload = null
        }

        loading = false
        if (exitCode !== 0 || !payload || !payload.ok) {
            statusTone = "error"
            statusMessage = payload && payload.message
                ? payload.message
                : (stderrText && stderrText.trim().length > 0 ? stderrText.trim() : "Unable to load directory.")
        } else {
            currentPath = payload.path || currentPath
            currentPathRef = payload.path_token || currentPath
            parentPath = payload.parent || currentPath
            parentPathRef = payload.parent_token || parentPath
            pathInputText = currentPath
            entries = payload.entries || []
            baseShortcuts = payload.shortcuts || []
            if (!shortcutProcess.running)
                shortcutProcess.running = true
            rememberPath(currentPath)
            statusTone = refreshActionMessage.length > 0 ? "success" : "info"
            statusMessage = refreshActionMessage || payload.message || "Loaded " + currentPath
            refreshActionMessage = ""
        }

        if (queuedPath.length > 0) {
            var nextPath = queuedPath
            var nextHistory = queuedHistory
            queuedPath = ""
            requestSnapshot(nextPath, nextHistory)
        }
    }

    function maybeFinalizeOpen() {
        if (!openExited || !openStdoutFinished || !openStderrFinished)
            return
        applyOpen(openStdoutText, openExitCode, openStderrText)
    }

    function applyOpen(text, exitCode, stderrText) {
        var payload = null

        try {
            payload = JSON.parse(text || "{}")
        } catch (error) {
            payload = null
        }

        if (exitCode === 0 && payload && payload.ok) {
            statusTone = "info"
            statusMessage = payload.message || "Opened file."
        } else {
            statusTone = "error"
            statusMessage = payload && payload.message
                ? payload.message
                : (stderrText && stderrText.trim().length > 0 ? stderrText.trim() : "Unable to open file.")
        }
    }

    function maybeFinalizeAction() {
        if (!actionExited || !actionStdoutFinished || !actionStderrFinished)
            return
        applyAction(actionStdoutText, actionExitCode, actionStderrText)
    }

    function applyAction(text, exitCode, stderrText) {
        var payload = null

        try {
            payload = JSON.parse(text || "{}")
        } catch (error) {
            payload = null
        }

        runningAction = false
        if (pendingActionId === "gpg-verify" || (pendingActionId.indexOf("gpg-") === 0 && (exitCode !== 0 || !payload || !payload.ok))) {
            gpgResultTitle = pendingActionId === "gpg-verify" ? "GPG Verification" : "GPG Action Failed"
            gpgResultText = payload && payload.message ? payload.message : (stderrText || "Unable to verify signature.")
            gpgResultOpen = true
        }
        if (exitCode === 0 && payload && payload.ok) {
            statusTone = "success"
            statusMessage = payload.message || "Action completed."
            if (pendingActionId === "move") {
                transferPath = ""
                transferName = ""
                transferMode = ""
            }
            if (pendingActionId !== "terminal") {
                refreshActionMessage = statusMessage
                refreshCurrent()
            }
        } else {
            statusTone = "error"
            statusMessage = payload && payload.message
                ? payload.message
                : (stderrText && stderrText.trim().length > 0 ? stderrText.trim() : "Action failed.")
        }

        pendingActionId = ""
        pendingActionArg1 = ""
        pendingActionArg2 = ""
    }

    function chooseCurrentDirectory() {
        if (!directoryPickerMode || pickerRunning || loading || pickerResultPath.length === 0)
            return
        pickerStdoutText = ""
        pickerStderrText = ""
        pickerExitCode = 0
        pickerExited = false
        pickerStdoutFinished = false
        pickerStderrFinished = false
        pickerRunning = true
        statusTone = "info"
        statusMessage = "Selecting " + currentPath
        pickerProcess.running = true
    }

    function maybeFinalizePicker() {
        if (!pickerExited || !pickerStdoutFinished || !pickerStderrFinished)
            return

        var payload = null
        try {
            payload = JSON.parse(pickerStdoutText || "{}")
        } catch (error) {
            payload = null
        }

        pickerRunning = false
        if (pickerExitCode === 0 && payload && payload.ok) {
            Qt.quit()
            return
        }
        statusTone = "error"
        statusMessage = payload && payload.message
            ? payload.message
            : (pickerStderrText.trim().length > 0 ? pickerStderrText.trim() : "Unable to select this folder.")
    }

    function statusColor() {
        if (statusTone === "error")
            return palette.danger
        if (statusTone === "success")
            return palette.success
        return palette.mutedText
    }

    function countLabel() {
        var total = visibleEntries.length
        var suffix = total === 1 ? "entry" : "entries"
        return total + " " + suffix
    }

    onVisibleEntriesChanged: {
        if (visibleEntries.length === 0) {
            selectedPath = ""
            detailsOpen = false
            return
        }
        if (!entryByPath(selectedPath)) {
            selectedPath = entryRef(visibleEntries[0])
            detailsOpen = false
        }
    }

    Component.onCompleted: {
        currentPath = initialPath
        currentPathRef = initialPath
        pathInputText = initialPath
        history = [initialPath]
        historyIndex = 0
        requestSnapshot(initialPath, false)
    }

    Timer {
        id: actionDialogTimer

        interval: 20
        repeat: false
        onTriggered: {
            if (root.actionDialogOpen && !root.actionDialogIsConfirmation()) {
                actionInput.forceActiveFocus()
                actionInput.selectAll()
            } else if (root.actionDialogOpen) {
                confirmButton.forceActiveFocus()
            }
        }
    }

    Process {
        id: snapshotProcess

        property var controller: root

        command: [
            "sh",
            root.backendScript,
            "snapshot",
            root.pendingSnapshotPath
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                snapshotProcess.controller.snapshotStdoutText = this.text
                snapshotProcess.controller.snapshotStdoutFinished = true
                snapshotProcess.controller.maybeFinalizeSnapshot()
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                snapshotProcess.controller.snapshotStderrText = this.text
                snapshotProcess.controller.snapshotStderrFinished = true
                snapshotProcess.controller.maybeFinalizeSnapshot()
            }
        }

        onExited: function(exitCode, exitStatus) {
            snapshotProcess.controller.snapshotExitCode = exitCode
            snapshotProcess.controller.snapshotExited = true
            snapshotProcess.controller.maybeFinalizeSnapshot()
        }
    }

    Process {
        id: shortcutProcess

        command: ["sh", root.backendScript, "shortcuts"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var payload = JSON.parse(this.text || "{}")
                    if (payload.ok && Array.isArray(payload.shortcuts))
                        root.discoveredShortcuts = payload.shortcuts
                } catch (error) {
                    // Keep the default and last successfully discovered shortcuts.
                }
            }
        }
    }

    Process {
        id: openProcess

        property var controller: root

        command: [
            "sh",
            root.backendScript,
            "open",
            root.pendingOpenPath
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                openProcess.controller.openStdoutText = this.text
                openProcess.controller.openStdoutFinished = true
                openProcess.controller.maybeFinalizeOpen()
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                openProcess.controller.openStderrText = this.text
                openProcess.controller.openStderrFinished = true
                openProcess.controller.maybeFinalizeOpen()
            }
        }

        onExited: function(exitCode, exitStatus) {
            openProcess.controller.openExitCode = exitCode
            openProcess.controller.openExited = true
            openProcess.controller.maybeFinalizeOpen()
        }
    }

    Process {
        id: actionProcess

        property var controller: root

        command: [
            "sh",
            root.backendScript,
            root.pendingActionId,
            root.pendingActionArg1,
            root.pendingActionArg2
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                actionProcess.controller.actionStdoutText = this.text
                actionProcess.controller.actionStdoutFinished = true
                actionProcess.controller.maybeFinalizeAction()
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                actionProcess.controller.actionStderrText = this.text
                actionProcess.controller.actionStderrFinished = true
                actionProcess.controller.maybeFinalizeAction()
            }
        }

        onExited: function(exitCode, exitStatus) {
            actionProcess.controller.actionExitCode = exitCode
            actionProcess.controller.actionExited = true
            actionProcess.controller.maybeFinalizeAction()
        }
    }

    Process {
        id: pickerProcess

        property var controller: root

        command: [
            "sh",
            root.backendScript,
            "select-directory",
            root.pickerResultPath,
            root.currentPathRef
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                pickerProcess.controller.pickerStdoutText = this.text
                pickerProcess.controller.pickerStdoutFinished = true
                pickerProcess.controller.maybeFinalizePicker()
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                pickerProcess.controller.pickerStderrText = this.text
                pickerProcess.controller.pickerStderrFinished = true
                pickerProcess.controller.maybeFinalizePicker()
            }
        }

        onExited: function(exitCode, exitStatus) {
            pickerProcess.controller.pickerExitCode = exitCode
            pickerProcess.controller.pickerExited = true
            pickerProcess.controller.maybeFinalizePicker()
        }
    }

    Connections {
        target: Quickshell

        function onLastWindowClosed() {
            Qt.quit()
        }
    }

    FloatingWindow {
        id: window

        visible: true
        title: root.directoryPickerMode ? "Choose a Source Folder" : "BSDRunner Files"
        minimumSize: Qt.size(980, 620)
        maximumSize: Qt.size(980, 620)
        color: "transparent"

        Rectangle {
            id: contentRoot

            anchors.fill: parent
            color: root.palette.panelBackground

            Row {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 14

                Rectangle {
                    id: leftRail

                    width: 184
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    radius: 8
                    color: root.palette.cardBackground
                    border.width: 1
                    border.color: root.palette.panelBorder

                    Column {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 12

                        Text {
                            width: parent.width
                            text: root.directoryPickerMode ? "Choose folder" : "Files"
                            color: root.palette.primaryText
                            font.pixelSize: 28
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Flickable {
                            width: parent.width
                            height: parent.height - 84
                            clip: true
                            contentHeight: railContent.height
                            boundsBehavior: Flickable.StopAtBounds

                            Column {
                                id: railContent

                                width: parent.width
                                spacing: 10

                                Text {
                                    width: parent.width
                                    text: "Places"
                                    color: root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Column {
                                    width: parent.width
                                    spacing: 5

                                    Repeater {
                                        model: root.placeShortcuts

                                        delegate: Rectangle {
                                            id: shortcutRow

                                            required property var modelData

                                            width: parent.width
                                            height: 30
                                            radius: 6
                                            color: shortcutMouse.containsMouse || root.currentPath === modelData.path
                                                ? root.palette.cardHover
                                                : "transparent"
                                            border.width: root.currentPath === modelData.path ? 1 : 0
                                            border.color: root.palette.accent

                                            Text {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                text: shortcutRow.modelData.label
                                                color: root.currentPath === shortcutRow.modelData.path
                                                    ? root.palette.accentStrong
                                                    : root.palette.secondaryText
                                                font.pixelSize: 12
                                                font.bold: root.currentPath === shortcutRow.modelData.path
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: shortcutMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.navigate(shortcutRow.modelData.path)
                                            }
                                        }
                                    }
                                }

                                Text {
                                    width: parent.width
                                    visible: root.recentShortcuts.length > 0
                                    text: "Recent"
                                    color: root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Column {
                                    width: parent.width
                                    visible: root.recentShortcuts.length > 0
                                    spacing: 5

                                    Repeater {
                                        model: root.recentShortcuts

                                        delegate: Rectangle {
                                            id: recentRow

                                            required property var modelData

                                            width: parent.width
                                            height: 30
                                            radius: 6
                                            color: recentMouse.containsMouse ? root.palette.cardHover : "transparent"
                                            border.width: 0
                                            border.color: root.palette.frameBorder

                                            Text {
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                text: recentRow.modelData.label
                                                color: root.palette.secondaryText
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: recentMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.navigate(recentRow.modelData.path)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: trashShortcutRow

                            width: parent.width
                            height: 30
                            radius: 6
                            color: trashShortcutMouse.containsMouse || root.currentPath === root.trashShortcut.path
                                ? root.palette.cardHover
                                : "transparent"
                            border.width: root.currentPath === root.trashShortcut.path ? 1 : 0
                            border.color: root.palette.accent

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: root.trashShortcut.label
                                color: root.currentPath === root.trashShortcut.path
                                    ? root.palette.accentStrong
                                    : root.palette.secondaryText
                                font.pixelSize: 12
                                font.bold: root.currentPath === root.trashShortcut.path
                                elide: Text.ElideRight
                            }

                            MouseArea {
                                id: trashShortcutMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.navigate(root.trashShortcut.path)
                            }
                        }
                    }
                }

                Column {
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width - leftRail.width - parent.spacing
                    spacing: 10

                    Row {
                        width: parent.width
                        height: 34
                        spacing: 8

                        Repeater {
                            model: [
                                {
                                    "label": "<",
                                    "enabled": root.historyIndex > 0,
                                    "action": "back"
                                },
                                {
                                    "label": ">",
                                    "enabled": root.historyIndex < root.history.length - 1,
                                    "action": "forward"
                                },
                                {
                                    "label": "^",
                                    "enabled": root.currentPath !== "/",
                                    "action": "up"
                                },
                                {
                                    "label": "Home",
                                    "enabled": root.currentPath !== root.homeDir,
                                    "action": "home"
                                },
                                {
                                    "label": "Refresh",
                                    "enabled": !root.loading,
                                    "action": "refresh"
                                }
                            ]

                            delegate: Rectangle {
                                id: navButton

                                required property var modelData

                                width: modelData.label.length > 1 ? 70 : 34
                                height: parent.height
                                radius: 6
                                color: navMouse.containsMouse && modelData.enabled
                                    ? root.palette.cardHover
                                    : root.palette.cardBackground
                                opacity: modelData.enabled ? 1.0 : 0.45
                                border.width: 1
                                border.color: navMouse.containsMouse && modelData.enabled
                                    ? root.palette.accent
                                    : root.palette.frameBorder

                                Text {
                                    anchors.centerIn: parent
                                    text: navButton.modelData.label
                                    color: root.palette.primaryText
                                    font.pixelSize: navButton.modelData.label.length > 1 ? 11 : 15
                                    font.bold: true
                                }

                                MouseArea {
                                    id: navMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: navButton.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                    onClicked: {
                                        if (!navButton.modelData.enabled)
                                            return
                                        switch (navButton.modelData.action) {
                                        case "back":
                                            root.goBack()
                                            break
                                        case "forward":
                                            root.goForward()
                                            break
                                        case "up":
                                            root.goUp()
                                            break
                                        case "home":
                                            root.goHome()
                                            break
                                        case "refresh":
                                            root.refreshCurrent()
                                            break
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: Math.max(220, parent.width - 324)
                            height: parent.height
                            radius: 6
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: pathInput.activeFocus ? root.palette.accent : root.palette.frameBorder

                            TextInput {
                                id: pathInput

                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: root.pathInputText
                                color: root.palette.primaryText
                                selectionColor: Qt.alpha(root.palette.accent, 0.35)
                                selectedTextColor: root.palette.accentStrong
                                font.pixelSize: 13
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                onTextEdited: root.pathInputText = text
                                onAccepted: root.navigate(text)
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Escape) {
                                        text = root.currentPath
                                        root.pathInputText = root.currentPath
                                        root.focusList()
                                        event.accepted = true
                                    } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                                        root.focusFilter()
                                        event.accepted = true
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: 34
                            height: parent.height
                            radius: 6
                            color: closeMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                            border.width: 1
                            border.color: closeMouse.containsMouse ? root.palette.danger : root.palette.frameBorder

                            Text {
                                anchors.centerIn: parent
                                text: "X"
                                color: root.palette.secondaryText
                                font.pixelSize: 11
                                font.bold: true
                            }

                            MouseArea {
                                id: closeMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Qt.quit()
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 30
                        radius: 6
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.palette.frameBorder
                        clip: true

                        Flickable {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            contentWidth: breadcrumbRow.width
                            contentHeight: height
                            flickableDirection: Flickable.HorizontalFlick
                            boundsBehavior: Flickable.StopAtBounds

                            Row {
                                id: breadcrumbRow

                                height: parent.height
                                spacing: 4

                                Repeater {
                                    model: root.breadcrumbs

                                    delegate: Row {
                                        id: crumbWrap

                                        required property var modelData
                                        required property int index

                                        height: breadcrumbRow.height
                                        spacing: 4

                                        Rectangle {
                                            width: Math.min(170, Math.max(34, crumbText.implicitWidth + 20))
                                            height: 24
                                            anchors.verticalCenter: parent.verticalCenter
                                            radius: 6
                                            color: crumbMouse.containsMouse || root.currentPath === crumbWrap.modelData.path
                                                ? root.palette.cardHover
                                                : "transparent"
                                            border.width: root.currentPath === crumbWrap.modelData.path ? 1 : 0
                                            border.color: root.palette.accent

                                            Text {
                                                id: crumbText

                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.leftMargin: 8
                                                anchors.rightMargin: 8
                                                text: crumbWrap.modelData.label
                                                color: root.currentPath === crumbWrap.modelData.path
                                                    ? root.palette.accentStrong
                                                    : root.palette.secondaryText
                                                font.pixelSize: 11
                                                font.bold: root.currentPath === crumbWrap.modelData.path
                                                horizontalAlignment: Text.AlignHCenter
                                                elide: Text.ElideMiddle
                                            }

                                            MouseArea {
                                                id: crumbMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.navigate(crumbWrap.modelData.path)
                                            }
                                        }

                                        Text {
                                            height: parent.height
                                            visible: crumbWrap.index < root.breadcrumbs.length - 1
                                            text: "/"
                                            color: root.palette.mutedText
                                            font.pixelSize: 11
                                            verticalAlignment: Text.AlignVCenter
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        height: 34
                        spacing: 8

                        Rectangle {
                            width: parent.width - hiddenToggle.width - newFolderButton.width - (parent.spacing * 2)
                            height: parent.height
                            radius: 6
                            color: root.palette.cardBackground
                            border.width: 1
                            border.color: filterInput.activeFocus ? root.palette.accent : root.palette.frameBorder

                            TextInput {
                                id: filterInput

                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: root.filterText
                                color: root.palette.primaryText
                                selectionColor: Qt.alpha(root.palette.accent, 0.35)
                                selectedTextColor: root.palette.accentStrong
                                font.pixelSize: 13
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                onTextEdited: root.filterText = text
                                onAccepted: root.focusList()
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Escape) {
                                        root.clearFilter()
                                        event.accepted = true
                                    } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_L) {
                                        root.focusPathInput()
                                        event.accepted = true
                                    }
                                }
                            }

                            Text {
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 10
                                visible: filterInput.text.length === 0 && !filterInput.activeFocus
                                text: "Filter"
                                color: root.palette.mutedText
                                font.pixelSize: 13
                            }
                        }

                        Rectangle {
                            id: newFolderButton

                            width: 112
                            height: parent.height
                            radius: 6
                            color: newFolderMouse.containsMouse && root.actionButtonEnabled("mkdir")
                                ? root.palette.cardHover
                                : root.palette.cardBackground
                            opacity: root.actionButtonEnabled("mkdir") ? 1.0 : 0.45
                            border.width: 1
                            border.color: newFolderMouse.containsMouse && root.actionButtonEnabled("mkdir")
                                ? root.palette.accent
                                : root.palette.frameBorder

                            Text {
                                anchors.centerIn: parent
                                text: "New Folder"
                                color: root.palette.secondaryText
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: newFolderMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: root.actionButtonEnabled("mkdir") ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: {
                                    if (root.actionButtonEnabled("mkdir"))
                                        root.openActionDialog("mkdir")
                                }
                            }
                        }

                        Rectangle {
                            id: hiddenToggle

                            width: 104
                            height: parent.height
                            radius: 6
                            color: hiddenMouse.containsMouse || root.showHidden
                                ? root.palette.cardHover
                                : root.palette.cardBackground
                            border.width: 1
                            border.color: root.showHidden ? root.palette.accent : root.palette.frameBorder

                            Text {
                                anchors.centerIn: parent
                                text: root.showHidden ? "Hide Hidden" : "Show Hidden"
                                color: root.showHidden ? root.palette.accentStrong : root.palette.secondaryText
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: hiddenMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.showHidden = !root.showHidden
                            }
                        }
                    }

                    Rectangle {
                        id: listPanel

                        width: parent.width
                        height: parent.height - 34 - 30 - 34 - 34 - (parent.spacing * 4)
                        radius: 8
                        color: root.palette.cardBackground
                        border.width: 1
                        border.color: root.palette.panelBorder
                        clip: true

                        Rectangle {
                            id: entryHeader

                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.topMargin: 8
                            anchors.leftMargin: 8
                            anchors.rightMargin: root.detailsOpen && root.selectedEntry() ? 244 : 8
                            height: 28
                            radius: 6
                            color: root.palette.panelBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            readonly property real columnSpacing: 10
                            readonly property real horizontalPadding: 18
                            readonly property real availableColumnWidth: Math.max(340, width - horizontalPadding - (columnSpacing * 3))
                            readonly property real actualModifiedColumnWidth: Math.max(104, Math.min(root.modifiedColumnWidth, Math.max(104, availableColumnWidth - 300)))
                            readonly property real actualTypeColumnWidth: Math.max(64, Math.min(root.typeColumnWidth, Math.max(64, availableColumnWidth - actualModifiedColumnWidth - 210)))
                            readonly property real actualSizeColumnWidth: Math.max(76, Math.min(root.sizeColumnWidth, Math.max(76, availableColumnWidth - actualModifiedColumnWidth - actualTypeColumnWidth - 120)))
                            readonly property real actualNameColumnWidth: Math.max(80, Math.min(root.nameColumnWidth, Math.max(80, availableColumnWidth - actualSizeColumnWidth - actualTypeColumnWidth - actualModifiedColumnWidth)))

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 8
                                anchors.rightMargin: 10
                                spacing: entryHeader.columnSpacing

                                Text {
                                    width: entryHeader.actualNameColumnWidth
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Name" + root.sortIndicator("name")
                                    color: root.sortColumn === "name" ? root.palette.accentStrong : root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    elide: Text.ElideRight

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.sortBy("name")
                                    }
                                }

                                Text {
                                    width: entryHeader.actualSizeColumnWidth
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Size" + root.sortIndicator("size")
                                    color: root.sortColumn === "size" ? root.palette.accentStrong : root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.sortBy("size")
                                    }
                                }

                                Text {
                                    width: entryHeader.actualTypeColumnWidth
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Type" + root.sortIndicator("type")
                                    color: root.sortColumn === "type" ? root.palette.accentStrong : root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.sortBy("type")
                                    }
                                }

                                Text {
                                    width: entryHeader.actualModifiedColumnWidth
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Modified" + root.sortIndicator("modified")
                                    color: root.sortColumn === "modified" ? root.palette.accentStrong : root.palette.mutedText
                                    font.pixelSize: 10
                                    font.bold: true
                                    horizontalAlignment: Text.AlignHCenter
                                    elide: Text.ElideRight

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.sortBy("modified")
                                    }
                                }
                            }

                            Rectangle {
                                id: nameResizeGrip

                                x: 8 + entryHeader.actualNameColumnWidth + (entryHeader.columnSpacing / 2) - (width / 2)
                                y: 2
                                width: 16
                                height: parent.height - 4
                                radius: 4
                                color: nameResizeMouse.containsMouse || nameResizeMouse.pressed
                                    ? Qt.alpha(root.palette.accent, 0.18)
                                    : "transparent"

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.topMargin: 3
                                    anchors.bottomMargin: 3
                                    width: 2
                                    radius: 1
                                    color: nameResizeMouse.containsMouse || nameResizeMouse.pressed
                                        ? root.palette.accent
                                        : root.palette.frameBorder
                                }

                                MouseArea {
                                    id: nameResizeMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.SizeHorCursor
                                    property real startPointerX: 0
                                    property real startWidth: 0
                                    onPressed: function(mouse) {
                                        startPointerX = nameResizeGrip.x + mouse.x
                                        startWidth = root.nameColumnWidth
                                    }
                                    onPositionChanged: function(mouse) {
                                        if (pressed)
                                            root.nameColumnWidth = Math.max(140, Math.min(620, startWidth + nameResizeGrip.x + mouse.x - startPointerX))
                                    }
                                }
                            }

                            Rectangle {
                                id: sizeResizeGrip

                                x: 8 + entryHeader.actualNameColumnWidth + entryHeader.actualSizeColumnWidth + entryHeader.columnSpacing + (entryHeader.columnSpacing / 2) - (width / 2)
                                y: 2
                                width: 16
                                height: parent.height - 4
                                radius: 4
                                color: sizeResizeMouse.containsMouse || sizeResizeMouse.pressed
                                    ? Qt.alpha(root.palette.accent, 0.18)
                                    : "transparent"

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.topMargin: 3
                                    anchors.bottomMargin: 3
                                    width: 2
                                    radius: 1
                                    color: sizeResizeMouse.containsMouse || sizeResizeMouse.pressed
                                        ? root.palette.accent
                                        : root.palette.frameBorder
                                }

                                MouseArea {
                                    id: sizeResizeMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.SizeHorCursor
                                    property real startPointerX: 0
                                    property real startWidth: 0
                                    onPressed: function(mouse) {
                                        startPointerX = sizeResizeGrip.x + mouse.x
                                        startWidth = root.sizeColumnWidth
                                    }
                                    onPositionChanged: function(mouse) {
                                        if (pressed)
                                            root.sizeColumnWidth = Math.max(76, Math.min(260, startWidth + sizeResizeGrip.x + mouse.x - startPointerX))
                                    }
                                }
                            }

                            Rectangle {
                                id: typeResizeGrip

                                x: 8 + entryHeader.actualNameColumnWidth + entryHeader.actualSizeColumnWidth + entryHeader.actualTypeColumnWidth + (entryHeader.columnSpacing * 2) + (entryHeader.columnSpacing / 2) - (width / 2)
                                y: 2
                                width: 16
                                height: parent.height - 4
                                radius: 4
                                color: typeResizeMouse.containsMouse || typeResizeMouse.pressed
                                    ? Qt.alpha(root.palette.accent, 0.18)
                                    : "transparent"

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.topMargin: 3
                                    anchors.bottomMargin: 3
                                    width: 2
                                    radius: 1
                                    color: typeResizeMouse.containsMouse || typeResizeMouse.pressed
                                        ? root.palette.accent
                                        : root.palette.frameBorder
                                }

                                MouseArea {
                                    id: typeResizeMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.SizeHorCursor
                                    property real startPointerX: 0
                                    property real startWidth: 0
                                    onPressed: function(mouse) {
                                        startPointerX = typeResizeGrip.x + mouse.x
                                        startWidth = root.typeColumnWidth
                                    }
                                    onPositionChanged: function(mouse) {
                                        if (pressed)
                                            root.typeColumnWidth = Math.max(64, Math.min(220, startWidth + typeResizeGrip.x + mouse.x - startPointerX))
                                    }
                                }
                            }
                        }

                        ListView {
                            id: entryList

                            anchors.top: entryHeader.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.topMargin: 6
                            anchors.leftMargin: 8
                            anchors.rightMargin: root.detailsOpen && root.selectedEntry() ? 244 : 8
                            anchors.bottomMargin: 8
                            clip: true
                            model: root.visibleEntries
                            currentIndex: 0
                            focus: true
                            boundsBehavior: Flickable.StopAtBounds

                            Keys.onPressed: function(event) {
                                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_L) {
                                    root.focusPathInput()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                                    root.focusFilter()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_R) {
                                    root.refreshCurrent()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_H) {
                                    root.showHidden = !root.showHidden
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_N) {
                                    root.openActionDialog("mkdir")
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_T) {
                                    root.openTerminalHere()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_C) {
                                    root.stageTransfer("copy")
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_X) {
                                    root.stageTransfer("move")
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_V) {
                                    root.pasteTransfer(root.currentPathRef || root.currentPath)
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Left) {
                                    root.goBack()
                                    event.accepted = true
                                } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_Right) {
                                    root.goForward()
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    root.activateSelected()
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Up) {
                                    root.selectOffset(-1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Down) {
                                    root.selectOffset(1)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_PageUp) {
                                    root.selectOffset(-10)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_PageDown) {
                                    root.selectOffset(10)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Home) {
                                    root.selectOffset(-root.visibleEntries.length)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_End) {
                                    root.selectOffset(root.visibleEntries.length)
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Backspace) {
                                    root.goUp()
                                    event.accepted = true
                                } else if (event.key === Qt.Key_F2) {
                                    root.openActionDialog("rename")
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Delete) {
                                    root.openActionDialog(root.destructiveActionId())
                                    event.accepted = true
                                } else if (event.key === Qt.Key_Escape) {
                                    if (root.filterText.length > 0)
                                        root.clearFilter()
                                    event.accepted = true
                                }
                            }

                            delegate: Rectangle {
                                id: entryRow

                                required property var modelData
                                required property int index
                                readonly property bool selected: root.selectedPath === root.entryRef(modelData)

                                width: entryList.width
                                height: 34
                                radius: 6
                                color: selected || rowMouse.containsMouse
                                    ? root.palette.cardHover
                                    : "transparent"
                                border.width: selected ? 1 : 0
                                border.color: selected ? root.palette.accent : "transparent"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 10
                                    spacing: 10

                                    Text {
                                        width: entryHeader.actualNameColumnWidth
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.entryDisplayName(entryRow.modelData)
                                        color: entryRow.selected ? root.palette.accentStrong : root.palette.primaryText
                                        font.pixelSize: 13
                                        font.bold: entryRow.modelData.kind === "directory"
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: entryHeader.actualSizeColumnWidth
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.entrySizeLabel(entryRow.modelData)
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: entryHeader.actualTypeColumnWidth
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.entryTypeLabel(entryRow.modelData)
                                        color: root.palette.mutedText
                                        font.pixelSize: 12
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: entryHeader.actualModifiedColumnWidth
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.entryModifiedLabel(entryRow.modelData)
                                        color: root.palette.mutedText
                                        font.pixelSize: 12
                                        horizontalAlignment: Text.AlignHCenter
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: rowMouse

                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        root.selectedPath = root.entryRef(entryRow.modelData)
                                        entryList.currentIndex = entryRow.index
                                        entryList.forceActiveFocus()
                                        if (mouse.button === Qt.RightButton) {
                                            var point = entryRow.mapToItem(contentRoot, mouse.x, mouse.y)
                                            root.openContextMenu("item", point.x, point.y, entryRow.modelData)
                                        }
                                    }
                                    onDoubleClicked: function(mouse) {
                                        if (mouse.button === Qt.LeftButton)
                                            root.activate(entryRow.modelData)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            id: detailsDrawer

                            visible: root.detailsOpen && root.selectedEntry() !== null
                            width: 228
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 8
                            radius: 8
                            color: root.palette.panelBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                Row {
                                    width: parent.width
                                    height: 24
                                    spacing: 8

                                    Text {
                                        width: parent.width - 32
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Details"
                                        color: root.palette.primaryText
                                        font.pixelSize: 16
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        width: 24
                                        height: 24
                                        radius: 6
                                        color: closeDetailsMouse.containsMouse ? root.palette.cardHover : "transparent"
                                        border.width: closeDetailsMouse.containsMouse ? 1 : 0
                                        border.color: root.palette.frameBorder

                                        Text {
                                            anchors.centerIn: parent
                                            text: "X"
                                            color: root.palette.secondaryText
                                            font.pixelSize: 11
                                            font.bold: true
                                        }

                                        MouseArea {
                                            id: closeDetailsMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                root.detailsOpen = false
                                                root.focusList()
                                            }
                                        }
                                    }
                                }

                                Row {
                                    width: parent.width
                                    height: 42

                                    Column {
                                        width: parent.width
                                        anchors.verticalCenter: parent.verticalCenter

                                        Text {
                                            width: parent.width
                                            text: root.selectedEntry() ? root.entryDisplayName(root.selectedEntry()) : ""
                                            color: root.palette.accentStrong
                                            font.pixelSize: 14
                                            font.bold: true
                                            elide: Text.ElideMiddle
                                        }
                                    }
                                }

                                Grid {
                                    id: detailsGrid

                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 10
                                    rowSpacing: 6

                                    Repeater {
                                        model: root.detailsRows()

                                        delegate: Column {
                                            id: detailCell

                                            required property var modelData

                                            width: (detailsGrid.width - detailsGrid.columnSpacing) / 2
                                            spacing: 2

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
                                                text: root.detailsValue(detailCell.modelData.key)
                                                color: root.palette.secondaryText
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 3

                                    Text {
                                        width: parent.width
                                        text: "Path"
                                        color: root.palette.mutedText
                                        font.pixelSize: 10
                                        font.bold: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        width: parent.width
                                        height: 38
                                        text: root.selectedEntry() ? root.entryDisplayPath(root.selectedEntry()) : ""
                                        color: root.palette.secondaryText
                                        font.pixelSize: 12
                                        wrapMode: Text.WrapAnywhere
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }

                                Rectangle {
                                    width: parent.width
                                    height: 1
                                    color: root.palette.frameBorder
                                }

                                Grid {
                                    id: drawerActionGrid

                                    width: parent.width
                                    columns: 2
                                    columnSpacing: 8
                                    rowSpacing: 6

                                    Repeater {
                                        model: [
                                            {"label": "Open", "action": "open"},
                                            {"label": "Copy", "action": "copy"},
                                            {"label": "Cut", "action": "cut"},
                                            {"label": "Rename", "action": "rename"},
                                            {"label": "Copy Path", "action": "copy-path"},
                                            {"label": "Terminal", "action": "terminal-target"},
                                            {"label": root.inTrash ? "Delete" : "Trash", "action": root.destructiveActionId()}
                                        ]

                                        delegate: Rectangle {
                                            id: drawerAction

                                            required property var modelData
                                            readonly property bool isTerminal: modelData.action === "terminal-target"
                                            readonly property bool hasSelection: root.selectedEntry() !== null
                                            readonly property bool terminalEnabled: hasSelection && root.selectedEntry().kind === "directory"
                                            readonly property bool enabledAction: hasSelection && (!isTerminal || terminalEnabled)

                                            width: (drawerActionGrid.width - drawerActionGrid.columnSpacing) / 2
                                            height: 30
                                            radius: 6
                                            opacity: enabledAction ? 1.0 : 0.45
                                            color: drawerActionMouse.containsMouse && enabledAction
                                                ? root.palette.cardHover
                                                : root.palette.cardBackground
                                            border.width: 1
                                            border.color: drawerActionMouse.containsMouse && enabledAction
                                                ? (modelData.action === "trash" || modelData.action === "delete" ? root.palette.danger : root.palette.accent)
                                                : root.palette.frameBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: drawerAction.modelData.label
                                                color: (drawerAction.modelData.action === "trash" || drawerAction.modelData.action === "delete") && drawerAction.enabledAction
                                                    ? root.palette.danger
                                                    : root.palette.secondaryText
                                                font.pixelSize: 11
                                                font.bold: true
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: drawerActionMouse

                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: drawerAction.enabledAction ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: {
                                                    if (!drawerAction.enabledAction)
                                                        return
                                                    root.contextMenuTargetPath = root.entryRef(root.selectedEntry())
                                                    root.contextMenuTargetName = root.entryDisplayName(root.selectedEntry())
                                                    root.contextMenuTargetKind = root.selectedEntry().kind
                                                    root.runContextMenuAction(drawerAction.modelData.action)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !root.loading && root.visibleEntries.length === 0
                            text: "No entries"
                            color: root.palette.mutedText
                            font.pixelSize: 14
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.RightButton
                            hoverEnabled: false
                            propagateComposedEvents: true
                            onClicked: function(mouse) {
                                var listPoint = listPanel.mapToItem(entryList.contentItem, mouse.x, mouse.y)
                                var index = entryList.indexAt(listPoint.x, listPoint.y)
                                var point = listPanel.mapToItem(contentRoot, mouse.x, mouse.y)

                                if (index >= 0 && index < root.visibleEntries.length) {
                                    var entry = root.visibleEntries[index]
                                    root.selectedPath = root.entryRef(entry)
                                    entryList.currentIndex = index
                                    root.openContextMenu("item", point.x, point.y, entry)
                                } else {
                                    root.openContextMenu("background", point.x, point.y, null)
                                }
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        height: 34
                        spacing: 10

                        Text {
                            width: root.directoryPickerMode
                                ? parent.width - pickerCancelButton.width - pickerChooseButton.width - (parent.spacing * 2)
                                : parent.width * 0.65
                            height: parent.height
                            text: root.currentPath
                            color: root.palette.secondaryText
                            font.pixelSize: 11
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideMiddle
                        }

                        Text {
                            visible: !root.directoryPickerMode
                            width: parent.width * 0.15
                            height: parent.height
                            text: root.countLabel()
                            color: root.palette.mutedText
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: !root.directoryPickerMode
                            width: parent.width * 0.20 - parent.spacing * 2
                            height: parent.height
                            text: root.loading ? "Loading" : root.statusMessage
                            color: root.statusColor()
                            font.pixelSize: 11
                            horizontalAlignment: Text.AlignRight
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            id: pickerCancelButton

                            visible: root.directoryPickerMode
                            width: visible ? 88 : 0
                            height: parent.height
                            radius: 6
                            color: pickerCancelMouse.containsMouse ? root.palette.cardHover : root.palette.cardBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            Text {
                                anchors.centerIn: parent
                                text: "Cancel"
                                color: root.palette.secondaryText
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: pickerCancelMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !root.pickerRunning
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: Qt.quit()
                            }
                        }

                        Rectangle {
                            id: pickerChooseButton

                            visible: root.directoryPickerMode
                            width: visible ? 146 : 0
                            height: parent.height
                            radius: 6
                            opacity: root.pickerRunning || root.loading ? 0.45 : 1.0
                            color: pickerChooseMouse.containsMouse && !root.pickerRunning && !root.loading
                                ? root.palette.cardHover
                                : root.palette.cardBackground
                            border.width: 1
                            border.color: root.palette.accent

                            Text {
                                anchors.centerIn: parent
                                text: root.pickerRunning ? "Selecting…" : "Use This Folder"
                                color: root.palette.accentStrong
                                font.pixelSize: 12
                                font.bold: true
                            }

                            MouseArea {
                                id: pickerChooseMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: !root.pickerRunning && !root.loading
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: root.chooseCurrentDirectory()
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.contextMenuOpen
                color: "transparent"

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: root.closeContextMenu()
                }

                Rectangle {
                    x: root.contextMenuX
                    y: root.contextMenuY
                    width: root.contextMenuWidth
                    height: root.contextMenuHeight
                    radius: 8
                    color: root.palette.cardBackground
                    border.width: 1
                    border.color: root.palette.panelBorder

                    MouseArea {
                        anchors.fill: parent
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4

                        Rectangle {
                            width: parent.width
                            height: 34
                            visible: root.contextMenuKind === "item"
                            radius: 6
                            color: root.palette.panelBackground
                            border.width: 1
                            border.color: root.palette.frameBorder

                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: 8
                                anchors.rightMargin: 8
                                text: root.contextMenuTargetName
                                color: root.palette.primaryText
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideMiddle
                            }
                        }

                        Repeater {
                            model: root.contextMenuActions

                            delegate: Rectangle {
                                id: menuRow

                                required property var modelData

                                width: parent.width
                                height: 30
                                radius: 6
                                color: menuMouse.containsMouse ? root.palette.cardHover : "transparent"

                                Text {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    text: menuRow.modelData.label
                                    color: menuRow.modelData.tone === "danger"
                                        ? root.palette.danger
                                        : root.palette.secondaryText
                                    font.pixelSize: 12
                                    font.bold: menuRow.modelData.tone === "danger"
                                    elide: Text.ElideRight
                                }

                                MouseArea {
                                    id: menuMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runContextMenuAction(menuRow.modelData.action)
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    visible: root.gpgMenuOpen
                    x: root.contextMenuX + root.contextMenuWidth + 4 + 160 <= window.width
                        ? root.contextMenuX + root.contextMenuWidth + 4
                        : Math.max(4, root.contextMenuX - width - 4)
                    y: Math.min(window.height - height - 8, root.contextMenuY + root.contextMenuHeight - 78)
                    width: 160
                    height: 146
                    radius: 8
                    color: root.palette.cardBackground
                    border.width: 1
                    border.color: root.palette.panelBorder
                    MouseArea { anchors.fill: parent }
                    Column {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4
                        Repeater {
                            model: [
                                {"label": "Encrypt", "action": "gpg-encrypt"},
                                {"label": "Decrypt", "action": "gpg-decrypt"},
                                {"label": "Sign", "action": "gpg-sign"},
                                {"label": "Verify", "action": "gpg-verify"}
                            ]
                            delegate: Rectangle {
                                id: gpgMenuRow
                                required property var modelData
                                width: parent.width
                                height: 30
                                radius: 6
                                color: gpgMenuMouse.containsMouse ? root.palette.cardHover : "transparent"
                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: gpgMenuRow.modelData.label
                                    color: root.palette.secondaryText
                                    font.pixelSize: 12
                                }
                                MouseArea {
                                    id: gpgMenuMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runContextMenuAction(gpgMenuRow.modelData.action)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.gpgResultOpen
                color: Qt.alpha("#000000", 0.45)
                MouseArea { anchors.fill: parent }
                Rectangle {
                    width: 500
                    height: 230
                    anchors.centerIn: parent
                    radius: 8
                    color: root.palette.cardBackground
                    border.width: 1
                    border.color: root.statusTone === "error" ? root.palette.danger : root.palette.accent
                    Column {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12
                        Text { text: root.gpgResultTitle; color: root.palette.accentStrong; font.pixelSize: 18; font.bold: true }
                        Flickable {
                            id: gpgResultScroll
                            width: parent.width
                            height: 120
                            contentWidth: width
                            contentHeight: gpgResultContent.height
                            clip: true
                            flickableDirection: Flickable.VerticalFlick
                            TextEdit {
                                id: gpgResultContent
                                width: gpgResultScroll.width
                                text: root.gpgResultText
                                color: root.palette.primaryText
                                font.pixelSize: 12
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.Wrap
                            }
                        }
                        Rectangle {
                            width: 88
                            height: 32
                            radius: 6
                            color: root.palette.panelBackground
                            border.width: 1
                            border.color: root.palette.accent
                            Text { anchors.centerIn: parent; text: "Close"; color: root.palette.primaryText }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { root.gpgResultOpen = false; root.focusList() } }
                        }
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.actionDialogOpen
                color: Qt.alpha("#000000", 0.45)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.closeActionDialog()
                }

                Rectangle {
                    width: 420
                    height: root.actionDialogIsConfirmation() ? 190 : 220
                    anchors.centerIn: parent
                    radius: 8
                    color: root.palette.cardBackground
                    border.width: 1
                    border.color: root.actionDialogIsDanger() ? root.palette.danger : root.palette.accent

                    MouseArea {
                        anchors.fill: parent
                    }

                    Column {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12

                        Text {
                            width: parent.width
                            text: root.actionDialogTitle
                            color: root.actionDialogIsDanger() ? root.palette.danger : root.palette.accentStrong
                            font.pixelSize: 18
                            font.bold: true
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: root.actionDialogMessage
                            color: root.palette.secondaryText
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            width: parent.width
                            height: 36
                            visible: !root.actionDialogIsConfirmation()
                            radius: 6
                            color: root.palette.panelBackground
                            border.width: 1
                            border.color: actionInput.activeFocus ? root.palette.accent : root.palette.frameBorder

                            TextInput {
                                id: actionInput

                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                text: root.actionDialogValue
                                color: root.palette.primaryText
                                selectionColor: Qt.alpha(root.palette.accent, 0.35)
                                selectedTextColor: root.palette.accentStrong
                                font.pixelSize: 13
                                verticalAlignment: TextInput.AlignVCenter
                                clip: true
                                onTextEdited: root.actionDialogValue = text
                                onAccepted: root.runDialogAction()
                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Escape) {
                                        root.closeActionDialog()
                                        event.accepted = true
                                    }
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            height: root.actionDialogIsConfirmation() ? 36 : 18
                            text: root.actionDialogHelpText()
                            color: root.palette.mutedText
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            verticalAlignment: Text.AlignVCenter
                        }

                        Row {
                            width: parent.width
                            height: 34
                            spacing: 8

                            Item {
                                width: parent.width - cancelButton.width - confirmButton.width - (parent.spacing * 2)
                                height: parent.height
                            }

                            Rectangle {
                                id: cancelButton

                                width: 88
                                height: parent.height
                                radius: 6
                                color: cancelMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                border.width: 1
                                border.color: root.palette.frameBorder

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
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.closeActionDialog()
                                }
                            }

                            Rectangle {
                                id: confirmButton

                                width: 104
                                height: parent.height
                                radius: 6
                                color: confirmMouse.containsMouse ? root.palette.cardHover : root.palette.panelBackground
                                border.width: 1
                                border.color: root.actionDialogIsDanger() ? root.palette.danger : root.palette.accent

                                Text {
                                    anchors.centerIn: parent
                                    text: root.actionDialogConfirmText()
                                    color: root.actionDialogIsDanger() ? root.palette.danger : root.palette.accentStrong
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: confirmMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.runDialogAction()
                                }

                                Keys.onPressed: function(event) {
                                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        root.runDialogAction()
                                        event.accepted = true
                                    } else if (event.key === Qt.Key_Escape) {
                                        root.closeActionDialog()
                                        event.accepted = true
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
