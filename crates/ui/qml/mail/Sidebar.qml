import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Hyperbox.Ui

// The mail panel beside the app rail (artboards on the
// Sidebar page): a header that names the account choice, Compose, then the mailboxes and folders
// of that choice. All accounts: the Unified Inbox, Starred, Sent, Drafts, the Outbox while it has
// mail, Scheduled while mail waits for its time (Send later), and each account's folders in a
// group. One account: its mailboxes, then its folders.
//     Sidebar {
//         accounts: [{ id: 1, name: "Gmail", tone: 1, address: "you@example.com", new: 2, open: true,
//                      rows: [{ key: "inbox", folder: "", label: "Inbox", icon: "inbox", depth: 0, count: 2 }, …] }]
//         selectedAccount: -1; selectedKey: "inbox"
//         onMailboxActivated: (account, key, folder) => …
//     }
// One number per account (notifications.md "Where the count shows"): the new mail, on its Inbox.
// Drafts and folders show no number: a folder with unread mail shows its name in weight 600. With
// `countUnread` the Inbox and each folder show their unread threads.
T.Pane {
    id: root

    // [{ id, name, tone, address, new, unread, rows, open, health, healthText }]; `rows` as `Mailboxes.json`.
    property var accounts: []
    // The selected mailbox: the account (-1 for all accounts), the key (`inbox`, `starred`, `sent`,
    // `drafts`, `outbox`, `scheduled`, `archive`, `spam`, `trash`), or a folder name. The account is also the
    // account choice that the rail shows.
    property real selectedAccount: -1
    property string selectedKey: "inbox"
    property string selectedFolder: ""
    // The numbers count unread threads, not new mail (Settings › Appearance › Sidebar counts).
    property bool countUnread: false
    // The folder tree of the classic mail clients: the rows have no icon and no "Folders" label
    // between them, and the panel has no head. Favorites is the first group: the Inbox (with more
    // accounts, the mailboxes of all accounts), then the folders in `favorites`; a right click on
    // a folder puts it there or takes it away. Then each account is a group under its address.
    property bool classic: false
    // [{ account, folder }]: the folders in Favorites.
    property var favorites: []
    readonly property alias tree: root.classic
    property bool favoritesOpen: true
    // { account id: true } for each account group that is closed.
    property var closedAccounts: ({})
    signal favoriteToggled(real account, string folder, bool on)
    // All accounts: the Unified Inbox and the mailboxes that span accounts.
    readonly property var unifiedRows: [
        { key: "inbox", label: qsTr("Unified Inbox"), icon: "inbox", count: root.unified },
        { key: "starred", label: qsTr("Starred"), icon: "star", count: 0 },
        { key: "sent", label: qsTr("Sent"), icon: "send", count: 0 },
        { key: "drafts", label: qsTr("Drafts"), icon: "file", count: 0 }
    ].concat(root.outbox.count > 0 ? [{ key: "outbox", label: qsTr("Outbox"), icon: "clock", count: root.outbox.count, danger: root.outbox.failed }] : [])
     .concat(root.outbox.scheduled > 0 ? [{ key: "scheduled", label: qsTr("Scheduled"), icon: "calendar", count: root.outbox.scheduled }] : [])
    // [{ account, row }]: the folders of `favorites` that an account has, in the accounts' order.
    readonly property var favoriteFolders: {
        const out = []
        for (const account of accounts)
            for (const row of account.rows)
                if (row.folder !== "" && isFavorite(account.id, row.folder)) out.push({ account: account.id, row })
        return out
    }
    function isFavorite(account, folder) {
        return favorites.some(f => f.account === account && f.folder === folder)
    }
    function showFavoriteMenu(item, account, folder, at) {
        favoriteMenu.account = account
        favoriteMenu.folder = folder
        favoriteMenu.active = true
        favoriteMenu.item.popup(item, at.x, at.y)
    }
    // Made on the first right click.
    Loader {
        id: favoriteMenu
        property real account: -1
        property string folder
        readonly property bool on: root.isFavorite(account, folder)
        active: false
        sourceComponent: Menu {
            MenuItem {
                objectName: "favoriteMenuItem"
                icon.name: "star"
                text: favoriteMenu.on ? qsTr("Remove from favorites") : qsTr("Add to favorites")
                onTriggered: root.favoriteToggled(favoriteMenu.account, favoriteMenu.folder, !favoriteMenu.on)
            }
        }
    }
    // False where another control composes (LK Mail's ribbon).
    property bool composeShown: true
    // The Unified Inbox's number (the total of the accounts'), and the Outbox ({ count, failed,
    // scheduled }: `scheduled` counts the mail that waits for its time).
    property int unified: 0
    property var outbox: ({ count: 0, failed: false, scheduled: 0 })
    // One account only (S8): its mailboxes are the panel, and "Unified Inbox" never shows.
    readonly property bool single: accounts.length === 1
    // The narrow window's first page (S10): the panel fills the space beside the rail.
    property bool fill: false
    property bool contextEnabled: true
    // Islands: the panel is an island on the chrome, `islandGap` from the edges.
    readonly property bool island: Theme.islands
    readonly property int islandGap: island ? 6 : 0

    // The account the panel shows, or null for all accounts.
    readonly property var account: single ? accounts[0] : accounts.find(a => a.id === selectedAccount) ?? null
    // Kept for the shell's menu check: the folders are in the panel now, with no menu.
    readonly property bool folderMenuOpen: favoriteMenu.item?.visible ?? false

    // A mailbox row brings an English label: Rust makes the rows, and only QML has the catalog.
    readonly property var mailboxNames: ({
        inbox: qsTr("Inbox"), starred: qsTr("Starred"), sent: qsTr("Sent"), drafts: qsTr("Drafts"),
        archive: qsTr("Archive", "mailbox"), spam: qsTr("Spam"), trash: qsTr("Trash")
    })

    signal composeClicked()
    signal mailboxActivated(real account, string key, string folder)
    signal accountToggled(int index, bool open)

    // The mailbox list's one Tab stop takes the focus (F6), else Compose.
    function focusCurrent(reason = Qt.TabFocusReason) {
        const stop = entries(scroll.contentItem).find(item => item.tabStop)
        if (stop) stop.forceActiveFocus(reason)
        else compose.forceActiveFocus(reason)
    }
    function focusDestination(reason = Qt.TabFocusReason) { focusCurrent(reason) }

    implicitWidth: Theme.sidebarWidth
    Layout.preferredWidth: fill ? -1 : Theme.sidebarWidth
    Layout.fillWidth: fill
    Layout.fillHeight: true
    padding: 0
    Accessible.role: Accessible.Pane
    Accessible.name: qsTr("Mailboxes")

    background: Item {
        Rectangle {
            anchors { fill: parent; topMargin: root.islandGap; bottomMargin: root.islandGap; rightMargin: root.islandGap }
            radius: root.island ? Theme.radiusMd : 0
            color: root.island ? Theme.island : Theme.navGround
        }
        Separator {
            visible: !root.island && !root.fill
            vertical: true
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        }
    }

    // An Inbox's number. A problem hides the new mail, which then waits for a sync; the unread
    // threads here stay true.
    function inboxCount(account) {
        return countUnread ? account.unread ?? 0 : account.health ? 0 : account.new ?? 0
    }

    function isSelected(account, key, folder) {
        return selectedAccount === account && selectedFolder === folder && (folder !== "" || selectedKey === key)
    }

    // The visible rows under `item`, top to bottom.
    function entries(item) {
        const items = []
        const collect = item => {
            for (const child of item.children) {
                if (child instanceof SidebarItem && child.visible) items.push(child)
                else collect(child)
            }
        }
        collect(item)
        return items
    }

    // Up and Down move the focus between the rows; Home and End go to the first and last.
    function moveFocus(from, step) {
        const items = entries(scroll.contentItem)
        const i = items.indexOf(from)
        const next = step === -Infinity ? 0 : step === Infinity ? items.length - 1 : i + step
        if (next >= 0 && next < items.length) items[next].forceActiveFocus(Qt.TabFocusReason)
    }

    // The mailbox list is one Tab stop (roving): the current row. The arrows move inside it.
    component Entry: SidebarItem {
        readonly property bool tabStop: current
        plain: root.classic
        Layout.fillWidth: true
        onIsland: root.island
        focusPolicy: tabStop || activeFocus ? Qt.TabFocus : Qt.NoFocus
        Keys.onUpPressed: root.moveFocus(this, -1)
        Keys.onDownPressed: root.moveFocus(this, 1)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home) root.moveFocus(this, -Infinity)
            else if (event.key === Qt.Key_End) root.moveFocus(this, Infinity)
            else return
            event.accepted = true
        }
    }

    // .hb-sidebar__label: padding 14px 10px 4px, 500 12px/16px, fg-subtle.
    component SectionLabel: Label {
        Layout.leftMargin: 10
        Layout.topMargin: 14
        Layout.bottomMargin: 4
        style: Theme.text.labelSm
        color: Theme.fgSubtle
    }

    // One account's mailboxes, then its folders (S3, S4).
    component AccountRows: ColumnLayout {
        id: group
        required property var accountData
        readonly property var rows: accountData?.rows ?? []
        readonly property var folders: rows.filter(row => row.folder !== "")
        Layout.fillWidth: true
        spacing: 1

        Repeater {
            model: group.rows.filter(row => row.folder === "")
            delegate: Entry {
                required property var modelData
                icon.name: modelData.icon
                text: root.mailboxNames[modelData.key] ?? modelData.label
                count: modelData.key === "inbox" ? root.inboxCount(group.accountData) : 0
                countUnread: root.countUnread
                current: root.isSelected(group.accountData.id, modelData.key, "")
                onClicked: root.mailboxActivated(group.accountData.id, modelData.key, "")
            }
        }
        SectionLabel {
            visible: group.folders.length > 0 && !root.classic
            text: qsTr("Folders")
        }
        FolderRows { accountData: group.accountData }
    }

    // An account's folders, nested by path depth (Gmail categories first, as the store lists them).
    component FolderRows: ColumnLayout {
        id: folderRows
        required property var accountData
        // In a group: 12 px in from the head (22 px), a sub-folder 24 px more.
        property bool grouped: false
        Layout.fillWidth: true
        spacing: 1
        Repeater {
            model: (folderRows.accountData?.rows ?? []).filter(row => row.folder !== "")
            delegate: Entry {
                required property var modelData
                icon.name: modelData.icon
                text: modelData.label
                depth: Math.min(modelData.depth, 2)
                leftPadding: folderRows.grouped ? 22 + 24 * depth : [10, 30, 50][depth]
                unread: modelData.count > 0
                // A folder that is not counted has -1.
                count: root.countUnread ? Math.max(0, modelData.count) : 0
                countUnread: root.countUnread
                current: root.isSelected(folderRows.accountData.id, "", modelData.folder)
                onClicked: root.mailboxActivated(folderRows.accountData.id, "", modelData.folder)
                TapHandler {
                    enabled: root.classic
                    acceptedButtons: Qt.RightButton
                    onTapped: eventPoint => root.showFavoriteMenu(parent, folderRows.accountData.id, modelData.folder, eventPoint.position)
                }
            }
        }
    }

    // Favorites. One account: its Inbox; the current row is in the account's own rows, so the
    // list keeps one Tab stop. More accounts: the mailboxes of all accounts, which are in no other
    // place of the tree. Then the folders in `favorites`.
    component FavoriteRows: ColumnLayout {
        id: favoriteRows
        Layout.fillWidth: true
        spacing: 1
        Entry {
            objectName: "favoriteInbox"
            visible: root.single
            text: root.mailboxNames.inbox
            count: root.single ? root.inboxCount(root.accounts[0]) : 0
            countUnread: root.countUnread
            unread: count > 0
            onClicked: root.mailboxActivated(root.accounts[0].id, "inbox", "")
        }
        Repeater {
            model: root.single ? [] : root.unifiedRows
            delegate: Entry {
                required property var modelData
                text: modelData.label
                count: modelData.count
                countUnread: root.countUnread && modelData.key === "inbox"
                countDanger: modelData.danger ?? false
                current: root.isSelected(-1, modelData.key, "")
                onClicked: root.mailboxActivated(-1, modelData.key, "")
            }
        }
        Repeater {
            model: root.favoriteFolders
            delegate: Entry {
                required property var modelData
                objectName: "favoriteFolder"
                text: modelData.row.label
                unread: modelData.row.count > 0
                count: root.countUnread ? Math.max(0, modelData.row.count) : 0
                countUnread: root.countUnread
                onClicked: root.mailboxActivated(modelData.account, "", modelData.row.folder)
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    onTapped: eventPoint => root.showFavoriteMenu(parent, modelData.account, modelData.row.folder, eventPoint.position)
                }
            }
        }
    }

    // The account name's flight to the list (AppShell): how much of the header keeps its space,
    // 0 to 1, and the title hidden while its copy flies. Its parts, for the flight's places.
    property real headerReveal: 1
    property bool titleHidden: false
    readonly property Item titleMark: panelMark
    readonly property Item titleLabel: panelTitle

    contentItem: ColumnLayout {
        opacity: root.island ? 1 : Theme.navOpacity
        spacing: 0

        // The header names the account choice: "All accounts" and the accounts, or the account and
        // its address (its problem in place of the address).
        ColumnLayout {
            objectName: "panelHead"
            visible: !root.tree
            Layout.fillWidth: true
            Layout.leftMargin: 18
            Layout.rightMargin: 18 + root.islandGap
            Layout.topMargin: (14 + root.islandGap) * root.headerReveal
            Layout.preferredHeight: implicitHeight * root.headerReveal
            clip: root.headerReveal < 1
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                opacity: root.titleHidden ? 0 : 1
                spacing: 8
                AccountMark {
                    id: panelMark
                    visible: root.account !== null && !root.single
                    tone: root.account?.tone ?? 1
                    glyph: (root.account?.letter ?? "") !== ""
                    iconPath: root.account?.iconPath ?? ""
                    letter: root.account?.letter ?? ""
                    avatar: root.account?.avatar ?? ""
                }
                Label {
                    id: panelTitle
                    objectName: "panelTitle"
                    Layout.fillWidth: true
                    style: Theme.text.subtitle
                    elide: Text.ElideRight
                    text: root.account ? root.account.name : qsTr("All accounts")
                }
            }
            Label {
                Layout.fillWidth: true
                opacity: root.headerReveal
                style: Theme.text.caption
                color: root.account?.health ? Theme.danger : Theme.fgSubtle
                elide: Text.ElideRight
                text: root.account ? (root.account.health ? root.account.healthText : root.account.address ?? "")
                    : root.accounts.map(a => a.name).join(", ")
            }
        }

        Button {
            id: compose
            objectName: "sidebarCompose"
            visible: root.composeShown
            Layout.fillWidth: !root.fill
            Layout.preferredWidth: root.fill ? Math.min(320, root.availableWidth - 16 - root.islandGap) : -1
            Layout.leftMargin: 8
            Layout.rightMargin: 8 + root.islandGap
            Layout.topMargin: 10
            // 4 px here and 4 px inside the scroll: the first row's focus ring (4 px outside the
            // row) must not touch the scroll's clip.
            Layout.bottomMargin: 4
            enabled: root.contextEnabled
            variant: "primary"
            leading: true
            icon.name: "pencil"
            text: qsTr("Compose")
            kbd: Keymap.hint("mail.compose")
            onClicked: root.composeClicked()
        }

        // .hb-sidebar__scroll: padding 0 8px 8px, gap 1px, with a 24 px fade at its bottom edge.
        Flickable {
            id: scroll
            enabled: root.contextEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: root.composeShown ? 0 : 6 + (root.tree ? 4 + root.islandGap : 0)
            Layout.bottomMargin: root.islandGap
            Layout.rightMargin: root.islandGap
            contentHeight: column.implicitHeight + 16
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: false

            WheelScroller { flickable: scroll }

            Rectangle {
                id: fadeEdge
                parent: scroll
                visible: scroll.contentHeight > scroll.height && !scroll.atYEnd
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 24
                z: 1
                readonly property color ground: root.island ? Theme.island : Theme.navGround
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(fadeEdge.ground, 0) }
                    GradientStop { position: 1; color: fadeEdge.ground }
                }
            }

            ColumnLayout {
                id: column
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 4; leftMargin: 8; rightMargin: 8 }
                spacing: 1

                // All accounts: the Unified Inbox and the mailboxes that span accounts.
                Repeater {
                    model: root.account || root.tree ? [] : root.unifiedRows
                    delegate: Entry {
                        required property var modelData
                        icon.name: modelData.icon
                        text: modelData.label
                        count: modelData.count
                        countUnread: root.countUnread && modelData.key === "inbox"
                        countDanger: modelData.danger ?? false
                        current: root.isSelected(-1, modelData.key, "")
                        onClicked: root.mailboxActivated(-1, modelData.key, "")
                    }
                }

                // One account (chosen in the rail, or the only one): its mailboxes and folders,
                // then the Outbox while it has mail.
                // The classic tree: Favorites, then each account under its address. The groups
                // open and close at once: the rows after them are not in their chain.
                SidebarGroup {
                    objectName: "favoritesGroup"
                    visible: root.tree && root.accounts.length > 0
                    plain: true
                    animate: false
                    flickable: scroll
                    onIsland: root.island
                    text: qsTr("Favorites")
                    open: root.favoritesOpen
                    onToggled: open => root.favoritesOpen = open
                    sourceComponent: FavoriteRows {}
                }
                // A count, not the accounts, as the folder groups below.
                Repeater {
                    model: root.tree ? root.accounts.length : 0
                    delegate: SidebarGroup {
                        id: treeGroup
                        required property int index
                        readonly property var modelData: root.accounts[index] ?? { rows: [] }
                        objectName: "accountGroup"
                        plain: true
                        animate: false
                        flickable: scroll
                        onIsland: root.island
                        text: modelData.health ? modelData.healthText : modelData.address || modelData.name || ""
                        count: modelData.unread ?? 0
                        open: !root.closedAccounts[modelData.id]
                        onToggled: open => root.closedAccounts = Object.assign({}, root.closedAccounts, { [modelData.id]: !open })
                        sourceComponent: AccountRows { accountData: treeGroup.modelData }
                    }
                }
                AccountRows {
                    visible: root.account !== null && !root.tree
                    accountData: root.account
                }
                Entry {
                    visible: root.account !== null && (root.single || !root.tree) && root.outbox.count > 0
                    icon.name: "clock"
                    text: qsTr("Outbox")
                    count: root.outbox.count
                    countDanger: root.outbox.failed
                    current: root.selectedKey === "outbox"
                    onClicked: root.mailboxActivated(root.selectedAccount, "outbox", "")
                }
                Entry {
                    visible: root.account !== null && (root.single || !root.tree) && (root.outbox.scheduled ?? 0) > 0
                    icon.name: "calendar"
                    text: qsTr("Scheduled")
                    count: root.outbox.scheduled ?? 0
                    current: root.selectedKey === "scheduled"
                    onClicked: root.mailboxActivated(root.selectedAccount, "scheduled", "")
                }

                // All accounts: each account's folders in a group that opens and closes (S11).
                SectionLabel {
                    visible: !root.account && !root.tree && root.accounts.some(a => a.rows.some(row => row.folder !== ""))
                    text: qsTr("Folders")
                }
                // A count, not the accounts: the shell builds `accounts` again on each toggle and
                // each new mail, and a list model would make every group again, in its end state,
                // with no motion.
                Repeater {
                    id: groups
                    model: root.account || root.tree ? 0 : root.accounts.length
                    delegate: SidebarGroup {
                        id: accountGroup
                        required property int index
                        readonly property var modelData: root.accounts[index] ?? { rows: [] }
                        readonly property var folders: modelData.rows.filter(row => row.folder !== "")
                        visible: folders.length > 0
                        previous: index > 0 ? groups.itemAt(index - 1) : null
                        flickable: scroll
                        onIsland: root.island
                        animate: root.visible
                        text: modelData.name
                        tone: modelData.tone
                        iconPath: modelData.iconPath ?? ""
                        letter: modelData.letter ?? ""
                        avatar: modelData.avatar ?? ""
                        open: modelData.open ?? false
                        // The Inbox is not under the head, so no mail counts twice.
                        // A folder that is not counted has -1.
                        count: folders.reduce((n, row) => n + Math.max(0, row.count), 0)
                        onToggled: (open, all) => {
                            if (!all) return root.accountToggled(index, open)
                            for (let i = 0; i < root.accounts.length; i++) root.accountToggled(i, open)
                        }
                        sourceComponent: FolderRows { accountData: accountGroup.modelData; grouped: true }
                    }
                }
            }
        }
    }
}
