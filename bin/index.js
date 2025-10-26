#!/usr/bin/env node

const { spawn } = require("child_process");
const path = require("path");
const fs = require("fs");
const os = require("os");

// Путь к bash скрипту
const scriptPath = path.join(__dirname, "..", "scripts", "install.sh");

// Проверяем операционную систему
const isWindows = os.platform() === "win32";

// Проверяем наличие bash
function checkBash() {
  const shells = isWindows ? ["bash.exe", "wsl.exe", "sh.exe"] : ["bash", "sh"];

  for (const shell of shells) {
    try {
      const result = require("child_process").execSync(
        `which ${shell} 2>/dev/null`
      );
      if (result) return shell;
    } catch (e) {
      continue;
    }
  }
  return null;
}

function main() {
  console.log("🚀 Expo Bootstrap - Production-ready starter\n");

  // Проверяем наличие bash
  const shell = checkBash();

  if (!shell) {
    console.error("❌ Error: Bash is required to run this script.");

    if (isWindows) {
      console.log("\n📦 To fix this on Windows:");
      console.log(
        "1. Install Git for Windows (includes Git Bash): https://git-scm.com/download/win"
      );
      console.log("2. Or use Windows Subsystem for Linux (WSL)");
      console.log("3. Then run this command again\n");
    } else {
      console.log("\n📦 Please install bash and try again.\n");
    }

    process.exit(1);
  }

  // Делаем скрипт исполняемым
  if (!isWindows) {
    try {
      fs.chmodSync(scriptPath, "755");
    } catch (e) {
      // Ignore
    }
  }

  // Запускаем bash-скрипт
  const child = spawn(shell, [scriptPath], {
    stdio: "inherit",
    shell: false,
    env: process.env,
  });

  child.on("exit", (code) => {
    process.exit(code);
  });

  child.on("error", (err) => {
    console.error("❌ Failed to run installation script:", err.message);
    process.exit(1);
  });
}

// Обрабатываем Ctrl+C
process.on("SIGINT", () => {
  console.log("\n\n👋 Installation cancelled");
  process.exit(0);
});

// Запускаем
main();
