#!/bin/sh
# Rebuilds surviveonpillars-TEST.rbxl byte-for-byte from its parts, then checks it.
set -e
cd "$(dirname "$0")"
cat surviveonpillars-TEST.rbxl.part001 surviveonpillars-TEST.rbxl.part002 surviveonpillars-TEST.rbxl.part003 surviveonpillars-TEST.rbxl.part004 surviveonpillars-TEST.rbxl.part005 surviveonpillars-TEST.rbxl.part006 surviveonpillars-TEST.rbxl.part007 surviveonpillars-TEST.rbxl.part008 surviveonpillars-TEST.rbxl.part009 > surviveonpillars-TEST.rbxl
grep ' surviveonpillars-TEST.rbxl$' SHA256SUMS | (sha256sum -c - 2>/dev/null || shasum -a 256 -c -)
