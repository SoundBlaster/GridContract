#!/bin/bash
set -euo pipefail

# Pass SwiftPM cache, scratch or job options after the output path.
site=${1:?Pass a new output directory}
shift
if [[ -e "$site" ]]; then
  echo "Choose a fresh output directory for the static site." >&2
  exit 1
fi
mkdir -p "$(dirname "$site")"
temp=$(mktemp -d "$(dirname "$site")/grid-docc.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
archives="$temp/archives"
mkdir "$archives"

# Generate on macOS so the symbol graph also includes the host-only PNG packer.
swift package "$@" --allow-writing-to-directory "$archives" generate-documentation \
  --target GridContracts --target GridRealityKit --output-path "$archives" \
  --no-transform-for-static-hosting --warnings-as-errors
xcrun docc merge "$archives/GridContracts.doccarchive" "$archives/GridRealityKit.doccarchive" \
  --synthesized-landing-page-name GridContract --output-path "$temp/GridContract.doccarchive"
xcrun docc process-archive transform-for-static-hosting "$temp/GridContract.doccarchive" \
  --output-path "$site" --hosting-base-path GridContract
python3 .github/scripts/prepare_docc_pages.py --output-path "$site" --target GridContracts
python3 .github/scripts/validate_docc_pages.py --output-path "$site" --target GridContracts --base-path GridContract
