#!/usr/bin/env bash
# Needs a Mac with Apple Intelligence turned on. Slow and not deterministic, so it isn't part
# of scripts/check.sh; run it when prompts, schemas or the library change.
#
# The suites run one at a time because they share the on-device model. Run together, they make
# every call several times slower.
# A full run takes about ten minutes. Run it from a terminal or in the background, never
# through a shell with a time limit: a killed run leaves a log that just stops.
# A single probe or plan-quality failure can be model variance, so rerun before you debug it.
set -euo pipefail
cd "$(dirname "$0")/../Packages/TransmuteIntelligence"
TRANSMUTE_MODEL_TESTS=1 swift test --no-parallel --filter ModelTests "$@"
