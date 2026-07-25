#!/usr/bin/env node

const { spawnSync } = require("node:child_process");
const path = require("node:path");

if (process.platform !== "android" || process.arch !== "arm64") {
  console.error("codex-mobile-termux requires Termux on an ARM64 Android device.");
  process.exit(1);
}

const args = process.argv.slice(2);
const isUninstall = args[0] === "uninstall";
const script = path.resolve(
  __dirname,
  "..",
  isUninstall ? "uninstall.sh" : "install.sh"
);
const scriptArgs = isUninstall ? args.slice(1) : args;

const result = spawnSync("bash", [script, ...scriptArgs], {
  stdio: "inherit",
  env: process.env
});

if (result.error) {
  console.error(`Unable to start the command: ${result.error.message}`);
  process.exit(1);
}

process.exit(result.status ?? 1);
