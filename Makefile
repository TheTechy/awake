APP        := Awake
PROJECT    := $(APP).xcodeproj
DERIVED    := build
APP_PATH   := $(DERIVED)/Build/Products/Debug/$(APP).app
DEST       := -destination 'platform=macOS,arch=$(shell uname -m)'

.PHONY: gen build run test lsp install clean

gen:
	xcodegen generate --quiet

build: gen
	xcodebuild -project $(PROJECT) -scheme $(APP) -configuration Debug \
	  $(DEST) -derivedDataPath $(DERIVED) -quiet build

run: build
	-pkill -x $(APP)
	open $(APP_PATH)

test: gen
	xcodebuild -project $(PROJECT) -scheme $(APP) $(DEST) -derivedDataPath $(DERIVED) -quiet test

lsp: build
	xcode-build-server config -project $(PROJECT) -scheme $(APP)
	sed -i '' 's|"build_root": ".*"|"build_root": "$(CURDIR)/$(DERIVED)"|' buildServer.json

install: build
	-pkill -x $(APP)
	rm -rf /Applications/$(APP).app
	cp -R $(APP_PATH) /Applications/

clean:
	rm -rf $(DERIVED) $(PROJECT) buildServer.json
