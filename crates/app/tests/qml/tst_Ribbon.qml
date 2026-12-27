import QtQuick
import QtTest
import Hyperbox
import Hyperbox.Ui
import "../../../ui/tests/support"

// Run by crates/app/tests/qml.rs. The ribbon (Ribbon.qml) alone: every command of every tab says
// its id on a click, a command with nothing to act on is disabled and says nothing, the tabs
// change the groups, the title row starts with the brand mark, its search box gives its place to a search field, and the
// collapse button and a tab of a collapsed ribbon ask for the change.
Item {
    id: test
    width: 1200
    height: 240
    readonly property bool busy: driver.busy

    function check(ok, what) {
        if (!ok) console.error("FAIL: " + what)
    }
    function findBy(item, match) {
        for (const c of item.children) {
            if (c.visible && match(c)) return c
            const found = findBy(c, match)
            if (found) return found
        }
        return null
    }
    function command(id) { return findBy(ribbon, c => c.objectName === "ribbon_" + id) }
    function tab(label) { return findBy(ribbon, c => c.clicked !== undefined && c.text === label && !c.objectName) }
    function click(item) {
        check(item !== null, "a control to click")
        if (item) events.mouseClick(item, item.width / 2, item.height / 2, Qt.LeftButton, Qt.NoModifier, -1)
    }
    // Clicks each command and returns what the ribbon said.
    function clickAll(ids) {
        seen = []
        for (const id of ids) click(command(id))
        return seen.join(" ")
    }
    TestEvent { id: events }

    property var seen: []
    property var asked: []
    readonly property var home: ["compose", "delete", "archiveKey", "spam", "reply", "replyAll", "forward", "move", "readKey", "starKey", "search", "refresh"]
    readonly property var view: ["sidebar", "readingPane", "fullView", "calendar", "palette", "settings"]
    readonly property var help: ["shortcuts", "report", "about"]

    Ribbon {
        id: ribbon
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: implicitHeight
        hasTarget: true
        single: true
        onTriggered: id => test.seen = test.seen.concat([id])
        onCollapseRequested: collapsed => test.asked = test.asked.concat([collapsed])
    }

    StepDriver {
        id: driver
        steps: [
            { what: "Home shows its commands, and each says its id",
              until: () => test.command("compose") !== null,
              then: () => {
                  check(test.home.every(id => test.command(id) !== null), "every Home command shows")
                  check(test.command("sidebar") === null, "the View commands do not show on Home")
                  check(test.clickAll(test.home) === test.home.join(" "), "each Home command says its id: " + test.seen.join(" "))
                  check(test.command("delete").activeFocus === false, "a command takes no keyboard focus")
              } },
            { what: "with no thread only New message and Search work",
              then: () => {
                  ribbon.hasTarget = false
                  ribbon.single = false
                  check(test.clickAll(test.home) === "compose search refresh", "the thread commands are disabled: " + test.seen.join(" "))
                  ribbon.canRefresh = false
                  check(test.clickAll(test.home) === "compose search", "with no account there is nothing to check: " + test.seen.join(" "))
                  ribbon.canRefresh = true
                  check(!test.command("reply").enabled && !test.command("delete").enabled, "Reply and Delete are disabled")
              } },
            { what: "a selection has no reply; one thread in Spam has no Spam; no Reply all where it cannot be",
              then: () => {
                  ribbon.hasTarget = true
                  check(test.clickAll(test.home) === "compose delete archiveKey spam move readKey starKey search refresh", "a selection: " + test.seen.join(" "))
                  ribbon.single = true
                  ribbon.inSpam = true
                  ribbon.canReplyAll = false
                  check(test.clickAll(test.home) === "compose delete archiveKey reply forward move readKey starKey search refresh", "in Spam, one recipient: " + test.seen.join(" "))
                  ribbon.inSpam = false
                  ribbon.canReplyAll = true
              } },
            { what: "View shows its commands",
              then: () => test.click(test.tab(qsTr("View"))) },
            { until: () => test.command("sidebar") !== null && test.command("compose") === null,
              then: () => {
                  check(ribbon.tab === "view", "the tab is View")
                  check(test.clickAll(test.view) === test.view.join(" "), "each View command says its id: " + test.seen.join(" "))
                  ribbon.fullViewAvailable = false
                  check(test.clickAll(["fullView"]) === "", "Full view is disabled in a window with no room for it")
                  ribbon.fullViewAvailable = true
              } },
            { what: "Help shows its commands",
              then: () => test.click(test.tab(qsTr("Help"))) },
            { until: () => test.command("shortcuts") !== null && test.command("sidebar") === null,
              then: () => check(test.clickAll(test.help) === test.help.join(" "), "each Help command says its id: " + test.seen.join(" ")) },
            { what: "the search in the title row says search, and takes no keyboard focus",
              then: () => {
                  const box = test.findBy(ribbon, c => c.objectName === "ribbonSearch")
                  const before = test.seen.length
                  test.click(box)
                  check(test.seen.length === before + 1 && test.seen[before] === "search", "it says search: " + test.seen.slice(before).join(" "))
                  check(box.activeFocus === false, "the search box takes no keyboard focus")
                  check(box.mapToItem(ribbon, 0, box.height).y <= ribbon.titleRowHeight, "it is in the title row")
                  const row = test.findBy(ribbon, c => c.objectName === "ribbonTitleRow")
                  check(ribbon.titleOnPrimary === (Theme.primary.hslLightness < 0.5), "the row knows if the primary color is dark")
                  check(Qt.colorEqual(row.color, ribbon.titleOnPrimary ? Theme.primary : Theme.surfaceSelected), "the row's color: " + row.color)
                  // A search field that another part puts in the slot takes the button's place.
                  const slot = ribbon.searchSlot
                  const brand = test.findBy(ribbon, c => c.objectName === "ribbonBrand")
                  check(brand !== null && brand.width === 20 && brand.height === 20, "the brand mark shows at the title row's start")
                  check(brand !== null && brand.x + brand.width < slot.x, "the search is clear of the brand mark")
                  check(slot.width === box.width && slot.height === box.height, "the button fills the slot")
                  ribbon.brandShown = false
                  check(test.findBy(ribbon, c => c.objectName === "ribbonBrand") === null, "no mark in the row where Main shows it in the corner")
                  ribbon.brandShown = true
                  ribbon.searchHosted = true
                  check(test.findBy(ribbon, c => c.objectName === "ribbonSearch") === null, "no button with a search field in the slot")
                  ribbon.searchHosted = false
              } },
            { what: "the collapse button asks to collapse",
              then: () => {
                  const full = ribbon.implicitHeight
                  test.click(test.findBy(ribbon, c => c.objectName === "ribbonCollapse"))
                  check(test.asked.length === 1 && test.asked[0] === true, "it asks once: " + test.asked.join(" "))
                  ribbon.collapsed = true
                  check(ribbon.implicitHeight < full && ribbon.implicitHeight > ribbon.titleRowHeight + ribbon.tabRowHeight, "only the title row, the tab row and the rule keep their height")
              } },
            { what: "a collapsed ribbon shows no command, and a tab asks to open it",
              until: () => test.command("shortcuts") === null,
              then: () => {
                  test.click(test.tab(qsTr("Home")))
                  check(test.asked.length === 2 && test.asked[1] === false, "the tab asks to open: " + test.asked.join(" "))
                  check(ribbon.tab === "home", "and shows its own groups")
              } },
        ]
    }
}
