// The web build on a phone: it starts, the buttons work, and a finger drag scrolls.
import { test, expect } from "@playwright/test";
import { openGame, state, tapButton, buttonCenter, drag, pinch } from "./game.mjs";

test("the game starts on the map", async ({ page }, info) => {
  await openGame(page);
  await page.screenshot({ path: info.outputPath("map.png") });
});

test("the globe page shows the planet among stars", async ({ page }, info) => {
  await openGame(page);
  expect((await state(page)).stars).toBeUndefined();
  await tapButton(page, "GlobeButton");
  await expect.poll(async () => (await state(page)).stars ?? 0).toBeGreaterThan(0);
  await page.waitForTimeout(500);
  await page.screenshot({ path: info.outputPath("globe-stars.png") });
});

test("Evolve opens the skill tree and Back returns to the map", async ({ page }, info) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("TreeScreen");
  await page.screenshot({ path: info.outputPath("tree.png") });
  await tapButton(page, "BackButton");
  await expect.poll(async () => (await state(page)).screen).toBe("MapScreen");
});

test("a finger drag scrolls the skill tree up and down", async ({ page }) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("TreeScreen");
  const back = await buttonCenter(page, "BackButton");
  const viewport = page.viewportSize();
  // Start in the middle of the tree, below the top bar.
  const from = { x: viewport.width / 2, y: back.y + viewport.height * 0.3 };
  await drag(page, from, { x: from.x, y: from.y - viewport.height * 0.2 });
  await expect.poll(async () => (await state(page)).scroll[1]).toBeGreaterThan(0);
});

test("two fingers pinching together zoom the map out", async ({ page }, info) => {
  await openGame(page);
  const before = (await state(page)).zoom;
  expect(before).toBeGreaterThan(0);
  const viewport = page.viewportSize();
  // The map fills the screen, and its middle is clear of the floating panels.
  const center = { x: viewport.width / 2, y: viewport.height / 2 };
  await pinch(page, center, viewport.width * 0.6, viewport.width * 0.2);
  await expect.poll(async () => (await state(page)).zoom).toBeLessThan(before);
  await page.screenshot({ path: info.outputPath("map-far.png") });
});

// Zoomed out until the map rolls up, it draws the whole planet: 2,560 hexes, most with a
// mark. One call for each took 14,000 calls and made a still frame six times slower than
// near by, so the map must put each layer into a few calls.
const MAX_DRAW_CALLS = 400;

test("the whole planet on the map takes few draw calls", async ({ page }, info) => {
  await openGame(page);
  const viewport = page.viewportSize();
  const center = { x: viewport.width / 2, y: viewport.height / 2 };
  await pinch(page, center, viewport.width * 0.6, viewport.width * 0.24);
  // The map draws again once the zoom rests.
  await page.waitForTimeout(500);
  const { zoom, draw_calls: calls } = await state(page);
  info.annotations.push({ type: "draw calls", description: `${calls} at zoom ${zoom}` });
  console.log(`${info.project.name}: ${calls} draw calls at zoom ${zoom}`);
  expect(calls).toBeGreaterThan(0);
  expect(calls).toBeLessThan(MAX_DRAW_CALLS);
});

// The CI runner has no graphics card and draws only 2–13 frames per second. Every pinch
// step waits for a frame, so the tests that pinch out to the ball outlast the global 90 s
// limit on a slow run. They check that the pinch works, not how fast it is.
const SLOW_PINCH_TIMEOUT_MS = 240_000;

// Pinches out until the zoom no longer falls: the map has rolled up into the ball, where
// the zoom ends. Each pinch zooms out three times. Gives the farthest zoom.
async function pinchOutToTheBall(page, center, viewport) {
  let zoom = (await state(page)).zoom;
  for (let i = 0; i < 8; i++) {
    await pinch(page, center, viewport.width * 0.6, viewport.width * 0.2);
    const now = (await state(page)).zoom;
    if (now >= zoom) {
      return now;
    }
    zoom = now;
  }
  throw new Error(`the zoom still fell after 8 pinches: ${zoom}`);
}

test("the zoom ends at the ball, and pinching in from there zooms in", async ({ page }, info) => {
  test.setTimeout(SLOW_PINCH_TIMEOUT_MS);
  await openGame(page);
  const viewport = page.viewportSize();
  const center = { x: viewport.width / 2, y: viewport.height / 2 };
  const far = await pinchOutToTheBall(page, center, viewport);
  await pinch(page, center, viewport.width * 0.6, viewport.width * 0.2);
  expect((await state(page)).zoom).toBeCloseTo(far, 3);
  await page.screenshot({ path: info.outputPath("map-ball.png") });
  await pinch(page, center, viewport.width * 0.2, viewport.width * 0.6);
  await expect.poll(async () => (await state(page)).zoom).toBeGreaterThan(far);
  await page.waitForTimeout(500);
  await page.screenshot({ path: info.outputPath("map-back.png") });
});

test("History opens the history panel and Close shuts it", async ({ page }, info) => {
  await openGame(page);
  await tapButton(page, "HistoryButton");
  const closeShown = async () => "HistoryCloseButton" in (await state(page)).buttons;
  await expect.poll(closeShown).toBe(true);
  // The panel slides in for a quarter second.
  await page.waitForTimeout(500);
  await page.screenshot({ path: info.outputPath("history.png") });
  await tapButton(page, "HistoryCloseButton");
  await expect.poll(closeShown).toBe(false);
});

// The tree opens on the tier 1 page, and a sideways swipe moves it to the next tier
// ("The tree reads one tier at a time" in research/concept.md, 22 Dec 2026).
test("a sideways finger swipe moves the skill tree a page", async ({ page }) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("TreeScreen");
  const back = await buttonCenter(page, "BackButton");
  const viewport = page.viewportSize();
  const from = { x: viewport.width * 0.7, y: back.y + viewport.height * 0.3 };
  await drag(page, from, { x: from.x - viewport.width * 0.4, y: from.y });
  await expect.poll(async () => (await state(page)).scroll[0]).toBeGreaterThan(0);
});

// Enough steps for a steady reading. CI draws only a few frames per second, so
// 60 steps ran past SLOW_PINCH_TIMEOUT_MS on a slow runner.
const FPS_PINCH_STEPS = 20;

// Frames per second the game draws while two fingers pinch slowly, read from the
// frame count the game writes. The numbers go to the report; CI has no graphics card,
// so they say how the zoom compares before and after a change, not what a phone does.
async function pinchFps(page, center, apart, together) {
  const start = await state(page);
  const startTime = Date.now();
  await pinch(page, center, apart, together, FPS_PINCH_STEPS);
  const end = await state(page);
  return ((end.frames - start.frames) * 1000) / (Date.now() - startTime);
}

test("frames per second during a steady pinch on the map and on the ball", async ({ page }, info) => {
  test.setTimeout(SLOW_PINCH_TIMEOUT_MS);
  await openGame(page);
  const viewport = page.viewportSize();
  const center = { x: viewport.width / 2, y: viewport.height / 2 };
  const map = await pinchFps(page, center, viewport.width * 0.6, viewport.width * 0.4);
  await pinchOutToTheBall(page, center, viewport);
  await page.waitForTimeout(500);
  // A small pinch in, since a pinch out on the ball moves nothing.
  const ball = await pinchFps(page, center, viewport.width * 0.5, viewport.width * 0.6);
  const fps = `map ${map.toFixed(1)} fps, ball ${ball.toFixed(1)} fps`;
  info.annotations.push({ type: "fps", description: fps });
  console.log(`${info.project.name}: ${fps}`);
  expect(map).toBeGreaterThan(0);
  expect(ball).toBeGreaterThan(0);
});

// The report opens a new page with a filled-in GitHub issue, and the game's own page stays:
// the game has no save file. GitHub itself is not loaded, and no issue is submitted.
test("Report on GitHub in Debug opens a new issue page and the game stays", async ({ page, context }) => {
  await context.route("https://github.com/**", (route) =>
    route.fulfill({ contentType: "text/html", body: "<p>stand-in for GitHub</p>" }),
  );
  await openGame(page);
  const gameUrl = page.url();
  await tapButton(page, "BurgerButton");
  await expect.poll(async () => "DebugButton" in (await state(page)).buttons).toBe(true);
  // The menu may still slide in.
  await page.waitForTimeout(500);
  await tapButton(page, "DebugButton");
  await expect.poll(async () => (await state(page)).screen).toBe("Main");
  await expect.poll(async () => "ReportButton" in (await state(page)).buttons).toBe(true);
  const opened = context.waitForEvent("page");
  await tapButton(page, "ReportButton");
  const report = await opened;
  expect(report.url()).toMatch(/^https:\/\/github\.com\/(colla69\/seedborn\/issues\/new\?|login)/);
  expect(page.url()).toBe(gameUrl);
  expect((await state(page)).screen).toBe("Main");
});
