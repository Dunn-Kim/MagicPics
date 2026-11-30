#!/bin/sh
# Builds "build/Magic Pics.app" (release, universal: Apple Silicon + Intel, ad-hoc signed).
set -e
cd "$(dirname "$0")"

ARCHS="--arch arm64 --arch x86_64"
swift build -c release $ARCHS
APP="build/Magic Pics.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release $ARCHS --show-bin-path)/MagicPics" "$APP/Contents/MacOS/"
cp Info.plist "$APP/Contents/"
cp Icon/AppIcon.icns "$APP/Contents/Resources/" # regenerate with: swift Icon/make-icon.swift
cp -R Localization/*.lproj "$APP/Contents/Resources/"
codesign --force --sign - "$APP"
echo "Built $APP"
