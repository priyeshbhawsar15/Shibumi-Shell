pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Commons as Commons
import "MonitorPolicy.js" as PersonalConfig

Item {
  id: root

  required property var bar
  property string region: ""
  property string screenName: ""
  property var entries: []
  // Zero means unconstrained, as it does for WidgetSlot.
  property real availableWidth: 0
  readonly property Item contentItem: content.item
  readonly property var stateService: bar && bar.shell
    && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor("hancore.shibumi.state") : null
  readonly property var stateConfig: stateService && stateService.config
    ? stateService.config : ({})

  readonly property bool isSideMonitor: {
    const name = String(root.screenName || "")
    if (name === "") return false
    const monitors = Hyprland.monitors ? (Hyprland.monitors.values || []) : []
    return PersonalConfig.isSecondaryMonitor(monitors, name,
      String((stateConfig.presentation || {}).mainMonitorDescription || ""))
  }

  readonly property bool isCenter: root.region.indexOf("center") >= 0

  visible: (!isSideMonitor || isCenter) && entries.length > 0
  implicitWidth: contentItem ? contentItem.implicitWidth : 0
  implicitHeight: contentItem ? contentItem.implicitHeight : 0
  width: implicitWidth
  height: implicitHeight

  Loader {
    id: content
    sourceComponent: root.bar.vertical ? verticalList : horizontalList
  }

  Component {
    id: horizontalList

    Row {
      spacing: root.isCenter ? 0 : Commons.Style.space(6)

      Repeater {
        model: root.entries

        Item {
          id: slotItem
          required property var modelData

          // A widget can hide itself (Omarchy's MV7+ panel while no MV7+ is
          // connected). Collapse to zero width so Row skips it: no pill and
          // no gap. Don't bind `visible` here, or the hidden widget's own
          // visible would read false and it could never show again.
          readonly property bool hasContent: widgetSlot.implicitWidth > 0
          implicitWidth: !hasContent ? 0
            : root.isCenter
            ? widgetSlot.implicitWidth
            : widgetSlot.implicitWidth + Commons.Style.space(6)
          implicitHeight: root.isCenter
            ? widgetSlot.implicitHeight
            : Math.min(root.bar ? root.bar.barSize : 28, 28)
          anchors.verticalCenter: parent.verticalCenter

          // Solid background pill for non-center extra widgets (e.g. hyprmoncfg)
          Rectangle {
            anchors.fill: parent
            visible: !root.isCenter && slotItem.hasContent
            radius: root.bar && root.bar.visualTokens
              && root.bar.visualTokens.pillRadius !== undefined
              ? root.bar.visualTokens.pillRadius : Commons.Style.space(12)
            color: Commons.Color.background
            border.width: 1
            border.color: root.bar && root.bar.visualTokens
              && root.bar.visualTokens.islandBorder !== undefined
              ? root.bar.visualTokens.islandBorder
              : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.16)
          }

          WidgetSlot {
            id: widgetSlot
            anchors.centerIn: parent
            bar: root.bar
            entry: slotItem.modelData
            availableWidth: root.availableWidth
            region: root.region
            screenName: root.screenName
          }
        }
      }
    }
  }

  Component {
    id: verticalList

    Column {
      spacing: root.isCenter ? 0 : Commons.Style.space(6)

      Repeater {
        model: root.entries

        Item {
          id: vSlotItem
          required property var modelData

          readonly property bool hasContent: vWidgetSlot.implicitHeight > 0
          implicitWidth: !hasContent ? 0 : root.bar ? root.bar.barSize : 28
          implicitHeight: !hasContent ? 0
            : vWidgetSlot.implicitHeight + Commons.Style.space(6)

          Rectangle {
            anchors.fill: parent
            visible: !root.isCenter && vSlotItem.hasContent
            radius: Commons.Style.space(12)
            color: Commons.Color.background
            border.width: 1
            border.color: root.bar && root.bar.visualTokens
              && root.bar.visualTokens.islandBorder !== undefined
              ? root.bar.visualTokens.islandBorder
              : Qt.rgba(Commons.Color.foreground.r, Commons.Color.foreground.g, Commons.Color.foreground.b, 0.16)
          }

          WidgetSlot {
            id: vWidgetSlot
            anchors.centerIn: parent
            bar: root.bar
            entry: vSlotItem.modelData
            availableWidth: root.availableWidth
            region: root.region
            screenName: root.screenName
          }
        }
      }
    }
  }
}
