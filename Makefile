# Adapted from Heartrate Time's: build, sim, run, test, sideload, export, the checks, clean
# and help, for the two editions.
#
# CIQ_HOME and SDK_BIN are macOS defaults read from the SDK manager's own pointer, so they
# follow whichever SDK is selected there and no version is written down here; on another
# platform, or for a pinned SDK, pass SDK_BIN=/path/to/sdk/bin.
## The SDK manager's directory: SDK_BIN's default, and the devices sideload knows
CIQ_HOME ?= $(HOME)/Library/Application Support/Garmin/ConnectIQ
# Trailing slashes are stripped in the shell: the file's format is not guaranteed, and
# make's own text functions split on whitespace, which the macOS path contains.
## The Connect IQ SDK's bin directory, for every target that runs the SDK locally
SDK_BIN  ?= $(shell sed -e 's:/*$$::' "$(CIQ_HOME)/current-sdk.cfg" 2>/dev/null)/bin
# ../garmin-keys/developer_key, beside the main checkout: resolved through git's common
# directory, which is the main checkout's .git from any worktree, where a plain ../ would
# point inside the repository (playbook, reference/build.md). Without git it is ../ from here.
MAIN_CHECKOUT := $(shell d=$$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) && dirname "$$d")
## The developer key every local build signs with
DEV_KEY  ?= $(if $(MAIN_CHECKOUT),$(MAIN_CHECKOUT),.)/../garmin-keys/developer_key
## The product to build for, one of the manifest's
DEVICE   ?= epix2pro47mm

# Which build: lite, the free edition; premium, the paid one; or dev, the development build,
# which has a master switch between the two and the measuring instruments, and never goes to
# the store (playbook, reference/editions.md, "Three builds"). One source tree builds all
# three. The edition picks the jungle list, the manifest -- and so the application id -- and
# the output name, so the builds never overwrite each other.
#
# dev is the default: it is the build the owner sideloads and wears. A slip cannot reach the
# store with it: a bare make export is refused, and the release workflow names each edition.
# Lite and Premium are built only when named.
#
# The edition jungle comes LAST in the list, always: it appends its exclusions to
# base.excludeAnnotations, and a jungle layered after it that replaced the list would
# silently drop them. See monkey.jungle.
#
# Taken from the command line only: EDITION is a plausible name for an environment
# variable, and one exported in the shell would otherwise silently build another app.
## lite, the free edition; premium, the paid one; or dev, the development build
EDITION ?= dev
ifneq ($(findstring environment,$(origin EDITION)),)
  override EDITION := dev
endif
# Set here alone, below for the development build: override, so that a LOGGED or DEVICE_LOG in
# the environment or on the command line cannot give a store edition a log.
override LOGGED :=
# The manifest an edition's version is read from (APP_VERSION): its own, but Lite's for the
# development build, which is built from the same source as Lite and so shows the version it was
# built from; manifest-dev.xml's own version is not read (issue #76). Override, like APP_VERSION,
# so that the command line cannot stamp another edition's version.
override VERSION_MANIFEST = $(MANIFEST)
ifeq ($(EDITION),lite)
  MANIFEST := manifest.xml
  APP := CateyeTime
else ifeq ($(EDITION),premium)
  MANIFEST := manifest-premium.xml
  APP := CateyeTimePremium
else ifeq ($(EDITION),dev)
  MANIFEST := manifest-dev.xml
  override VERSION_MANIFEST := manifest.xml
  APP := CateyeTimeDev
  # The development build keeps a device log (DEVICE_LOG, below); the store editions none.
  override LOGGED := 1
else
  $(error EDITION must be lite, premium or dev, not "$(EDITION)")
endif
JUNGLES := monkey.jungle;$(EDITION).jungle

# A trial build: the development build for a product no manifest lists, to try the face on a
# watch before it is decided whether it ships there (first for MIP, on a fenix 7X Solar, issue #22,
# which ships since issue #61).
#   make sideload TRIAL=<product>
# The manifests stay as they are, so nothing of it reaches a store build: tools/trial.py writes
# manifest-trial.xml, manifest-dev.xml with the product added, and trial/trial.jungle, dev.jungle
# naming it, before build, test and sideload, which then take them. The application is the
# development build's, with its id, its name and its device log. DEVICE is the product, and
# sideload refuses any other watch, as for an explicit DEVICE. From the command line only, like
# EDITION, and for the targets that build to run or install alone (TRIAL_GOALS): a check or an
# export on the trial's product would prove nothing about the products that ship.
## A product to make the development build for on trial, though no manifest lists it
TRIAL ?=
ifneq ($(findstring environment,$(origin TRIAL)),)
  override TRIAL :=
endif
TRIAL_GOALS := all build run test sim sideload trial clean help
ifneq ($(TRIAL),)
  ifneq ($(EDITION),dev)
    $(error TRIAL makes the development build alone, not EDITION=$(EDITION))
  endif
  ifneq ($(filter-out $(TRIAL_GOALS),$(MAKECMDGOALS)),)
    $(error TRIAL is for $(filter-out all clean help,$(TRIAL_GOALS)) alone, not $(filter-out $(TRIAL_GOALS),$(MAKECMDGOALS)))
  endif
  ifneq ($(origin DEVICE),file)
    ifneq ($(DEVICE),$(TRIAL))
      $(error TRIAL=$(TRIAL) builds for $(TRIAL), not DEVICE=$(DEVICE): drop DEVICE)
    endif
  endif
  MANIFEST := manifest-trial.xml
  JUNGLES := monkey.jungle;trial/trial.jungle
  ifeq ($(origin DEVICE),file)
    DEVICE := $(TRIAL)
  endif
endif
# Where build writes the .prg, and monkeyc its settings JSON and debug map beside it: here by
# default. check-dev-leak and check-store read the three builds from the same place.
## The directory build writes the .prg to; empty for here
BUILD_DIR ?=
OUTPUT  := $(if $(BUILD_DIR),$(BUILD_DIR)/)$(APP).prg
# The development build's device log, GARMIN/Apps/LOGS/<prg name>.TXT, which make sideload
# creates on the watch if it is not there. Named after the program installed, OUTPUT's file
# name, which tools/sideload.sh install keeps on the watch: with OUTPUT=x.prg the watch writes
# x.TXT, not the app's name.
# make's text functions split on spaces, so the file name is the last word of OUTPUT's: a
# BUILD_DIR with a space in it keeps its log's name.
override DEVICE_LOG := $(if $(LOGGED),$(basename $(lastword $(notdir $(OUTPUT)))).TXT)
# Held in a variable so that make -n does not run the sub-make.
SUBMAKE := $(MAKE)
# A release build embeds neither the build path nor line numbers, so two of them can be
# compared byte for byte: check-lite does.
## Non-empty builds the .prg without debug information, as export does
RELEASE ?=

# The store bundle export writes, named by the edition's version, read from its manifest:
# export/CateyeTime-0.1.0.iq for Lite, export/CateyeTimePremium-0.1.0.iq for Premium. Only
# MAJOR.MINOR.PATCH from exactly one <iq:application> start tag is taken, so the name never
# splits in the shell; anything else reads as no version, which export refuses. Recursive,
# so the manifest is read only when export asks for the name.
override APP_VERSION = $(shell tr '\n\r\t' '   ' < "$(VERSION_MANIFEST)" \
  | grep -oE '<iq:application[[:space:]][^>]*>' \
  | awk '{ tag = $$0 } END { if (NR == 1) print tag }' \
  | sed -nE 's/.*[[:space:]]version="((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))".*/\1/p')
# A branch build lands on the released bundle's path, the one a store upload is taken
# from, since the name carries only the manifest's version: test an export elsewhere,
# EXPORT_DIR=.dev/scratchpad/<x> (wkusnierczyk/garmin-matrix-time#181).
## The directory export writes the bundle to
EXPORT_DIR ?= export
# From the command line only, like EDITION: VERSION is a likely name for an environment
# variable, and a stale one would be checked in place of the release meant.
## The release check-release checks: x.y.z, without the tag's v
VERSION ?=
ifneq ($(findstring environment,$(origin VERSION)),)
  override VERSION :=
endif
EXPORT = $(EXPORT_DIR)/$(APP)-$(APP_VERSION).iq

# The About page (issue #51) shows the version installed on the watch and the commit it was built
# from, and an app cannot read either for itself: the SDK has no call that returns an app's own
# version, and the manifest's version attribute never reaches the .prg. So every build of every
# edition first writes both into a string resource, STAMP, which the edition's jungle puts last
# on its resource path, so that its AppVersion and AppCommit replace the Unknown fallbacks
# committed in resources/strings. The version is APP_VERSION, read from VERSION_MANIFEST (the
# edition's own manifest; Lite's for the development and trial builds) as export reads it, so the
# manifest stays the one record of it; a manifest with none fails the build. Each edition has its
# own directory, <edition>/resources-stamp, which no other edition's jungle names; all three are
# gitignored, and make clean removes them. As Heartrate Time's
# (wkusnierczyk/garmin-heartrate-time#66) and Matrix Time's (wkusnierczyk/garmin-matrix-time#181).
#
# The commit rather than the day of the build, so that a build is a function of its commit: the
# first seven hex digits of HEAD, cut rather than taken from git's --short, whose length grows
# with the repository; with -dirty after it when the tree differs from that commit -- a tracked
# file changed, or a new one git does not ignore -- so that a build of uncommitted work cannot pass
# for the commit. safe.directory because CI's container jobs run as another user than the one
# owning the checkout. Without git, or outside a repository, it is empty, and the build fails:
# give it on the command line then, as tools/check-lite-invariant.sh does for its copy of the tree.
#
# APP_COMMIT can be given on the command line. So recipes read it from their environment, as
# "$$APP_COMMIT", rather than spliced into the shell source, and check its shape with case, which
# matches the whole value, so a quote or a second line is refused rather than run. APP_VERSION
# can be spliced in: it is override, and only ever digits and dots, or empty.
#
# The stamp is written to a temporary file and renamed into place, so that two recipes run in
# parallel, make -j build export say, never let monkeyc read a half-written one; monkeyc ignores a
# file that does not end in .xml in a resource directory.
STAMP_DIR := $(EDITION)/resources-stamp
STAMP := $(STAMP_DIR)/strings/stamp.xml
STAMP_DIRS := lite/resources-stamp premium/resources-stamp dev/resources-stamp
GIT := git -c safe.directory="$(CURDIR)"
APP_COMMIT := $(shell commit=$$($(GIT) rev-parse HEAD 2>/dev/null | cut -c1-7); \
  test -z "$$commit" || { test -z "$$($(GIT) status --porcelain 2>/dev/null)" && echo "$$commit" || \
  echo "$$commit-dirty"; })
export APP_COMMIT
# Seven lower-case hex digits, spelt out: a range such as [a-f] matches capitals too in some
# locales, macOS's among them.
HEXDIGIT := [0123456789abcdef]
HEX := $(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)$(HEXDIGIT)
define stamp
@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(VERSION_MANIFEST)."; exit 1; }
@test -n "$$APP_COMMIT" || { echo "No git commit to stamp into the About page: build from a git checkout,"; \
  echo "or name it:  make $@ APP_COMMIT=<seven hex digits>"; exit 1; }
@case "$$APP_COMMIT" in $(HEX) | $(HEX)-dirty) ;; *) \
  echo "APP_COMMIT must be seven hex digits, with -dirty or not, not \"$$APP_COMMIT\"."; exit 1 ;; esac
@mkdir -p $(dir $(STAMP)) && printf '%s\n' \
  '<!-- Written by make before every build (issue #51); see STAMP in the Makefile. -->' \
  '<strings>' \
  '    <string id="AppVersion">$(APP_VERSION)</string>' \
  "    <string id=\"AppCommit\">$$APP_COMMIT</string>" \
  '</strings>' > $(STAMP).$$$$ && mv -f $(STAMP).$$$$ $(STAMP)
endef

# monkeyc names the .prg files inside a bundle after the bundle, so it is built as
# <app>.iq here and renamed after, keeping the inner names <app>.prg
# (wkusnierczyk/garmin-matrix-time#221).
EXPORT_STAGE = $(EXPORT_DIR)/.stage/$(APP)

# make sideload does not give up on a watch that is slow to show up. A watch just
# plugged in or restarted can take tens of seconds to offer MTP: it may be absent from
# the bus, or present as Garmin 091e:0003 rather than its MTP id, and the first MTP
# access right after it appears can fail ("Could not read GarminDevice.xml").
#   WAIT, EVERY     wait up to WAIT seconds for a watch to appear, looking every EVERY
#                   seconds (tools/sideload.sh wait; WAIT=0 does not wait)
#   TRIES, BACKOFF  attempts at each of detect and install, BACKOFF seconds before the
#                   second, doubling after each failure (5+10+20+40+80 s by default)
## Seconds sideload waits for a watch to appear
WAIT    ?= 300
## Seconds between sideload's looks for a watch
EVERY   ?= 5
## Attempts at detecting the watch, and at installing
TRIES   ?= 6
## Seconds before the second attempt, doubled each time
BACKOFF ?= 5

MONKEYC   = "$(SDK_BIN)/monkeyc"
MONKEYDO  = "$(SDK_BIN)/monkeydo"
CONNECTIQ = "$(SDK_BIN)/connectiq"

# Fail with a readable message rather than "No such file or directory". Checked in the
# recipes, so clean, check and help work on a machine without an SDK.
define require_sdk
@test -x "$(SDK_BIN)/monkeyc" || { \
  echo "Connect IQ SDK not found at \"$(SDK_BIN)\"."; \
  echo "Open the SDK manager and select an SDK, or override:"; \
  echo "  make $@ SDK_BIN=/path/to/sdk/bin"; \
  exit 1; }
endef

# Stops before monkeyc does, which answers a missing key with "Unable to load private
# key" and its whole usage text.
define require_key
@test -f "$(DEV_KEY)" || { \
  echo "No developer key at \"$(DEV_KEY)\"."; \
  echo "Pass its path:  make $@ DEV_KEY=/path/to/developer_key"; \
  exit 1; }
endef

# -w: warn, -y: private key, -d: device, -f: jungle files, -o: output. export packages
# every product in the manifest (-e, no -d) and strips debug information (-r).
BUILD_FLAGS  := -w -y "$(DEV_KEY)" -d $(DEVICE) -f "$(JUNGLES)"
BUILD_FLAGS  += $(if $(RELEASE),-r,)
TEST_FLAGS   := $(BUILD_FLAGS) --unit-test
EXPORT_FLAGS := -e -r -w -y "$(DEV_KEY)" -f "$(JUNGLES)"

.PHONY: all build sim run test sideload export check check-manifests check-lite check-dev-leak \
        check-store test-sideload trial \
        artwork check-artwork check-always-on check-irises check-date check-settings check-licence icons check-icons check-icon-sizes graphics preview \
        check-release test-release \
        clean help check-help

## The default: build [DEVICE EDITION DEV_KEY]
all: build

# A trial build's manifest and jungle, written before anything that builds.
build test sideload: $(if $(TRIAL),trial)

## Write the trial build's manifest and jungle for TRIAL; build, test and sideload do it themselves [TRIAL CIQ_HOME]
trial:
	@test -n "$(TRIAL)" || { echo "Name the product:  make trial TRIAL=<product>"; exit 1; }
	@CIQ_HOME="$(CIQ_HOME)" python3 tools/trial.py "$(TRIAL)"

## Build the .prg for DEVICE and EDITION [DEVICE EDITION DEV_KEY TRIAL]
build:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Building $(EDITION) for $(DEVICE)..."
	@$(if $(BUILD_DIR),mkdir -p "$(BUILD_DIR)",:)
	@$(MONKEYC) $(BUILD_FLAGS) -o "$(OUTPUT)"
	@echo "Build complete: $(OUTPUT)"

# The simulator listens on the first free port from 1234 up, so tools/sim.sh looks on 1234 to
# 1238 (wkusnierczyk/garmin-heartrate-time#64), and monkeydo looks there by itself. The simulator is shared with other sessions:
# one that answers is used, whoever started it; one is started only when none answers; none is
# ever stopped here.
## Start the simulator unless one answers on ports 1234 to 1238
sim:
	$(require_sdk)
	@tools/sim.sh start $(CONNECTIQ)

## Build and load into the simulator (stays attached; Ctrl-C to stop) [DEVICE EDITION DEV_KEY TRIAL]
run: build sim
	@$(MONKEYDO) "$(OUTPUT)" $(DEVICE)

# monkeydo exits 1 whether the suite passes or fails, so its status carries nothing: the
# summary line in the first column, "PASSED (passed=N, ...)", is the signal
# (wkusnierczyk/garmin-matrix-time#23). The run is streamed through tee, so that a log's
# timestamps time each test and a slow run does not look dead. With no (:test) functions
# monkeydo prints nothing at all, which fails too. Each edition has its own suite: run it once
# per EDITION, one at a time.
## Run the (:test) functions in the simulator [DEVICE EDITION DEV_KEY TRIAL]
test:
	$(require_sdk)
	$(require_key)
	$(stamp)
	@echo "Running the $(EDITION) unit tests on $(DEVICE)..."
	@$(MONKEYC) $(TEST_FLAGS) -o test_build.prg
	@$(SUBMAKE) --no-print-directory sim
	@$(MONKEYDO) test_build.prg $(DEVICE) -t 2>&1 | tee test_build.log; \
	  grep -qE '^PASSED \(' test_build.log || { echo "Unit tests did not report PASSED."; exit 1; }

# The device is read off the watch rather than assumed, because a .prg built for another
# product installs without complaint and only fails once the watch runs it. An explicit
# DEVICE -- on the command line or in the environment, which "origin" separates from this
# file's default -- is honoured, as in Matrix Time:
#   - the watch is identified: DEVICE must be that product, or the run is refused;
#   - the watch answers but cannot be identified (tools/sideload.sh detect exits 1: no
#     GarminDevice.xml, no device definition for its part number): the build is for
#     DEVICE, at once and unconfirmed, which is the way out those errors advertise;
#   - no watch answers (exit 2): retried, then fatal whatever DEVICE says.
# Without DEVICE both failures are retried with the backoff. TRIAL counts as an explicit DEVICE:
# a trial build goes to the trial's product alone, never to the watch that happens to be plugged in.
#
# The development build then gets its device log (wkusnierczyk/garmin-heartrate-time#68): a
# sideloaded app's System.println lines reach GARMIN/Apps/LOGS/<program>.TXT (DEVICE_LOG,
# CateyeTimeDev.TXT by default) only if that file exists, so an empty one is created when it is
# not there; one that is there is left as it is. Retried only when no watch answered (exit 2), as detect is: any other failure, and
# every failure after the file was sent, is final, since a retry would find the file it had
# just sent and pass without the check. The face is installed by then, so a failure says so.
## Build for the connected watch, or for DEVICE if it cannot be identified, and copy it over USB, retrying with backoff; for the development build, also create its device log if absent (MTP; brew install libmtp) [DEVICE EDITION DEV_KEY TRIAL WAIT EVERY TRIES BACKOFF CIQ_HOME]
sideload:
	$(require_sdk)
	$(require_key)
	@tools/sideload.sh wait "$(WAIT)" "$(EVERY)" || exit 1
	@n=1; gap=$(BACKOFF); asked=$(TRIAL); test "$(origin DEVICE)" = file || asked="$(DEVICE)"; \
	while :; do \
	  watch=$$(CIQ_HOME="$(CIQ_HOME)" tools/sideload.sh detect) && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  if [ $$rc -ne 2 ] && [ -n "$$asked" ]; then watch=; break; fi; \
	  test $$n -lt $(TRIES) || { echo "The watch did not answer after $(TRIES) attempts."; exit 1; }; \
	  echo "Detect attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	if [ -z "$$watch" ]; then \
	  watch=$$asked; \
	  echo "Building for $(if $(TRIAL),TRIAL,DEVICE)=$$watch as asked; the watch could not confirm it."; \
	elif [ -n "$$asked" ] && [ "$$watch" != "$$asked" ]; then \
	  echo "$(if $(TRIAL),TRIAL,DEVICE)=$$asked was asked for, but the watch is a $$watch."; \
	  echo "A .prg built for another product fails on the watch, not at install time,"; \
	  echo "so this is refused. $(if $(TRIAL),Plug in the $(TRIAL) or drop TRIAL,Drop DEVICE) to build for the watch."; \
	  exit 1; \
	else \
	  echo "Watch detected: $$watch"; \
	fi; \
	grep -q '<iq:product id="'"$$watch"'"/>' $(MANIFEST) || { echo "$(MANIFEST) does not list $$watch."; \
	  test "$(EDITION)" != dev || echo "To try the development build on it all the same:  make sideload TRIAL=$$watch"; \
	  exit 1; }; \
	$(SUBMAKE) --no-print-directory build DEVICE=$$watch || exit 1; \
	n=1; gap=$(BACKOFF); \
	until tools/sideload.sh install "$(OUTPUT)"; do \
	  test $$n -lt $(TRIES) || { echo "Install failed after $(TRIES) attempts."; exit 1; }; \
	  echo "Install attempt $$n of $(TRIES) failed; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done; \
	test -n "$(DEVICE_LOG)" || exit 0; \
	n=1; gap=$(BACKOFF); \
	while :; do \
	  tools/sideload.sh log "$(DEVICE_LOG)" && rc=0 || rc=$$?; \
	  test $$rc -ne 0 || break; \
	  test $$rc -eq 2 || { echo "$(OUTPUT) is installed, but its device log was not created (above)."; exit 1; }; \
	  test $$n -lt $(TRIES) || { \
	    echo "$(OUTPUT) is installed, but the watch did not answer the device log step after $(TRIES) attempts."; exit 1; }; \
	  echo "Device log attempt $$n of $(TRIES) found no watch; trying again in $${gap}s."; \
	  sleep $$gap; n=$$((n+1)); gap=$$((gap*2)); \
	done

# The store bundle: one signed .iq with a .prg for every product the edition's manifest
# names, which is what the store takes. Only Lite and Premium are exported: the development
# build goes to no store listing, so EDITION=dev, the default, is refused before anything is
# deleted or built. The old bundle is deleted before the build, so a
# failed one cannot leave it at the path an upload is taken from, but after the SDK and the
# key are found. monkeyc's progress lines are padded so the column stands still. Its exit
# status crosses the pipe as a sentinel awk exits with (pipefail is not portable), matched
# anywhere in a line, since monkeyc's last line may lack a newline.
EXPORT_STATUS := __monkeyc_status__:

## Build the signed .iq store bundle for EDITION, lite or premium [EDITION DEV_KEY EXPORT_DIR]
export:
ifeq ($(EDITION),dev)
	@echo "The development build is not exported: it has no store listing."
	@echo "Name a store edition:  make export EDITION=lite  or  make export EDITION=premium"
	@exit 1
else
	@test -n "$(APP_VERSION)" || { echo "No MAJOR.MINOR.PATCH application version found in $(VERSION_MANIFEST)."; exit 1; }
	@python3 tools/check-manifests.py >/dev/null || { \
	  echo "The manifests fail make check-manifests (an id, a drift): run it for the details."; exit 1; }
	$(require_sdk)
	$(require_key)
	$(stamp)
	@rm -f "$(EXPORT)"
	@echo "Exporting $(EXPORT) for every product in $(MANIFEST)..."
	@rm -rf "$(EXPORT_STAGE)" && mkdir -p "$(EXPORT_STAGE)"
	@{ $(MONKEYC) $(EXPORT_FLAGS) -o "$(EXPORT_STAGE)/$(APP).iq"; echo "$(EXPORT_STATUS)$$?"; } | awk -v s='$(EXPORT_STATUS)' '\
	  (i = index($$0, s)) > 0 { if (i > 1) print substr($$0, 1, i - 1); \
	    status = substr($$0, i + length(s)); fflush(); next } \
	  $$0 ~ /^[0-9]+ OUT OF [0-9]+ DEVICES BUILT$$/ { \
	    printf "%*d OUT OF %s DEVICES BUILT\n", length($$4), $$1, $$4; fflush(); next } \
	  { print; fflush() } \
	  END { exit status + 0 }'
	@mv "$(EXPORT_STAGE)/$(APP).iq" "$(EXPORT)"
	@echo "Export complete: $(EXPORT)"
endif

# The three manifests duplicate the product list, and everything else but the application id,
# the version and (the development build's) the entry point. Checked rather than generated.
# Pure Python, no SDK.
## Check that the three manifests agree, and that each has its own application id
check-manifests:
	@echo "Checking the manifests against each other..."
	@python3 tools/check-manifests.py

# Nothing of the development build (the switch, the timed face, the menu, the measurements)
# may be in a store build. tools/check-dev-leak.py checks each jungle's exclusions and the
# sources, and searches the Lite and Premium .prg in BUILD_DIR, the files beside them, and every
# member of each bundle in EXPORT_DIR, for the development build's strings, ids and names, which
# it reads from dev/. Pure Python: it checks what is built and says what is not, so on a bare
# clone (make check) it checks the jungles and the sources alone.
#
# Both read the three programs by their names in BUILD_DIR, as build writes them there. An OUTPUT
# from the command line would name one file for all three, and leave the check reading other,
# possibly stale, programs: it is refused.
LEAK_DIRS = --build-dir "$(or $(BUILD_DIR),.)" --export-dir "$(EXPORT_DIR)"
define refuse_output
@test "$(origin OUTPUT)" = file || { \
  echo "make $@ reads CateyeTime.prg, CateyeTimePremium.prg and CateyeTimeDev.prg from BUILD_DIR,"; \
  echo "so it takes no OUTPUT: name their directory with BUILD_DIR."; exit 1; }
endef
## Check the jungles' exclusions and the sources, and that no store build in BUILD_DIR or bundle in EXPORT_DIR holds anything of the development build [BUILD_DIR EXPORT_DIR]
check-dev-leak:
	$(refuse_output)
	@echo "Checking the store builds for the development build..."
	@python3 tools/check-dev-leak.py $(LEAK_DIRS)

# The same check with the three builds made first, so that none is missing or stale.
## Build Lite, Premium and the development build for DEVICE, then check that no store build, nor a bundle in EXPORT_DIR, holds anything of the development build [DEVICE DEV_KEY BUILD_DIR EXPORT_DIR]
check-store:
	$(refuse_output)
	@$(SUBMAKE) --no-print-directory build EDITION=lite
	@$(SUBMAKE) --no-print-directory build EDITION=premium
	@$(SUBMAKE) --no-print-directory build EDITION=dev
	@echo "Checking the store builds for the development build..."
	@python3 tools/check-dev-leak.py --require $(LEAK_DIRS)

# Lite must build byte for byte the same with and without the Premium-only files, and the
# development build's.
## The products check-lite compares Lite on
DEVICES ?= $(DEVICE)
## Check that nothing of Premium or of the development build reaches the Lite build [DEVICES DEV_KEY]
check-lite:
	$(require_sdk)
	$(require_key)
	@SDK_BIN="$(SDK_BIN)" DEV_KEY="$(DEV_KEY)" tools/check-lite-invariant.sh $(DEVICES)

# The settings are written down three times: for the watch's menu, for the phone's screen and
# as properties. Pure Python, no SDK.
## Check that the settings agree on the watch, on the phone and in their properties
check-settings:
	@echo "Checking the settings..."
	@python3 tools/check-settings.py

# What the build carries of the font's licence (issue #51) is fonts/OFL-Fredoka.txt word for word:
# the About page's copyright line, and the licence page's blocks and the list that loads them.
# Pure Python, no SDK.
## Check that the About page's copyright line and the licence page's text are the font's licence, word for word
check-licence:
	@echo "Checking the font's licence in the build..."
	@python3 tools/check-licence.py

# A day of always-on, laid out from the fonts make artwork draws, on every resolution: under 10 % of
# the screen lit in every minute, no pixel lit two minutes running (design/DESIGN.md §10). Pure
# Python, no SDK and no Pillow.
## Check that always-on keeps to the burn-in limits on every resolution, a day of it simulated
check-always-on:
	@echo "Checking always-on against the burn-in limits..."
	@python3 tools/check-always-on.py

# Every rainbow iris on every resolution, laid out under each pupil and openness as the watch draws
# it: the band against the pupil must be the one its name says, red or violet (design/DESIGN.md §5.5,
# issue #71). Pure Python, no SDK and no Pillow.
## Check that each rainbow iris shows its named band against the pupil, every pupil and openness
check-irises:
	@echo "Checking the rainbows' bands against the pupil..."
	@python3 tools/check-irises.py

# Every date the face can write, laid out from the Date font make artwork draws, on every resolution:
# its ink at least 7 % of the face's side clear of the eyes, the seconds prints and the hour ticks
# (design/DESIGN.md §4.5). Pure Python, no SDK and no Pillow.
## Check that the widest date clears the eyes, the trail and the ticks on every resolution
check-date:
	@echo "Checking the date's clearance..."
	@python3 tools/check-date.py

# What release.yml checks before it builds anything, run here before the tag exists: the
# manifests, CHANGELOG.md's dated section and the store texts. Prints the release's notes.
## Check that VERSION (x.y.z, no v) can be tagged: the manifests, CHANGELOG.md and the store texts [VERSION]
check-release:
	@test -n "$(VERSION)" || { echo "Name the release:  make check-release VERSION=x.y.z"; exit 1; }
	@python3 tools/release-notes.py "v$(VERSION)"

# release.yml runs on tags alone, so no pull request exercises its check: its refusals are
# tested here, on made-up trees.
## Test the refusals of the release check, tools/release-notes.py
test-release:
	@echo "Testing the release check..."
	@python3 tools/test-release-notes.py

# tools/sideload.sh's log step, played against stubs of the libmtp tools on a made-up
# listing, so no watch is reached. Needs sh, awk and perl; no SDK.
## Test sideload's device log step against a made-up watch
test-sideload:
	@echo "Testing the device log step of sideload..."
	@python3 tools/test-sideload.py

# Every check that needs no SDK, so it runs on a bare clone.
## Run the consistency checks: the manifests, the settings, the font's licence in the build, always-on's burn-in limits, the rainbows' bands, the development build's exclusions, the release check, sideload's device log step, and the help
check: check-manifests check-settings check-licence check-always-on check-irises check-date check-dev-leak test-release test-sideload check-help

# The paws, the eyes and the rest of what the face draws, as fonts and bitmaps in
# resources-<shape>-<W>x<H>/ (docs/graphics.md). tools/make-artwork.py draws them from the
# design's outlines. It needs Pillow, and check-artwork the version the artwork was drawn
# with, since it compares pixels: the family's pin, which garmin-graphics-generator's
# environment has; and numpy for the rainbows.
GRAPHICS_PILLOW_VERSION := 11.3.0
# And numpy, for the rainbow irises (issue #71), which tools/make-artwork.py imports for them alone:
# the version garmin-graphics-generator's environment has, and CI installs.
GRAPHICS_NUMPY_VERSION := 2.0.2
## garmin-graphics-generator's virtual environment, whose Pillow draws the artwork
GRAPHICS_VENV ?= $(HOME)/.local/share/venvs/garmin-graphics-generator
## The Python the artwork is drawn with: GRAPHICS_VENV's, else python3
GRAPHICS_PYTHON ?= $(shell test -x "$(GRAPHICS_VENV)/bin/python" && printf '%s' "$(GRAPHICS_VENV)/bin/python" || echo python3)

define require_pillow
@have=$$("$(GRAPHICS_PYTHON)" -c 'import PIL; print(PIL.__version__)' 2>/dev/null); \
  test "$$have" = "$(GRAPHICS_PILLOW_VERSION)" || { \
  echo "make $@ needs Pillow $(GRAPHICS_PILLOW_VERSION); $(GRAPHICS_PYTHON) has $${have:-none}."; \
  echo "Install it there, or name another Python with GRAPHICS_PYTHON."; exit 1; }
endef

define require_numpy
@have=$$("$(GRAPHICS_PYTHON)" -c 'import numpy; print(numpy.__version__)' 2>/dev/null); \
  test "$$have" = "$(GRAPHICS_NUMPY_VERSION)" || { \
  echo "make $@ needs numpy $(GRAPHICS_NUMPY_VERSION); $(GRAPHICS_PYTHON) has $${have:-none}."; \
  echo "Install it there, or name another Python with GRAPHICS_PYTHON."; exit 1; }
endef

## Draw the face's artwork for every resolution [GRAPHICS_PYTHON]
artwork:
	$(require_pillow)
	$(require_numpy)
	@echo "Drawing the artwork..."
	@"$(GRAPHICS_PYTHON)" tools/make-artwork.py

## Check that the artwork is what tools/make-artwork.py draws [GRAPHICS_PYTHON]
check-artwork:
	$(require_pillow)
	$(require_numpy)
	@echo "Checking the artwork..."
	@"$(GRAPHICS_PYTHON)" tools/make-artwork.py --check

# The launcher icons: garmin-graphics-generator's icons command, with tools/launcher_icon.py
# as its renderer. Run through GRAPHICS_PYTHON, so that one Pillow draws and checks them. The
# products come from manifest.xml, whose list Premium's repeats. The store cover,
# store/lite/graphics/CateyeTimeCover.png, is the same drawing at 500 x 500; the command knows
# nothing of it, so the renderer, run as a script, writes it, and checks it with the icons.
GRAPHICS_TOOL_VERSION := 0.8.1
ICONS_TOOL = "$(GRAPHICS_PYTHON)" -c 'import sys; from garmin_graphics_generator.cli import main; \
  sys.argv[0] = "garmin-graphics-generator"; sys.exit(main())'
ICONS_README := --readme docs/graphics.md --readme-anchor 'Each supported product is mapped to the icon its device asks for'

define require_graphics_tool
@"$(GRAPHICS_PYTHON)" -c 'import sys; from importlib.metadata import version; \
  number = lambda v: tuple(int(part) for part in v.split(".")[:3]); \
  raise SystemExit(number(version("garmin_graphics_generator")) < number(sys.argv[1]))' \
  '$(GRAPHICS_TOOL_VERSION)' 2>/dev/null || { \
  echo "make $@ needs garmin-graphics-generator $(GRAPHICS_TOOL_VERSION) or newer, installed for $(GRAPHICS_PYTHON)."; exit 1; }
endef

## Draw the launcher icons and the store cover, and write their mapping and docs/graphics.md's table [GRAPHICS_PYTHON]
icons:
	$(require_pillow)
	$(require_graphics_tool)
	@echo "Drawing the launcher icons..."
	@$(ICONS_TOOL) icons -R tools/launcher_icon.py $(ICONS_README)
	@echo "Drawing the store cover..."
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py cover

## Check the launcher icons, their mapping, docs/graphics.md's table and the store cover [GRAPHICS_PYTHON]
check-icons:
	$(require_pillow)
	$(require_graphics_tool)
	@echo "Checking the launcher icons..."
	@$(ICONS_TOOL) icons $(ICONS_README) --check
	@"$(GRAPHICS_PYTHON)" tools/launcher_icon.py check

# check-icons compares the mapping with the SDK's device definitions only where it finds them,
# and passes without them; this check fails without them. CI runs it in the tester image.
## Check each product's icon size against its device definition; needs the SDK's devices
check-icon-sizes:
	@echo "Checking the launcher icons' sizes against the device definitions..."
	@python3 tools/check-icon-sizes.py

# The store and README images (#17), captured by garmin-graphics-generator: the Connect IQ
# simulator in a container, CI's tester image, under Xvfb, so no desktop simulator and no SDK
# here. tools/make-graphics.py holds the inventory, the moments and settings each image shows;
# each is a build of its own through graphics.jungle, which freezes the clock (capture/), and the
# face draws it with its own code. The tester image is a private package: docker login ghcr.io
# first. It is amd64 only, so an arm64 machine runs it emulated, a minute or so a frame.
#
# Writes store/lite/graphics/: CateyeTimeCapture.png, the raw screen; CateyeTime1.png to 4.png,
# the gallery and the README's, 200 px wide; and CateyeTimeHero.png with its 900 x 450 banner,
# five watches by the hero generator ghg, run through uv's uvx, pinned, so the same captures make
# the same heroes. Run it again whenever what the face draws changes: nothing reports the images
# stale.
## The container platform for graphics and preview; the tester image is amd64 only
PLATFORM ?= linux/amd64
## The hero's layout, one of ghg's five-watch ones; empty for tools/make-graphics.py's default
HERO_LAYOUT ?=
## Capture the store gallery and make the hero into store/lite/graphics [HERO_LAYOUT PLATFORM GRAPHICS_PYTHON]
graphics:
	$(require_pillow)
	$(require_graphics_tool)
	@"$(GRAPHICS_PYTHON)" tools/make-graphics.py $(if $(PLATFORM),--platform $(PLATFORM),) \
	  $(if $(HERO_LAYOUT),--hero-layout $(HERO_LAYOUT),)

# The same frames at full size, on a labelled contact sheet, for review, and a candidate hero in
# each of HERO_LAYOUTS, on a sheet of their own, for picking the layout. Writes nothing outside
# PREVIEW_DIR, which .gitignore ignores.
PREVIEW_DIR := .dev/scratchpad/preview
## The layouts preview makes a candidate hero in, space-separated; empty for the default
HERO_LAYOUTS ?=
## Capture the frames onto a contact sheet, and candidate heroes, in .dev/scratchpad/preview [DEVICE HERO_LAYOUTS PLATFORM GRAPHICS_PYTHON]
preview:
	$(require_pillow)
	$(require_graphics_tool)
	@"$(GRAPHICS_PYTHON)" tools/make-graphics.py --preview $(PREVIEW_DIR) -d $(DEVICE) \
	  $(if $(PLATFORM),--platform $(PLATFORM),) $(foreach layout,$(HERO_LAYOUTS),--hero-layout $(layout))
	@echo "Contact sheet: $(PREVIEW_DIR)/contact-sheet.png"
	@if [ -f "$(PREVIEW_DIR)/heroes.png" ]; then echo "Candidate heroes: $(PREVIEW_DIR)/heroes.png"; fi

## Remove build output, and the About page's build stamps
clean:
	@rm -Rf CateyeTime*.prg CateyeTime*-settings.json test_build* *.debug.xml gen/ internal-mir/ external-mir/ export/ bin/ \
	  manifest-trial.xml trial/ $(STAMP_DIRS)
	@echo "Clean complete."

# The help is the "## " line above each target and ?= variable; tools/make-help.py
# (as in Matrix Time) reads them out, with the values make passes in.
## List the targets and the variables
help:
	@python3 tools/make-help.py Makefile \
	  $(foreach v,$(shell python3 tools/make-help.py Makefile --variables),'$(v)=$(subst ','\'',$($(v)))')
	@test -x "$(SDK_BIN)/monkeyc" || echo "No Connect IQ SDK at SDK_BIN: the targets that run the SDK locally need one."

# Fails on a target in .PHONY, or a ?= variable, with no "## " line above it.
## Check that every target and variable has help
check-help:
	@echo "Checking the help..."
	@python3 tools/make-help.py Makefile --check
