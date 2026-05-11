.PHONY: project build clean open release dmg

# XcodeGen으로 .xcodeproj 생성
project:
	@which xcodegen > /dev/null 2>&1 || (echo "XcodeGen 설치 필요: brew install xcodegen" && exit 1)
	xcodegen generate
	@echo "✅ Typurr.xcodeproj 생성 완료!"

# Xcode로 빌드 (Debug)
build: project
	xcodebuild -project Typurr.xcodeproj -scheme Typurr -configuration Debug build

# Xcode에서 열기
open: project
	open Typurr.xcodeproj

# Release 빌드
release: project
	xcodebuild -project Typurr.xcodeproj -scheme Typurr -configuration Release \
		-derivedDataPath build/derived \
		CONFIGURATION_BUILD_DIR=$(PWD)/build/release \
		CODE_SIGN_IDENTITY="-" \
		build
	@echo "✅ Release 빌드 완료: build/release/Typurr.app"

# DMG 생성
dmg: release
	@rm -rf build/dmg build/Typurr.dmg
	@mkdir -p build/dmg
	@cp -R build/release/Typurr.app build/dmg/
	@ln -s /Applications build/dmg/Applications
	@hdiutil create -volname "Typurr" -srcfolder build/dmg -ov -format UDZO build/Typurr.dmg
	@rm -rf build/dmg
	@echo "✅ DMG 생성 완료: build/Typurr.dmg"

# 클린
clean:
	rm -rf Typurr.xcodeproj
	rm -rf build/
