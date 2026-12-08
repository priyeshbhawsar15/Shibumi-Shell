"""The personal notch layout only reads members the bar surface declares.

QML hands back `undefined` for a missing property without a warning, so a
declaration that an upstream merge drops as unused still loads: the fork's
left and right regions then compute an x of NaN and both collapse onto the
left edge (upstream b4ec4c2 removed `sideMargin` this way).
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SURFACE = ROOT / "hancore.shibumi.bar/styles/shibumi/BarSurface.qml"

# Members every QtQuick Item already has.
ITEM_BUILTINS = {
    "x", "y", "z", "width", "height", "implicitWidth", "implicitHeight",
    "visible", "opacity", "parent", "children", "anchors", "enabled",
}


def declared_members(source):
    properties = re.findall(
        r"^\s*(?:readonly\s+)?(?:required\s+)?property\s+[\w.<>]+\s+(\w+)", source, re.M)
    functions = re.findall(r"^\s*function\s+(\w+)\s*\(", source, re.M)
    return set(properties) | set(functions)


class PersonalBarSurfaceTests(unittest.TestCase):
    def test_horizontal_surface_references_are_declared(self):
        source = SURFACE.read_text(encoding="utf-8")
        referenced = set(re.findall(r"\bhorizontalSurface\.(\w+)", source))
        missing = sorted(referenced - declared_members(source) - ITEM_BUILTINS)
        self.assertEqual(missing, [], "BarSurface reads undeclared horizontalSurface members")

    def test_notch_regions_clamp_to_a_declared_side_margin(self):
        source = SURFACE.read_text(encoding="utf-8")
        self.assertTrue(re.search(r"readonly property real sideMargin:", source),
                        "BarSurface no longer declares sideMargin")
        for region in ("leftRegion", "rightRegion"):
            block = source[source.index(f"id: {region}"):]
            block = block[:block.index("z: 10")]
            self.assertIn("horizontalSurface.sideMargin", block, region)


if __name__ == "__main__":
    unittest.main()
