APP_NAME := MakoDeck
BUNDLE   := dist/$(APP_NAME).app
DMG      := dist/$(APP_NAME)-arm64.dmg
INSTALL  := /Applications/$(APP_NAME).app

.PHONY: build test icon app install dmg clean run

build:
	swift build -c release -Xswiftc -Osize -Xlinker -dead_strip

test:
	swift test

icon:
	swift Assets/generate_icon.swift

app: build
	@if [ ! -f Assets/AppIcon.icns ]; then swift Assets/generate_icon.swift; fi
	@rm -rf "$(BUNDLE)"
	@mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources"
	@cp .build/release/$(APP_NAME) "$(BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@strip -x "$(BUNDLE)/Contents/MacOS/$(APP_NAME)"
	@cp Assets/AppIcon.icns "$(BUNDLE)/Contents/Resources/AppIcon.icns"
	@cp Assets/Info.plist "$(BUNDLE)/Contents/Info.plist"
	@codesign --force --deep --sign - "$(BUNDLE)"
	@echo "Built $(BUNDLE)"

install: app
	@rm -rf "$(INSTALL)"
	@cp -R "$(BUNDLE)" "$(INSTALL)"
	@touch "$(INSTALL)"
	@/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$(INSTALL)" >/dev/null 2>&1 || true
	@echo "Installed $(INSTALL)"

run: app
	@open "$(BUNDLE)"

dmg: app
	@rm -rf dist/dmg-stage "$(DMG)"
	@mkdir -p dist/dmg-stage
	@cp -R "$(BUNDLE)" dist/dmg-stage/
	@ln -s /Applications dist/dmg-stage/Applications
	@hdiutil create -volname "$(APP_NAME)" -srcfolder dist/dmg-stage -ov -format ULFO "$(DMG)"
	@rm -rf dist/dmg-stage
	@echo "Created $(DMG)"

clean:
	@rm -rf .build dist
