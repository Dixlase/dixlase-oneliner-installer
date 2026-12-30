#!/usr/bin/env bats
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 exc-D inc. Licensed under the MIT License. See LICENSE.

# Laravel Herd for macOS keeps PHP under "Application Support", so every shell
# command that starts PHP_BINARY has to quote it.

load 'helpers/test_helpers'

setup() {
    INSTALL_DIR="$BATS_TEST_TMPDIR/dixlase"
    REL_DIR="$BATS_TEST_TMPDIR/releases"
    PHP_DIR="$BATS_TEST_TMPDIR/Application Support/bin"
    mkdir -p "$REL_DIR" "$PHP_DIR"
    # A copy, not a symlink: PHP resolves symlinks when it sets PHP_BINARY.
    cp "$(php -r 'echo PHP_BINARY;')" "$PHP_DIR/php"
}

teardown() {
    stop_mock_github
}

install_zip() {
    VERSION="$(build_fake_release "$REL_DIR")"
    start_mock_github "$REL_DIR" "$VERSION"
    PATH="$PHP_DIR:$PATH" run run_installer_with_mock --method=zip --no-composer --no-build \
        --non-interactive --yes --version="$VERSION" --dir="$INSTALL_DIR"
}

@test "php path with a space: the copied PHP reports that path" {
    run "$PHP_DIR/php" -r 'echo PHP_BINARY;'
    [ "$status" -eq 0 ]
    [[ "$output" == *"/Application Support/bin/php" ]]
}

@test "php path with a space: the application key is generated" {
    install_zip
    [ "$status" -eq 0 ]
    [[ "$output" == *"Application key generated"* ]]
    grep -q '^APP_KEY=base64:' "$INSTALL_DIR/.env"
}

@test "php path with a space: the storage link falls back to artisan" {
    local fixtures="$BATS_TEST_TMPDIR/fixtures"
    mkdir -p "$fixtures"
    cp -R "$FIXTURES_DIR/dixlase-fake" "$fixtures/"
    rm -rf "$fixtures/dixlase-fake/storage/app"
    FIXTURES_DIR="$fixtures"
    install_zip
    [ "$status" -eq 0 ]
    [ -e "$INSTALL_DIR/.storage-link-by-artisan" ]
}

@test "php path with a space: a local composer.phar is run" {
    local path="$PHP_DIR:/usr/bin:/bin"
    if PATH="$path" command -v composer >/dev/null; then
        skip "composer is in /usr/bin, so the local composer.phar is not used"
    fi

    local work="$BATS_TEST_TMPDIR/work"
    mkdir -p "$work"
    # Leaves a marker and fails: only the way it is started matters here.
    echo '<?php touch(__DIR__ . "/composer-ran"); exit(1);' > "$work/composer.phar"
    cd "$work"

    PATH="$path" run php "$INSTALL_PHP" --method=composer --no-build --non-interactive --yes \
        --dir="$INSTALL_DIR"
    [ -e "$work/composer-ran" ]
}
