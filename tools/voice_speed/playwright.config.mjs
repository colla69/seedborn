// Browser run of the voice speed test (issue #115), apart from the game's browser tests.
// Run it with ./tools/voice_speed/check.sh, which exports the test scene first.
import { defineConfig } from "@playwright/test";

export default defineConfig({
  testDir: ".",
  testMatch: "voice_speed.spec.mjs",
  outputDir: "../../build/voice_speed/test-results",
  timeout: 120_000,
  reporter: [["list"]],
  use: { baseURL: "http://127.0.0.1:8061/" },
  projects: [
    {
      name: "chromium",
      use: {
        browserName: "chromium",
        // No graphics card in CI: WebGL runs on the CPU, as in the game's playwright.config.mjs.
        launchOptions: {
          args: [
            "--autoplay-policy=no-user-gesture-required",
            "--use-angle=swiftshader",
            "--enable-unsafe-swiftshader",
            "--ignore-gpu-blocklist",
          ],
        },
      },
    },
    { name: "webkit", use: { browserName: "webkit" } },
  ],
  webServer: {
    command: "python3 -m http.server 8061 --bind 127.0.0.1 --directory build/voice_speed/web",
    cwd: "../..",
    url: "http://127.0.0.1:8061/index.html",
    reuseExistingServer: true,
    stdout: "ignore",
    stderr: "ignore",
  },
});
