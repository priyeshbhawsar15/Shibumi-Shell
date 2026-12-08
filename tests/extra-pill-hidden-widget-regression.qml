import QtQuick
import Quickshell
import "core" as Core

// Personal fork: BarSection draws a background pill behind each extra widget.
// A widget that hides itself (Omarchy's MV7+ panel while no MV7+ is plugged
// in) must leave neither a pill nor a gap, and must come back when it shows.
ShellRoot {
  id: root

  property var failures: []

  QtObject {
    id: stubBar
    property bool vertical: false
    property int barSize: 28
    property var visualTokens: ({})
    property var shell: null
  }

  Window {
    width: 400
    height: 60
    visible: true

    Core.BarSection {
      id: section
      bar: stubBar
      region: "right-extra"
      entries: [{ id: "test.shown", width: 40 }, { id: "test.hidden", width: 0 }]
    }
  }

  function check(condition, message) {
    if (!condition) failures.push(message)
  }

  function slotItems() {
    const row = section.contentItem
    const items = []
    for (let i = 0; i < row.children.length; ++i)
      if (row.children[i].modelData !== undefined) items.push(row.children[i])
    return items
  }

  function pillOf(item) {
    for (let i = 0; i < item.children.length; ++i)
      if (item.children[i].border !== undefined) return item.children[i]
    return null
  }

  function slotOf(item) {
    for (let i = 0; i < item.children.length; ++i)
      if (item.children[i].testWidth !== undefined) return item.children[i]
    return null
  }

  Timer {
    id: phaseOne
    interval: 200
    running: true
    onTriggered: {
      const items = root.slotItems()
      root.check(items.length === 2, "expected two slot items, got " + items.length)
      const shown = items[0], hidden = items[1]
      root.check(root.pillOf(shown).visible && shown.width > 0,
        "a visible widget lost its pill")
      root.check(!root.pillOf(hidden).visible || hidden.width === 0,
        "a hidden widget still draws a pill")
      root.check(hidden.width === 0, "a hidden widget still takes width " + hidden.width)
      root.check(section.implicitWidth === shown.width,
        "section width " + section.implicitWidth + " includes a hidden widget")
      root.slotOf(hidden).testWidth = 30
      phaseTwo.start()
    }
  }

  Timer {
    id: phaseTwo
    interval: 200
    onTriggered: {
      const hidden = root.slotItems()[1]
      root.check(hidden.width > 0 && root.pillOf(hidden).visible,
        "a widget that shows again did not get its pill back")
      if (root.failures.length === 0)
        console.log("extra pill hidden widget regression passed")
      else
        console.log("FAILED: " + root.failures.join("; "))
      Qt.quit()
    }
  }
}
