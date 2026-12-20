#!/usr/bin/bash
set -euo pipefail

# Leave the base filesystem untouched until there are real defaults to copy.
test "$(uname -m)" = x86_64
rpm -q bootc
