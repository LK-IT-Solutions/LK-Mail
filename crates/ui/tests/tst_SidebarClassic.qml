import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import Hyperbox.Ui
import "support"

// Run by crates/app/tests/qml.rs. Sidebar with `classic` (the Classic density) is a folder tree:
// the rows have no icon, no "Folders" label is between the mailboxes and the folders, the panel
// has no head, Favorites is the first group (the Inbox and the folders in `favorites`), and each
// account is a group under its address. With more accounts Favorites has the mailboxes of all
// accounts. A group's head closes and opens it. The folder menu says `favoriteToggled`.
// `composeShown: false` takes the Compose button away. Without `classic` the sidebar is as before.
Item {
    id: test
    readonly property bool busy: driver.busy
    width: 960
    height: 520

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function all(item, match, out = []) {
        for (const c of item.children) {
            if (match(c)) out.push(c)
            all(c, match, out)
        }
        return out
    }
    function named(item, name) { return all(item, i => i.objectName === name) }
    function shown(item, name) { return named(item, name).filter(i => i.visible) }
    // A popup's items are under the window's overlay, not under the sidebar.
    function menuItems() { return all(test.T.Overlay.overlay, i => i.objectName === "favoriteMenuItem") }
    function words(item, text) { return all(item, i => i.text === text && i.style !== undefined && i.visible) }

    property var toggled: []
    readonly property var accounts: [{ id: 1, name: "Example", address: "lina@example.com", open: true, unread: 3, rows: [
        { key: "inbox", folder: "", label: "Inbox", icon: "inbox", depth: 0, count: 3 },
        { key: "sent", folder: "", label: "Sent", icon: "send", depth: 0, count: -1 },
        { key: "", folder: "Clients", label: "Clients", icon: "folder", depth: 0, count: 2 }
    ] }]

    readonly property var two: accounts.concat([{ id: 2, name: "Work", address: "omar@example.com", open: true, unread: 1, rows: [
        { key: "inbox", folder: "", label: "Inbox", icon: "inbox", depth: 0, count: 1 },
        { key: "", folder: "Bills", label: "Bills", icon: "folder", depth: 0, count: 0 }
    ] }])

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Sidebar {
            id: classic
            Layout.preferredWidth: 320
            Layout.fillHeight: true
            classic: true
            composeShown: false
            favorites: [{ account: 1, folder: "Clients" }]
            onFavoriteToggled: (account, folder, on) => test.toggled.push([account, folder, on].join("/"))
            countUnread: true
            accounts: test.accounts
            selectedAccount: 1
        }
        Sidebar {
            id: many
            Layout.preferredWidth: 320
            Layout.fillHeight: true
            classic: true
            composeShown: false
            favorites: [{ account: 2, folder: "Bills" }]
            countUnread: true
            accounts: test.two
            unified: 4
            selectedAccount: -1
            selectedKey: "inbox"
        }
        Sidebar {
            id: usual
            Layout.preferredWidth: 320
            Layout.fillHeight: true
            countUnread: true
            accounts: test.accounts
            selectedAccount: 1
        }
    }

    StepDriver {
        id: driver
        steps: [
            { what: "both sidebars show their rows", until: () => words(classic, "Clients").length === 2 && words(usual, "Clients").length === 1,
              then: () => {
                  check(shown(classic, "sideMark").length === 0, "a classic row has no icon: " + shown(classic, "sideMark").length)
                  check(shown(usual, "sideMark").length === 3, "a usual row has its icon: " + shown(usual, "sideMark").length)
                  check(shown(classic, "sidebarCompose").length === 0, "no Compose button with composeShown false")
                  check(shown(usual, "sidebarCompose").length === 1, "the usual sidebar has Compose")
                  check(shown(classic, "panelHead").length === 0, "the tree has no head in the panel")
                  check(shown(usual, "panelHead").length === 1 && named(usual, "panelTitle")[0].text === "Example", "the usual head is the name")
                  check(shown(classic, "favoritesGroup").length === 1 && shown(usual, "favoritesGroup").length === 0, "only the tree has Favorites")
                  check(words(classic, "lina@example.com").length === 1, "the address is the account group's head")
                  const before = shown(classic, "groupChevronBefore")
                  check(before.length === 2 && before[1].mapToItem(classic, 0, 0).x < words(classic, "lina@example.com")[0].mapToItem(classic, 0, 0).x,
                        "a tree group's chevron is before its name: " + before.length)
                  check(shown(usual, "groupChevronBefore").length === 0, "the usual sidebar has no such chevron")
                  check(shown(classic, "favoriteInbox").length === 1, "Favorites has the Inbox")
                  check(shown(classic, "favoriteFolder").length === 1 && shown(classic, "favoriteFolder")[0].text === "Clients", "Favorites has the chosen folder")
                  check(words(classic, "Folders").length === 0, "no Folders label in the classic sidebar")
                  check(words(usual, "Folders").length === 1, "the usual sidebar has the Folders label")
                  // More accounts: a group for each, and the mailboxes of all accounts in Favorites.
                  check(shown(many, "panelHead").length === 0, "more accounts: no head in the panel")
                  check(shown(many, "accountGroup").length === 2, "a group for each account: " + shown(many, "accountGroup").length)
                  check(words(many, "lina@example.com").length === 1 && words(many, "omar@example.com").length === 1, "each group's head is its address")
                  check(shown(many, "favoriteInbox").length === 0 && words(many, "Unified Inbox").length === 1, "Favorites has the Unified Inbox, once")
                  check(words(many, "Inbox").length === 2, "each account has its Inbox: " + words(many, "Inbox").length)
                  check(shown(many, "favoriteFolder").length === 1 && shown(many, "favoriteFolder")[0].text === "Bills", "a favorite of the second account")
                  named(classic, "accountGroup")[0].head.clicked()
              } },
            { what: "the account's head closes its rows", until: () => classic.closedAccounts[1] === true && words(classic, "Sent").length === 0,
              then: () => {
                  check(shown(classic, "favoriteInbox").length === 1, "Favorites stays open")
                  named(classic, "accountGroup")[0].head.clicked()
              } },
            { what: "the head opens the rows again", until: () => !classic.closedAccounts[1] && words(classic, "Sent").length === 1,
              then: () => {
                  // Clients is a favorite: its menu takes it away. Sent is no folder, so the tree's
                  // other folder row is Clients too.
                  classic.showFavoriteMenu(shown(classic, "favoriteFolder")[0], 1, "Clients", Qt.point(4, 4))
              } },
            { what: "the folder menu shows", until: () => classic.folderMenuOpen,
              then: () => menuItems()[0].triggered() },
            { what: "the menu says that Clients leaves Favorites", until: () => test.toggled.length === 1,
              then: () => check(test.toggled[0] === "1/Clients/false", "favoriteToggled: " + test.toggled[0]) }
        ]
    }
}
