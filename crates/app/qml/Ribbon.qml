import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Templates as T
import Hyperbox.Ui

// The ribbon: a title row in the primary color with the search, then a band of tabs and labelled
// command groups over the mail page, as classic desktop mail clients have it. It only shows the commands and says which one the person chose
// (`triggered`); Main runs it through the same entry points as the keys and the palette. A button
// never takes the keyboard focus, so the list or the reader keeps it after a click.
Item {
    id: root

    // The actions have a thread or a selection to act on.
    property bool hasTarget: false
    // That is one thread, which a reply or a forward can answer.
    property bool single: false
    property bool canReplyAll: true
    property bool inSpam: false
    property bool fullViewAvailable: true
    // Only the tab row shows.
    property bool collapsed: false
    // The width the window buttons take at the end of the title row (WindowButtons).
    property real buttonsRoom: 0
    // The tab on show: home | view | help.
    property string tab: "home"

    signal triggered(string id)
    signal collapseRequested(bool collapsed)

    // The title row is the window's top edge: the window buttons are at its end, and a press on
    // its empty part moves the window (WindowChrome).
    readonly property int titleRowHeight: 40
    // The title row is in the primary color where that color is dark (the light themes). In a
    // dark theme the primary color is light, and a row of it over a dark window was too bright:
    // the row is then in the selected row's color.
    readonly property bool titleOnPrimary: Theme.primary.hslLightness < 0.5
    // The place of the search in the title row. Main moves the list's search field there
    // (`searchHosted`); without it, a button of the same look asks for the search.
    readonly property alias searchSlot: searchSlot
    property bool searchHosted: false
    // The title row's ground, also for the corner that Main puts beside it, over the app rail.
    readonly property color titleRowColor: titleOnPrimary ? Theme.primary : Theme.surfaceSelected
    // The brand mark is at the title row's start. False where Main shows it in that corner.
    property bool brandShown: true
    // A sync can start: an account is there.
    property bool canRefresh: true
    readonly property int tabRowHeight: 36
    readonly property int bodyHeight: 80
    // The middle of the title row, for the window buttons beside it.
    readonly property real titleRowCenter: titleRowHeight / 2

    implicitHeight: titleRowHeight + tabRowHeight + (collapsed ? 0 : bodyHeight) + rule.height
    Accessible.role: Accessible.ToolBar
    Accessible.name: qsTr("Ribbon")

    readonly property var tabs: [
        { value: "home", label: qsTr("Home") },
        { value: "view", label: qsTr("View") },
        { value: "help", label: qsTr("Help") },
    ]
    // Each tab's groups. `kbd` names the action whose key the tooltip shows.
    readonly property var pages: ({
        home: [
            { title: qsTr("New"), items: [
                { id: "compose", label: qsTr("New message"), icon: "pencil", kbd: "mail.compose" }] },
            { title: qsTr("Delete"), items: [
                { id: "delete", label: qsTr("Delete"), icon: "trash", kbd: "mail.delete" },
                { id: "archiveKey", label: qsTr("Archive"), icon: "archive", kbd: "mail.archive" },
                { id: "spam", label: qsTr("Spam"), icon: "spam", kbd: "" }] },
            { title: qsTr("Respond"), items: [
                { id: "reply", label: qsTr("Reply"), icon: "reply", kbd: "mail.reply" },
                { id: "replyAll", label: qsTr("Reply all"), icon: "reply-all", kbd: "mail.replyAll" },
                { id: "forward", label: qsTr("Forward"), icon: "forward", kbd: "mail.forward" }] },
            { title: qsTr("Move"), items: [
                { id: "move", label: qsTr("Move"), icon: "move", kbd: "mail.move" }] },
            { title: qsTr("Tags"), items: [
                { id: "readKey", label: qsTr("Unread / read"), icon: "mark-unread", kbd: "mail.toggleRead" },
                { id: "starKey", label: qsTr("Star"), icon: "star", kbd: "mail.star" }] },
            { title: qsTr("Find"), items: [
                { id: "search", label: qsTr("Search"), icon: "search", kbd: "workspace.search" }] },
            { title: qsTr("Send / receive"), items: [
                { id: "refresh", label: qsTr("Check for new mail"), icon: "refresh", kbd: "" }] },
        ],
        view: [
            { title: qsTr("Layout"), items: [
                { id: "sidebar", label: qsTr("Sidebar"), icon: "sidebar", kbd: "workspace.toggleSidebar" },
                { id: "readingPane", label: qsTr("Reading pane"), icon: "eye", kbd: "mail.togglePane" },
                { id: "fullView", label: qsTr("Full view"), icon: "maximize", kbd: "mail.toggleFullView" }] },
            { title: qsTr("Go to"), items: [
                { id: "calendar", label: qsTr("Calendar"), icon: "calendar", kbd: "app.goCalendar" }] },
            { title: qsTr("Tools"), items: [
                { id: "palette", label: qsTr("Commands"), icon: "command", kbd: "app.commandPalette" },
                { id: "settings", label: qsTr("Settings"), icon: "settings", kbd: "app.settings" }] },
        ],
        help: [
            { title: qsTr("Help"), items: [
                { id: "shortcuts", label: qsTr("Keyboard shortcuts"), icon: "keyboard", kbd: "workspace.shortcuts" },
                { id: "report", label: qsTr("Report a problem"), icon: "alert", kbd: "" },
                { id: "about", label: qsTr("About LK Mail"), icon: "info", kbd: "" }] },
        ],
    })

    // False while a command has nothing to act on.
    function allowed(id) {
        switch (id) {
        case "reply": case "forward": return single
        case "replyAll": return single && canReplyAll
        case "spam": return hasTarget && !inSpam
        case "delete": case "archiveKey": case "move": case "readKey": case "starKey": return hasTarget
        case "fullView": return fullViewAvailable
        case "refresh": return canRefresh
        }
        return true
    }

    // The brand mark: the logo mark of the app icon (crates/desktop/data/icons/build.py: CORNER,
    // SHAFT), in the title row's text color.
    component BrandMark: Shape {
        id: mark
        readonly property int size: 20
        property color color: Theme.fg
        implicitWidth: size
        implicitHeight: size
        preferredRendererType: Shape.CurveRenderer
        Accessible.ignored: true
        ShapePath {
            scale: Qt.size(mark.size / 717, mark.size / 717)
            strokeColor: "transparent"
            fillColor: mark.color
            PathSvg { path: "M0 177 L177 0 H715 V537 L537 717 H359 V539 L539 359 V179 H357 L180 358 H0 Z M0 537 L175 362 H356 V539 L179 717 H0 Z" }
        }
    }

    // A tooltip under a ribbon control, with the action's key.
    component Hint: Loader {
        id: hint
        required property Item control
        property string text
        property string kbd
        property bool made: false
        readonly property bool wanted: control.hovered
        onWantedChanged: if (wanted) made = true
        active: made
        sourceComponent: Tooltip {
            parent: hint.control
            visible: hint.wanted
            text: hint.text
            kbd: hint.control.enabled ? hint.kbd : ""
        }
    }

    component TabButton: T.AbstractButton {
        id: tabButton
        required property var modelData
        readonly property bool current: modelData.value === root.tab
        implicitWidth: Math.round(implicitContentWidth + leftPadding + rightPadding)
        implicitHeight: root.tabRowHeight
        leftPadding: Theme.space3
        rightPadding: Theme.space3
        hoverEnabled: true
        focusPolicy: Qt.NoFocus
        text: modelData.label
        Accessible.role: Accessible.PageTab
        Accessible.name: text
        Accessible.selected: current
        onClicked: {
            // A tab of a collapsed ribbon opens it; the tab on show closes it again.
            if (root.collapsed) root.collapseRequested(false)
            root.tab = modelData.value
        }
        contentItem: Label {
            verticalAlignment: Text.AlignVCenter
            style: Theme.text.label
            color: tabButton.current || tabButton.hovered ? Theme.fg : Theme.fgSubtle
            text: tabButton.text
        }
        background: Item {
            Rectangle {
                visible: tabButton.current && !root.collapsed
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Theme.space3; rightMargin: Theme.space3 }
                height: 2
                radius: 1
                color: Theme.accentSolid
            }
        }
    }

    // A command: its icon over its name.
    component CommandButton: T.AbstractButton {
        id: command
        required property var modelData
        objectName: "ribbon_" + modelData.id
        implicitWidth: Math.round(Math.max(56, implicitContentWidth + leftPadding + rightPadding))
        implicitHeight: 52
        leftPadding: Theme.space2
        rightPadding: Theme.space2
        hoverEnabled: true
        focusPolicy: Qt.NoFocus
        enabled: root.allowed(modelData.id)
        text: modelData.label
        Accessible.role: Accessible.Button
        Accessible.name: text
        Accessible.description: KeyLabel.text(Keymap.hint(modelData.kbd))
        onClicked: root.triggered(modelData.id)

        readonly property color foreground: !enabled ? Theme.fgDisabled : hovered ? Theme.fg : Theme.fgMuted
        contentItem: ColumnLayout {
            spacing: 2
            Icon {
                Layout.alignment: Qt.AlignHCenter
                name: command.modelData.icon
                size: 20
                color: command.foreground
            }
            Label {
                Layout.alignment: Qt.AlignHCenter
                style: Theme.text.caption
                color: command.foreground
                text: command.text
            }
        }
        background: Rectangle {
            radius: Theme.radiusMd
            color: !command.enabled ? "transparent" : command.down ? Theme.chromePressed : command.hovered ? Theme.chromeSelected : "transparent"
            StateFade on color { instant: () => command.hovered || command.down }
        }
        Hint { control: command; text: command.text; kbd: Keymap.hint(command.modelData.kbd) }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.chrome
    }

    ColumnLayout {
        anchors { fill: parent; bottomMargin: rule.height }
        spacing: 0

        Rectangle {
            objectName: "ribbonTitleRow"
            Layout.fillWidth: true
            Layout.preferredHeight: root.titleRowHeight
            color: root.titleRowColor

            // The brand mark at the row's start, where a classic mail client has its icon.
            BrandMark {
                id: brand
                objectName: "ribbonBrand"
                visible: root.brandShown
                anchors { left: parent.left; leftMargin: Theme.space3; verticalCenter: parent.verticalCenter }
                color: root.titleOnPrimary ? Theme.fgOnPrimary : Theme.fg
            }

            Item {
                id: searchSlot
                objectName: "ribbonSearchSlot"
                anchors.centerIn: parent
                // In the middle, and clear of the brand mark at the row's start and of the window
                // buttons at its end.
                width: Math.max(120, Math.min(520, parent.width - 2 * (Math.max(root.buttonsRoom, brand.visible ? Theme.space3 + brand.width : 0) + Theme.space4)))
                height: Theme.controlMd
            }
            // With no search field in the slot: a field to look at, a button to use. It asks for
            // the list's search, as the Search command does.
            T.AbstractButton {
                id: searchBox
                objectName: "ribbonSearch"
                visible: !root.searchHosted
                anchors.fill: searchSlot
                leftPadding: Theme.space3
                rightPadding: Theme.space3
                spacing: Theme.space2
                hoverEnabled: true
                focusPolicy: Qt.NoFocus
                text: qsTr("Search")
                Accessible.role: Accessible.Button
                Accessible.name: text
                onClicked: root.triggered("search")
                contentItem: RowLayout {
                    spacing: searchBox.spacing
                    Icon { name: "search"; size: 14; color: Theme.fgSubtle }
                    Label {
                        Layout.fillWidth: true
                        style: Theme.text.control
                        color: Theme.fgSubtle
                        elide: Text.ElideRight
                        text: searchBox.text
                    }
                }
                background: Rectangle {
                    radius: Theme.radiusSm
                    color: searchBox.hovered ? Theme.surfaceCardHover : Theme.surfaceCard
                }
                Hint { control: searchBox; text: searchBox.text; kbd: Keymap.hint("workspace.search") }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: root.tabRowHeight
            Layout.leftMargin: Theme.space2
            Layout.rightMargin: Theme.space2
            spacing: 0
            Accessible.role: Accessible.PageTabList
            Accessible.name: qsTr("Ribbon tabs")

            Repeater {
                model: root.tabs
                delegate: TabButton {}
            }
            Item { Layout.fillWidth: true }
            IconButton {
                objectName: "ribbonCollapse"
                size: "sm"
                onNav: true
                focusPolicy: Qt.NoFocus
                tooltipAlign: "end"
                text: root.collapsed ? qsTr("Show the ribbon") : qsTr("Collapse the ribbon")
                icon.name: "chevron-down"
                iconRotation: root.collapsed ? 0 : 180
                onClicked: root.collapseRequested(!root.collapsed)
            }
        }

        // A window narrower than the groups scrolls them sideways.
        Flickable {
            id: body
            Layout.fillWidth: true
            Layout.preferredHeight: root.bodyHeight
            visible: !root.collapsed
            clip: true
            contentWidth: groups.implicitWidth
            contentHeight: height
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.HorizontalFlick
            interactive: contentWidth > width

            RowLayout {
                id: groups
                height: body.height
                spacing: 0

                Repeater {
                    model: root.pages[root.tab] ?? []
                    delegate: RowLayout {
                        id: group
                        required property var modelData
                        Layout.fillHeight: true
                        spacing: 0

                        ColumnLayout {
                            Layout.fillHeight: true
                            Layout.leftMargin: Theme.space2
                            Layout.rightMargin: Theme.space2
                            Layout.topMargin: Theme.space1
                            Layout.bottomMargin: Theme.space1
                            spacing: 2
                            Accessible.role: Accessible.Grouping
                            Accessible.name: group.modelData.title

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 2
                                Repeater {
                                    model: group.modelData.items
                                    delegate: CommandButton {}
                                }
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                style: Theme.text.axis
                                color: Theme.fgSubtle
                                text: group.modelData.title
                                Accessible.ignored: true
                            }
                        }
                        Separator {
                            vertical: true
                            Layout.topMargin: Theme.space2
                            Layout.bottomMargin: Theme.space2
                        }
                    }
                }
            }
        }
    }

    Separator {
        id: rule
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    }
}
