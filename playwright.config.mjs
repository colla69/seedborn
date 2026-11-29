// Browser tests of the web build in build/web/. Run them with ./scripts/web_test.sh,
// which exports the build first.
import { defineConfig } from "@playwright/test";

const phone = (name, width, height, scale, browserName = "chromium") => ({
  name,
  use: {
    browserName,
    viewport: { width, height },
    deviceScaleFactor: scale,
    isMobile: true,
    hasTouch: true,
  },
});

export default defineConfig({
  testDir: "web-tests",
  outputDir: "build/web-test-results",
  timeout: 90_000,
  reporter: [["list"], ["html", { outputFolder: "build/web-test-report", open: "never" }]],
  use: {
    baseURL: "http://127.0.0.1:8060/",
    // No graphics card in CI: WebGL runs on the CPU.
    trace: "retain-on-failure",
  },
  projects: [
    // Safari, as on the owner's iPhone.
    phone("iphone-safari", 390, 844, 3, "webkit"),
    phone("small-android", 360, 640, 2),
  ].map((project) =>
    project.use.browserName === "chromium"
      ? {
          ...project,
          use: {
            ...project.use,
            // No graphics card in CI: WebGL runs on the CPU.
            launchOptions: {
              args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"],
            },
          },
        }
      : project,
  ),
  webServer: {
    command: "python3 -m http.server 8060 --bind 127.0.0.1 --directory build/web",
    url: "http://127.0.0.1:8060/index.html",
    reuseExistingServer: true,
    stdout: "ignore",
    stderr: "ignore",
  },
});
