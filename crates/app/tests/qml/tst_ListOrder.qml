import QtQuick
import QtTest
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"

// Run by crates/app/tests/qml.rs. The order of the list on the demo engine, with the Classic
// density: the button at the end of the tab row turns the list around. The oldest thread is
// then first, the date groups are in the other order, the view counts as changed, and the list
// shows its start. A second click gives back newest first.
Item {
    id: test
    readonly property bool busy: driver.busy
    readonly property var pane: shell.listPane
    readonly property var view: shell.listPane.listView
    readonly property var options: shell.listOptions
    TestEvent { id: input }
    QtObject { id: fakeWindow; signal closing(var event); function close() {} }
    Component.onCompleted: shell.compose.window = fakeWindow
    AppShell { id: shell; anchors.fill: parent; density: "classic" }

    function find(item, predicate) {
        if (!item || !item.visible) return null
        if (predicate(item)) return item
        for (const child of item.children) {
            const result = find(child, predicate)
            if (result) return result
        }
        return null
    }
    function click(item) {
        check(item !== null, "a control to click")
        if (item) input.mouseClick(item, item.width / 2, item.height / 2, Qt.LeftButton, Qt.NoModifier, -1)
    }
    function check(ok, detail) { if (!ok) console.error("FAIL: " + detail) }
    readonly property var button: find(pane, c => c.objectName === "listOrder")
    // The threads of the rows, top to bottom (the ThreadId role).
    function threads() {
        const out = []
        for (let i = 0; i < view.count; i++) out.push(shell.threads.data(shell.threads.index(i, 0), 0x0100))
        return out
    }
    function groups() { return pane.groups.map(g => g.key).join(" ") }
    property var newest: []
    property string newestGroups: ""

    StepDriver {
        id: driver
        steps: [
            { what: "the list is ready, newest first, in groups by date",
              until: () => shell.threads.threadCount === 16 && view.count === 16 && button !== null && pane.groups.length > 1,
              then: () => {
                  check(button.text === "Newest first" && !options.oldestFirst, "the button names the order: " + button.text)
                  check(!pane.viewModified, "the default view")
                  test.newest = threads()
                  test.newestGroups = groups()
                  check(test.newestGroups.startsWith("today"), "Today is the first group: " + test.newestGroups)
                  click(button)
              } },
            { what: "a click turns the list around",
              until: () => options.oldestFirst && view.count === 16 && threads()[0] === test.newest[15],
              then: () => {
                  check(threads().join(" ") === test.newest.slice().reverse().join(" "), "the same threads in the other order: " + threads())
                  check(groups() === test.newestGroups.split(" ").reverse().join(" "), "the groups in the other order: " + groups())
                  check(button.text === "Oldest first", "the button names the new order: " + button.text)
                  check(pane.viewModified, "the view counts as changed")
              } },
            { what: "the list shows its start", until: () => view.atYBeginning,
              then: () => click(button) },
            { what: "a second click gives back newest first",
              until: () => !options.oldestFirst && view.count === 16 && threads()[0] === test.newest[0],
              then: () => {
                  check(threads().join(" ") === test.newest.join(" "), "the first order again: " + threads())
                  check(groups() === test.newestGroups, "the first groups again: " + groups())
                  check(!pane.viewModified, "the default view again")
              } }
        ]
    }
}
