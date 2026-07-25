#!/usr/bin/env node

const { spawnSync } = require("node:child_process");
const path = require("node:path");

if (process.platform !== "android" || process.arch !== "arm64") {
  console.error("codex-mobile-termux requires Termux on an ARM64 Android device.");
  process.exit(1);
}

const installScript = path.resolve(__dirname, "..", "install.sh");
const result = spawnSync("bash", [installScript, ...process.argv.slice(2)], {
  stdio: "inherit",
  env: process.env
});

if (result.error) {
  console.error(`Unable to start the installer: ${result.error.message}`);
  process.exit(1);
}

process.exit(result.status ?? 1);
