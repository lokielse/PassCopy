APP := build/PassCopy.app
BIN = $(shell swift build -c release --arch arm64 --show-bin-path)/PassCopy

.PHONY: test build app install run dist icon clean

test:
	swift test

build:
	swift build -c release --arch arm64

app: build
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp $(BIN) $(APP)/Contents/MacOS/PassCopy
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	if [ -f Resources/AppIcon.icns ]; then cp Resources/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns; fi
	codesign --force --sign - $(APP)

install: app
	-osascript -e 'quit app "PassCopy"' 2>/dev/null
	rm -rf /Applications/PassCopy.app
	ditto $(APP) /Applications/PassCopy.app

run: install
	open /Applications/PassCopy.app

dist: app
	rm -f build/PassCopy.zip
	ditto -c -k --keepParent $(APP) build/PassCopy.zip

icon:
	swift Scripts/make-icon.swift Resources/AppIcon.icns

clean:
	rm -rf .build build
