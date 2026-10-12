PROJECT := clavier.xcodeproj
SCHEME  := clavier
TEST_SCHEME := clavierTests
DERIVED := build
APP     := $(DERIVED)/Build/Products/Release/clavier.app
DMG     := $(DERIVED)/clavier.dmg
ZIP     := $(DERIVED)/clavier.zip
DEST    := /Applications/clavier.app

.PHONY: help build release dmg zip package install run test clean

help:
	@echo "Targets:"
	@echo "  make build     Build Release .app into $(DERIVED)/"
	@echo "  make install   Build + copy to $(DEST) + relaunch"
	@echo "  make package   Ad-hoc signed Release .dmg + .zip for a GitHub release"
	@echo "  make run       Open installed app"
	@echo "  make test      Run clavierTests"
	@echo "  make clean     Remove $(DERIVED)/"

build:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
	  -configuration Release -derivedDataPath $(DERIVED) -quiet build

# Distributed builds are ad-hoc signed: without a Developer ID they can't be
# notarized anyway, and a development certificate only works on this Mac's team.
release:
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) \
	  -configuration Release -derivedDataPath $(DERIVED) -quiet \
	  ONLY_ACTIVE_ARCH=NO CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= build

dmg: release
	@rm -rf $(DERIVED)/dmg-staging $(DMG)
	@mkdir -p $(DERIVED)/dmg-staging
	cp -R $(APP) $(DERIVED)/dmg-staging/
	ln -s /Applications $(DERIVED)/dmg-staging/Applications
	hdiutil create -volname clavier -srcfolder $(DERIVED)/dmg-staging -ov -format UDZO $(DMG)
	@rm -rf $(DERIVED)/dmg-staging

zip: release
	@rm -f $(ZIP)
	ditto -c -k --keepParent $(APP) $(ZIP)

package: dmg zip

install: build
	-killall clavier 2>/dev/null || true
	@# LaunchServices rejects open (-600) while the old instance is still exiting.
	@for i in $$(seq 50); do pgrep -xq clavier || break; sleep 0.1; done
	rm -rf $(DEST)
	cp -R $(APP) $(DEST)
	open $(DEST)

run:
	open $(DEST)

test:
	xcodebuild -project $(PROJECT) -scheme $(TEST_SCHEME) \
	  -configuration Debug \
	  -destination 'platform=macOS,arch=arm64' \
	  test

clean:
	rm -rf $(DERIVED)
