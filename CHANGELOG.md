# Changelog

All notable changes to these actions are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions follow
[Semantic Versioning](https://semver.org/) and are independent of the `sunmi` CLI.

## [Unreleased]

### Added
- `setup` (also the repository root action): install the `sunmi` CLI from GitHub releases
  or the Serverless Registry and export credentials.
- `publish`: create-or-upgrade an app in the Sunmi App Store, with outputs and a job summary.
- `sync-listing`: update the store listing from `sunmi.toml`.
- `audit`: show audit status or wait for an audit result.
