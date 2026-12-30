# Changelog

All notable changes to the Dixlase one-line installer (`install.php`, served at `install.dixlase.net`) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the installer follows Semantic Versioning. Its version is independent of Dixlase core: `--version` selects the core version to install, not the installer's. The installer version is shown under the banner.

A release is cut when the script's behaviour changes, and `install.dixlase.net` is updated to serve the latest release at the same time.

## [0.1.9] — 2026-12-30

### Fixed

- A PHP whose path contains a space, such as Laravel Herd's on macOS, no longer breaks the install's PHP commands. The application key was not generated and a warning was shown; the `storage:link` fallback and a local `composer.phar` had the same problem (#61).

### Changed (docs)

- The VPS guide runs the site in its own PHP-FPM pool as `dixlase`, and runs every `artisan` command as `dixlase`. The distribution's default pool runs as `www-data`, which cannot write the site's files, so a site set up by the guide answered with a 500 (#59).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh. If an earlier run warned that it could not generate the application key, the core creates the key on the first visit, so the site needs nothing either.

## [0.1.8] — 2026-12-18

### Fixed

- The warning about a PHP that lacks security fixes names PHP's releases of 2026-12-17 (8.3.38, 8.4.29, 8.5.14) and covers PHP 8.6 (8.6.1). It still named the releases of 2026-10-21, so PHP 8.3.36 and 8.3.37 passed without a warning. A test now fails when a PHP branch that CI runs has no entry (#56).

### Changed (docs)

- The deployment guides state the supported database floors (MySQL 8.4+, MariaDB 10.11+) and no longer offer PostgreSQL (#55).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh. If it now warns about your PHP, update PHP before or after installing; the warning does not stop the install.

## [0.1.7] — 2026-11-08

### Changed

- The completion message gives the short `php scripts/serve.php` to start the local server when the installed core has it (core v0.2.9 and later). An older core still gets the long command (#50).

### Changed (docs)

- The README and the local development guide lead with `php scripts/serve.php` and keep the long command for sites without the script (#50).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh.

## [0.1.6] — 2026-11-06

### Changed

- The Composer path no longer shows the core's post-create message (its own "Installation Complete!" box and next steps), which repeated the installer's completion message and listed steps the installer or the install wizard already does. The core's other post-create lines still show, and the full output stays in the log file (#42).

### Changed (docs)

- The README says that the installer provides no mail delivery: an SMTP server or an external mail service is needed, and two-factor authentication cannot be turned on until mail is set up and tested in the admin panel. Prerequisites and the VPS guide mention it too (#44).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh.

## [0.1.5] — 2026-11-06

### Added

- A new install's `.env` records `DIXLASE_INSTALL_METHOD=oneliner`, so the core's setup wizard can choose its defaults and guidance for a one-line install. It is set on both delivery paths — on the Composer path it replaces the `composer` that `create-project` wrote — on the commented placeholder in `.env.example`, or appended when there is none. A `.env` that existed before the run (a reinstall) is left alone. A core that does not read the variable ignores it (#38).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh. The setup wizard reads `DIXLASE_INSTALL_METHOD` from core v0.2.6; an older core ignores it.

## [0.1.4] — 2026-11-04

### Changed

- `--method=composer` resolves `dixlase/dixlase-core` from Packagist. It no longer adds the GitHub repository as a VCS repository (with `no-api` when anonymous), so the Composer path needs neither `git` nor any GitHub API call to find the package. A token is still passed to Composer through `COMPOSER_AUTH` when one is set, and the release ZIP path is unchanged (#34).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh.

## [0.1.3] — 2026-10-22

### Added

- The PHP check warns when the running PHP is missing the latest security fixes for its branch (8.3.36 / 8.4.27 / 8.5.12), and says that updating Dixlase never updates PHP. The install still continues. The docs gain "Keeping PHP up to date" (#23).

### Fixed

- `public/storage` is now the relative link `../storage/app/public`, so it keeps working when the site is moved or installed locally and uploaded (shared hosting, Path B). It was an absolute link from `artisan storage:link`, which then pointed at the local machine and every public-disk file answered 404. An existing `public/storage` is left alone, and `artisan storage:link` remains the fallback (#24).
- The permission step skips symbolic links under `storage/` and `bootstrap/cache/`. It followed them and changed the mode of their targets, which may lie outside the install directory (#25).

### Upgrade notes

Nothing to do for the installer: every run downloads the script afresh.

- A site installed with 0.1.2 or earlier has an absolute `public/storage` link. If the site was moved or uploaded after installing (shared hosting, Path B) and public files answer 404, recreate the link from the site root: `rm public/storage && ln -s ../storage/app/public public/storage`.
- If the installer now warns about PHP, update PHP itself — see [Keeping PHP up to date](docs/index.md#keeping-php-up-to-date). Updating Dixlase never updates PHP.

## [0.1.2] — 2026-10-10

### Fixed

- `--method=composer` works without a GitHub token: the installer always points Composer at the core's GitHub repository (it is not on Packagist), and without a token has Composer read it with `git` rather than the rate-limited GitHub API (#19).
- The Composer path no longer passes `--stability=dev`, which made a token-authenticated install without `--version` pick the unreleased `dev-main` instead of the latest tagged release (#19).
- When `composer create-project` fails, the hint lists the real causes and suggests `--method=zip`, instead of saying a token is needed for a private repository (#19).

### Changed

- The README and docs describe the GitHub token as optional: it only raises the GitHub API rate limit or reaches a private fork (#19).

### Upgrade notes

Nothing to do: every run downloads the script afresh. A GitHub token is no longer needed for any delivery path.

## [0.1.1] — 2026-10-03

### Added

- The banner shows the installer version (`Installer v0.1.1`) (#17).
- This changelog, and a test that keeps the version constant and the newest changelog entry in step (#17).

### Changed

- The README explains how to run a fixed installer version from its tag, and that `--version` selects the core version.

### Upgrade notes

Nothing to do: every run downloads the script afresh.

## [0.1.0] — 2026-10-01

Initial public release, published with Dixlase 0.1.0 (Beta 1).

### Added

- `curl -sS https://install.dixlase.net | php` installs Dixlase with `composer create-project` when Composer is available, and otherwise from the GitHub release ZIP, verified against the release's `checksums.sha256`.
- Interactive and non-interactive modes, `--dir`, `--version`, `--method`, `--no-composer`, `--no-build`, `--yes` and `--force-reinstall`.
- Environment checks: PHP 8.3 or later with the required extensions, and the Node range the asset build needs (the build is skipped with a notice when Node does not fit).
- Refuses to install over an existing site unless `--force-reinstall` is given (which keeps its `APP_KEY`), and works in a private temporary directory.
- The completion message recommends SQLite for a quick start, and shows how to run PHP's built-in server with four workers and when to restart it.
- English and Japanese messages through `./convert-comments.sh`.
- Released under the MIT License.
