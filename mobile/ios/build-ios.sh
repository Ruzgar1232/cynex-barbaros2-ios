#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build-ios
{
 xcrun --sdk iphoneos --show-sdk-path &&
 cmake -S mobile/ios -B build-ios -G Xcode -DCYNEX_GRAPH_ONLY=OFF -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 &&
 xcodebuild -project build-ios/CynexPhone.xcodeproj -target CynexPhone -sdk iphoneos -configuration Debug CODE_SIGNING_ALLOWED=NO build
} 2>&1 | tee build-ios/first-build.log
