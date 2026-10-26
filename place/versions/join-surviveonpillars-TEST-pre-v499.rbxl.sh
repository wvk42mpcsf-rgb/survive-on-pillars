#!/bin/sh
# Rebuilds surviveonpillars-TEST-pre-v499.rbxl byte-for-byte from its parts, then checks it.
set -e
cd "$(dirname "$0")"
cat surviveonpillars-TEST-pre-v499.rbxl.part001 surviveonpillars-TEST-pre-v499.rbxl.part002 surviveonpillars-TEST-pre-v499.rbxl.part003 surviveonpillars-TEST-pre-v499.rbxl.part004 surviveonpillars-TEST-pre-v499.rbxl.part005 surviveonpillars-TEST-pre-v499.rbxl.part006 surviveonpillars-TEST-pre-v499.rbxl.part007 surviveonpillars-TEST-pre-v499.rbxl.part008 surviveonpillars-TEST-pre-v499.rbxl.part009 > surviveonpillars-TEST-pre-v499.rbxl
grep ' surviveonpillars-TEST-pre-v499.rbxl$' SHA256SUMS | (sha256sum -c - 2>/dev/null || shasum -a 256 -c -)
