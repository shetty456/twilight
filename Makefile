FLUTTER := fvm flutter
DART    := fvm dart
API_BASE_URL ?= https://origin.triveniapp.com/api/v1/
WEB_PORT ?= 3000
APP ?= deeksha
APP_DIR := apps/$(APP)
AVAILABLE_APPS := $(patsubst apps/%/pubspec.yaml,%,$(wildcard apps/*/pubspec.yaml))

.PHONY: help setup get analyze format format-check test clean gen check-app run run-deeksha-web run-sneha-local run-sneha-web srusti-web build-apk build-apk-debug build-aab build-ipa

help: ## Show available commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

setup: ## Install FVM SDK and resolve dependencies
	fvm install
	$(FLUTTER) pub get

get: ## Resolve workspace dependencies
	$(FLUTTER) pub get

analyze: ## Run static analysis
	$(FLUTTER) analyze

format: ## Format all Dart code in-place
	$(DART) format .

format-check: ## Check formatting without modifying files
	$(DART) format . --set-exit-if-changed

test: ## Run all tests
	bash scripts/test_workspace.sh

clean: ## Clean all build artifacts
	$(FLUTTER) clean

gen: ## Run code generation (Freezed, json_serializable)
	$(DART) run build_runner build --delete-conflicting-outputs

check-app:
	@test -f "$(APP_DIR)/pubspec.yaml" || { echo "Unknown app '$(APP)'. Available: $(AVAILABLE_APPS)" >&2; exit 1; }

run: check-app ## Run selected app against the testing backend (APP=deeksha by default)
	cd "$(APP_DIR)" && bash ../../scripts/flutter_app.sh run --dart-define=APP_ENV=development --dart-define=API_BASE_URL="$(API_BASE_URL)"


build-apk: check-app ## Build release APK for selected app
	cd "$(APP_DIR)" && bash ../../scripts/flutter_app.sh build apk --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL="$(API_BASE_URL)"

build-apk-debug: check-app ## Build debug APK for selected app
	cd "$(APP_DIR)" && bash ../../scripts/flutter_app.sh build apk --debug --dart-define=APP_ENV=development --dart-define=API_BASE_URL="$(API_BASE_URL)"

build-aab: check-app ## Build release AAB (Play Store) for selected app
	cd "$(APP_DIR)" && bash ../../scripts/flutter_app.sh build appbundle --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL="$(API_BASE_URL)"

build-ipa: check-app ## Build iOS release archive for selected app
	cd "$(APP_DIR)" && bash ../../scripts/flutter_app.sh build ipa --release --dart-define=APP_ENV=production --dart-define=API_BASE_URL="$(API_BASE_URL)"

run-deeksha-web: API_BASE_URL = http://localhost:8001/api/v1/
run-deeksha-web: ## Run Deeksha in Chrome against local Origin (override API_BASE_URL for Compose)
	cd apps/deeksha && bash ../../scripts/flutter_app.sh run -d chrome --web-hostname=localhost --web-port=$(WEB_PORT) --dart-define=APP_ENV=development --dart-define=API_BASE_URL="$(API_BASE_URL)"

run-sneha-local: ## Run Sneha against localhost:8000 (Android emulator uses 10.0.2.2)
	$(MAKE) run APP=sneha API_BASE_URL="http://$(if $(filter android,$(PLATFORM)),10.0.2.2,localhost):8000/api/v1/"

run-sneha-web: ## Run Sneha at localhost:3000 against backend localhost:8000 (WEB_PORT=3000)
	cd apps/sneha && bash ../../scripts/flutter_app.sh run -d chrome --web-hostname=localhost --web-port=$(WEB_PORT) --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://localhost:8000/api/v1/

srusti-web: ## Run Dinachari in Chrome at localhost:3000 (override WEB_PORT)
	cd apps/srusti && $(FLUTTER) run -d chrome --web-hostname=localhost --web-port=$(WEB_PORT) --no-web-resources-cdn

.PHONY: run-sneha-chat-preview
run-sneha-chat-preview: ## Run development-only chat and People fixtures at localhost:3000
	cd apps/sneha && bash ../../scripts/flutter_app.sh run -d chrome --web-hostname=localhost --web-port=$(WEB_PORT) --dart-define=APP_ENV=development --dart-define=API_BASE_URL=http://localhost:8000/api/v1/ --dart-define=SNEHA_CHAT_MOCK=true --dart-define=SNEHA_DISCOVERY_MOCK=true
