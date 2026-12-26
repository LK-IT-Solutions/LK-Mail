import QtQuick
import QtQuick.Layouts
import Hyperbox.Ui
import "support"

// Run by crates/app/tests/qml.rs. Sidebar with `classic` (the Classic density): the head is the
// account's address on one line, the rows have no icon, and no "Folders" label is between the
// mailboxes and the folders. `composeShown: false` takes the Compose button away. Without
// `classic` the sidebar has all of them.
Item {
    id: test
    readonly property bool busy: driver.busy
    width: 640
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
    function words(item, text) { return all(item, i => i.text === text && i.style !== undefined && i.visible) }

    readonly property var accounts: [{ id: 1, name: "Example", address: "lina@example.com", open: true, unread: 3, rows: [
        { key: "inbox", folder: "", label: "Inbox", icon: "inbox", depth: 0, count: 3 },
        { key: "sent", folder: "", label: "Sent", icon: "send", depth: 0, count: -1 },
        { key: "", folder: "Clients", label: "Clients", icon: "folder", depth: 0, count: 2 }
    ] }]

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Sidebar {
            id: classic
            Layout.preferredWidth: 320
            Layout.fillHeight: true
            classic: true
            composeShown: false
            countUnread: true
            accounts: test.accounts
            selectedAccount: 1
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
            { what: "both sidebars show their rows", until: () => words(classic, "Clients").length === 1 && words(usual, "Clients").length === 1,
              then: () => {
                  check(shown(classic, "sideMark").length === 0, "a classic row has no icon: " + shown(classic, "sideMark").length)
                  check(shown(usual, "sideMark").length === 3, "a usual row has its icon: " + shown(usual, "sideMark").length)
                  check(shown(classic, "sidebarCompose").length === 0, "no Compose button with composeShown false")
                  check(shown(usual, "sidebarCompose").length === 1, "the usual sidebar has Compose")
                  check(named(classic, "panelTitle")[0].text === "lina@example.com", "the classic head is the address: " + named(classic, "panelTitle")[0].text)
                  check(shown(classic, "panelCaption").length === 0, "no second line under the classic head")
                  check(named(usual, "panelTitle")[0].text === "Example", "the usual head is the name")
                  check(shown(usual, "panelCaption").length === 1, "the usual head has the address under it")
                  check(words(classic, "Folders").length === 0, "no Folders label in the classic sidebar")
                  check(words(usual, "Folders").length === 1, "the usual sidebar has the Folders label")
              } }
        ]
    }
}
