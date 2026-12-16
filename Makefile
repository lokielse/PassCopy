# SwiftUI's property-wrapper macros (@State etc.) need Xcode's macro plugins; the
# Command Line Tools alone can't build the app target. Use Xcode if it is installed.
XCODE_DEV := /Applications/Xcode.app/Contents/Developer
ifneq ($(wildcard $(XCODE_DEV)),)
export DEVELOPER_DIR ?= $(XCODE_DEV)
endif

APP := build/PassCopy.app
BIN = $(shell swift build -c release --arch arm64 --show-bin-path)/PassCopy

.PHONY: test build app install run dist icon screenshots clean

test:
	swift test

build:
	swift build -c release --arch arm64

app: build
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp $(BIN) $(APP)/Contents/MacOS/PassCopy
	cp Resources/Info.plist $(APP)/Contents/Info.plist
	cp Resources/AppIcon.icns $(APP)/Contents/Resources/AppIcon.icns
	xattr -cr $(APP)
	codesign --force --sign - $(APP)

install: app
	-osascript -e 'quit app "PassCopy"' 2>/dev/null
	rm -rf /Applications/PassCopy.app
	ditto $(APP) /Applications/PassCopy.app

run: install
	open /Applications/PassCopy.app

# Drag-to-install disk image: the app next to a link to /Applications.
DMG := build/PassCopy.dmg
DMG_STAGE := build/dmg

dist: app
	rm -rf $(DMG_STAGE) $(DMG)
	mkdir -p $(DMG_STAGE)
	ditto --norsrc --noextattr $(APP) $(DMG_STAGE)/PassCopy.app
	ln -s /Applications $(DMG_STAGE)/Applications
	# hdiutil sometimes fails with "Resource busy" on CI runners; retry.
	for i in 1 2 3; do \
	  hdiutil create -volname PassCopy -srcfolder $(DMG_STAGE) -fs HFS+ -format UDZO -ov $(DMG) && break; \
	  sleep 3; \
	done
	test -f $(DMG)
	rm -rf $(DMG_STAGE)

# README images: render the readme-* scenes and copy them to docs/images.
screenshots:
	swift build
	rm -rf build/snapshots
	"$$(swift build --show-bin-path)/PassCopy" --snapshot build/snapshots
	rm -rf docs/images && mkdir -p docs/images
	for f in build/snapshots/readme-*.png; do \
	  sips -s format jpeg -s formatOptions 82 "$$f" --out "docs/images/$$(basename "$${f%.png}" | sed 's/^readme-//').jpg" >/dev/null; \
	done
	sips -s format png -Z 256 Resources/AppIcon.icns --out docs/images/icon.png >/dev/null
	# Social preview: GitHub wants 1280×640 and under 1 MB.
	for f in docs/images/social-*.jpg; do sips -z 640 1280 "$$f" >/dev/null; done

icon:
	swift Scripts/make-icon.swift Resources/AppIcon.icns

clean:
	rm -rf .build build
