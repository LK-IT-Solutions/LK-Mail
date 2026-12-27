import QtQuick
import Hyperbox.Ui
import "support"

// Run by crates/app/tests/qml.rs. ThreadRow's Classic density: the row is row-classic high, with
// the sender, the subject and the snippet on three lines beside the avatar; the time is beside the
// subject. An unread thread has a bar in the accent in place of the dot, and its subject is in
// the accent. A line is under the row until the row's fill shows. Compact has none of this.
Item {
    id: test
    readonly property bool busy: driver.busy
    width: 600
    height: 400

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function find(item, match) {
        if (match(item)) return item
        for (const child of item.children) {
            const hit = find(child, match)
            if (hit) return hit
        }
        return null
    }
    function named(item, name) { return find(item, i => i.objectName === name) }
    function labelled(item, text) { return find(item, i => i.text === text && i.elide !== undefined) }
    // The sender's avatar (an account mark has one of its own).
    function avatar() { return find(row, i => i.photoSource !== undefined && i.name === row.from) }
    function lineTop(item) { return item.mapToItem(row, 0, 0).y }

    Column {
        width: 600
        ThreadRow {
            id: row
            width: 600
            density: "classic"
            from: "Lina Haddad"
            subject: "Flight change"
            snippet: "The 14:05 flight moved to 16:40"
            time: "09:41"
            unread: true
            oneAccount: true
        }
    }

    StepDriver {
        id: driver
        steps: [
            { what: "a classic row has three lines", until: () => named(row, "rowSnippetLine") !== null,
              then: () => {
                  const sender = labelled(row, "Lina Haddad")
                  const subject = labelled(row, "Flight change")
                  const snippet = named(row, "rowSnippetLine")
                  const time = labelled(row, "09:41")
                  check(row.height === Theme.rowClassic, "the row is row-classic high: " + row.height)
                  check(snippet.text === row.snippet && snippet.visible, "the snippet has its own line")
                  check(lineTop(sender) < lineTop(subject) && lineTop(subject) + subject.height <= lineTop(snippet), "sender, subject, snippet from the top: "
                      + [lineTop(sender), lineTop(subject), lineTop(snippet)])
                  check(avatar() !== null && avatar().size === 32 && avatar().x + avatar().width <= sender.mapToItem(avatar().parent, 0, 0).x, "the avatar is before the text")
                  check(Math.abs(lineTop(time) + time.height / 2 - lineTop(subject) - subject.height / 2) <= 2, "the time is beside the subject")
                  check(named(row, "rowUnreadBar").visible, "an unread thread has the bar")
                  check(Qt.colorEqual(subject.color, Theme.accent), "an unread subject is in the accent")
                  check(find(row, i => i.width === 8 && i.height === 8 && i.radius === 4 && i.visible) === null, "no unread dot")
                  check(row.nameWeight === 600, "an unread thread is bold")
                  row.automated = true
                  check(row.nameWeight === 600 && Qt.colorEqual(subject.color, Theme.accent) && Qt.colorEqual(sender.color, Theme.fg),
                        "an unread automated message is bold too")
                  row.automated = false
                  row.unread = false
              } },
            { what: "a read thread has no bar", until: () => !named(row, "rowUnreadBar").visible,
              then: () => {
                  check(!Qt.colorEqual(labelled(row, "Flight change").color, Theme.accent), "a read subject is not in the accent")
                  check(row.nameWeight === 400, "a read thread is not bold")
                  row.density = "compact"
              } },
            { what: "compact stays one line", until: () => row.height === Theme.rowCompact,
              then: () => {
                  check(named(row, "rowSnippetLine") === null && named(row, "rowUnreadBar") === null, "no third line and no bar in compact")
                  check(avatar() !== null, "compact has the avatar")
              } }
        ]
    }
}
