# KeyNudge — build & bundle without Xcode (Command Line Tools are enough).

APP      := KeyNudge
DIST     := dist/$(APP).app
CONTENTS := $(DIST)/Contents

.PHONY: build test run app install clean

build:
	swift build

test:
	swift test

# Run unbundled from the menu bar. Note: macOS grants Accessibility per
# binary, so the swift-run binary and the bundled app are separate grants.
run:
	swift run $(APP)

# Assemble a proper .app bundle (needed for stable Accessibility permission
# and for launch-at-login) and ad-hoc sign it.
app:
	swift build -c release
	rm -rf $(DIST)
	mkdir -p $(CONTENTS)/MacOS $(CONTENTS)/Resources
	cp .build/release/$(APP) $(CONTENTS)/MacOS/$(APP)
	cp Support/Info.plist $(CONTENTS)/Info.plist
	codesign --force --sign - $(DIST)
	@echo "Built $(DIST)"

install: app
	rm -rf /Applications/$(APP).app
	cp -R $(DIST) /Applications/$(APP).app
	@echo "Installed /Applications/$(APP).app"

clean:
	rm -rf .build dist
