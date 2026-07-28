#!/bin/sh

# Xcode Cloud runs this automatically after cloning the repository, before it looks for an Xcode
# project to build. It exists because this repo deliberately does not commit `Niyyah.xcodeproj` —
# the project is generated from `project.yml` by XcodeGen (see .gitignore), so a fresh clone has no
# project for Xcode Cloud to find and the build would fail immediately with "no such project".
#
# Codemagic solves the same problem with an explicit step in codemagic.yaml; Xcode Cloud has no
# config file, and this fixed path is the only hook it offers before the build starts.
#
# The path and filename are dictated by Xcode Cloud and must not be changed:
#   ci_scripts/ci_post_clone.sh
# It must also be executable (git mode 100755). Note this repo has been bitten before by a
# Windows-authored script missing its Unix exec bit — see scripts/boot-simulator.sh in the CI
# history — so verify the mode survives the commit.

set -e

echo "Installing XcodeGen…"
brew install xcodegen

# Xcode Cloud starts the script inside ci_scripts/, not the repository root.
cd "$CI_PRIMARY_REPOSITORY_PATH"

echo "Generating Niyyah.xcodeproj from project.yml…"
xcodegen generate

echo "Done. Project generated for Xcode Cloud."
