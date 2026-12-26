import QtQuick
import QtQuick.Layouts
import Hyperbox.Ui
import "support"

// Run by crates/app/tests/qml.rs. ListPane gives up parts of its head to another part of the
// window: with `searchHost` the search field is in that item and fills it, and the pane keeps no
// room for it; with `titleVisible: false` the title's row goes. Without them the pane is as
// before, and the field comes back when the host goes.
Item {
    id: test
    readonly property bool busy: driver.busy
    width: 900
    height: 420

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function named(item, name) {
        for (const c of item.children) {
            if (c.objectName === name) return c
            const found = named(c, name)
            if (found) return found
        }
        return null
    }
    function rowsTop(pane) { return pane.listView.mapToItem(pane, 0, 0).y }
    property real hostedTop: 0
    function inside(item, ancestor) {
        for (let p = item.parent; p; p = p.parent) if (p === ancestor) return true
        return false
    }

    Item {
        id: host
        anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
        width: 300
        height: 32
    }
    RowLayout {
        anchors { fill: parent; topMargin: 40 }
        spacing: 0
        ListPane {
            id: classic
            Layout.preferredWidth: 420
            Layout.fillHeight: true
            title: "Inbox"
            count: "3 unread"
            refreshAvailable: true
            viewOptions: true
            titleVisible: false
            searchHost: host
        }
        ListPane {
            id: usual
            Layout.preferredWidth: 420
            Layout.fillHeight: true
            title: "Inbox"
            count: "3 unread"
            refreshAvailable: true
            viewOptions: true
        }
    }

    StepDriver {
        id: driver
        steps: [
            { what: "the field is in its host, and the title's row is gone",
              until: () => classic.search.width === host.width && usual.search.width > 0,
              then: () => {
                  check(classic.search.parent === host && classic.search.height === host.height, "the field fills the host")
                  check(!named(classic, "listTitleRow").visible, "no title row")
                  check(!classic.viewButton.visible, "the View options button went with the row")
                  const parts = classic.places().parts
                  check(parts.search === undefined && parts.title === undefined, "the pane has no place for them: " + Object.keys(parts))
                  check(inside(usual.search, usual) && named(usual, "listTitleRow").visible, "the usual pane has both")
                  const there = usual.places().parts
                  check(there.search !== undefined && there.title !== undefined, "and a place for each: " + Object.keys(there))
                  check(rowsTop(classic) < rowsTop(usual), "the rows start higher with no head")
                  test.hostedTop = rowsTop(classic)
                  classic.searchHost = null
              } },
            { what: "with no host the field is in the pane again, and takes its room there",
              until: () => inside(classic.search, classic) && classic.search.width > 0 && rowsTop(classic) > test.hostedTop,
              then: () => check(classic.places().parts.search !== undefined, "the pane has its place again") }
        ]
    }
}
