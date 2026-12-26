import QtQuick
import QtQuick.Layouts
import Hyperbox.Ui
import "support"

// Run by crates/app/tests/qml.rs. MessageCard with `actionLabels` (the Classic density): Reply,
// Reply all and Forward show with their words while the card is 560 px wide or more, and as icons
// in a narrower card. Forward says `forwardClicked()`. Without `actionLabels` the card has Reply
// and Reply all as icons and no Forward. A sidebar count of unread threads is in the accent.
Item {
    id: test
    readonly property bool busy: driver.busy
    width: 900
    height: 400
    property int forwards: 0

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function find(item, match) {
        for (const c of item.children) {
            if (match(c)) return c
            const found = find(c, match)
            if (found) return found
        }
        return null
    }
    function named(item, name) { return find(item, i => i.objectName === name) }
    function shown(item, name) { return named(item, name)?.visible === true }

    ColumnLayout {
        anchors { fill: parent; margins: 20 }
        spacing: 8
        MessageCard {
            id: card
            Layout.preferredWidth: 800
            from: "Lina Haddad"
            time: "09:41"
            canReplyAll: true
            actionLabels: true
            onForwardClicked: test.forwards++
        }
        MessageCard {
            id: plain
            Layout.preferredWidth: 800
            from: "Omar Farouk"
            time: "09:42"
            canReplyAll: true
        }
        SidebarItem {
            id: unreadCount
            Layout.preferredWidth: 240
            text: "Inbox"
            count: 3
            countUnread: true
        }
        SidebarItem {
            id: newCount
            Layout.preferredWidth: 240
            text: "Inbox"
            count: 3
        }
    }

    StepDriver {
        id: driver
        steps: [
            { what: "a wide card shows the words", until: () => shown(card, "messageForwardButton") && shown(plain, "messageReplyButton"),
              then: () => {
                  const reply = named(card, "messageReplyButton")
                  const forward = named(card, "messageForwardButton")
                  check(reply.labelled && reply.width > Theme.controlSm, "Reply has its word: " + reply.width)
                  check(forward.labelled && forward.width > Theme.controlSm, "Forward has its word: " + forward.width)
                  check(find(forward, i => i.text === "Forward" && i.style !== undefined) !== null, "the word is on the button")
                  check(!shown(plain, "messageForwardButton"), "no Forward without actionLabels")
                  check(named(plain, "messageReplyButton").width === Theme.controlSm, "Reply is an icon without actionLabels")
                  forward.clicked()
                  check(test.forwards === 1, "Forward says forwardClicked")
                  card.Layout.preferredWidth = 480
              } },
            { what: "a narrow card shows the icons", until: () => card.width === 480 && !named(card, "messageReplyButton").labelled,
              then: () => {
                  check(named(card, "messageReplyButton").width === Theme.controlSm, "Reply is an icon in a narrow card")
                  check(shown(card, "messageForwardButton") && named(card, "messageForwardButton").width === Theme.controlSm, "Forward stays, as an icon")
                  const figure = item => find(item, i => i.text === "3" && i.font !== undefined)
                  check(Qt.colorEqual(figure(unreadCount).color, Theme.accent) && figure(unreadCount).font.weight === 600, "an unread count is in the accent at 600")
                  check(Qt.colorEqual(figure(newCount).color, Theme.fgSubtle) && figure(newCount).font.weight === 400, "a count of new mail is subtle at 400")
              } }
        ]
    }
}
