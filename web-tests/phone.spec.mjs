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

test("Evolve opens the three trees and Back returns to the map", async ({ page }, info) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("ThreeTreeScreen");
  await page.screenshot({ path: info.outputPath("three-trees.png") });
  await tapButton(page, "BackButton");
  await expect.poll(async () => (await state(page)).screen).toBe("MapScreen");
});

test("with Three trees off, Evolve opens the old skill tree and Back returns to the map", async ({ page }, info) => {
  test.setTimeout(150_000);
  await openOldTree(page);
  await page.screenshot({ path: info.outputPath("tree.png") });
  await tapButton(page, "BackButton");
  await expect.poll(async () => (await state(page)).screen).toBe("MapScreen");
});

// Turns the Debug switch "Three trees" off, starts a new game and opens its old skill tree.
async function openOldTree(page) {
  await openGame(page);
  await tapButton(page, "BurgerButton");
  await expect.poll(async () => "DebugButton" in (await state(page)).buttons).toBe(true);
  // The menu may still slide in.
  await page.waitForTimeout(500);
  await tapButton(page, "DebugButton");
  await expect.poll(async () => "ThreeTreesToggle" in (await state(page)).buttons).toBe(true);
  await dragUntilShown(page, "ThreeTreesToggle");
  await tapButton(page, "ThreeTreesToggle");
  // Mild on, so Mild no longer matches the kept game, and Back starts a new game that
  // plays the old tree. A new seed would be a random planet, which can open with an
  // event choice over the Evolve button; the seed stays TEST_SEED.
  await dragUntilShown(page, "MildToggle");
  await tapButton(page, "MildToggle");
  await dragUntilShown(page, "BackButton");
  await tapButton(page, "BackButton");
  // The new game and its tree screen are slow to draw on CI's processor.
  const slow = { timeout: 20_000 };
  await expect.poll(async () => (await state(page)).screen, slow).toBe("MapScreen");
  // The new map can name its screen before its buttons are laid out.
  await expect.poll(async () => "EvolveButton" in (await state(page)).buttons, slow).toBe(true);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen, slow).toBe("TreeScreen");
}

test("a finger drag scrolls the skill tree up and down", async ({ page }) => {
  test.setTimeout(150_000);
  await openOldTree(page);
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

test("Book in the menu opens the history panel and Close shuts it", async ({ page }, info) => {
  await openGame(page);
  // The book is the first entry of the menu, which the top button of the rail opens.
  await tapButton(page, "BurgerButton");
  await expect.poll(async () => "HistoryButton" in (await state(page)).buttons).toBe(true);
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
  test.setTimeout(150_000);
  await openOldTree(page);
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

// The CI runner draws on the processor, so a ray-marched creature may take seconds there.
const CREATURE_TIMEOUT_MS = 240_000;
// Chromium runs WebGL on the processor with SwiftShader, where the 720 × 720 drawings take
// seconds and hold up the page. There the test draws 96 × 96 pictures; iphone-safari keeps
// 720 and gives the milliseconds.
const SMALL_CREATURE = { "small-android": "&creature_size=96" };
// The last step of each path that only some planets grow (Glow, Prism, Regrower, Rot,
// Ray eater, Drifter, Crust, Tremor, Scent and Breath). The page draws them one after
// another after its first drawing.
const PLANET_PATH_ENDS = [
  "light_speech",
  "light_weaver",
  "endless_body",
  "fungus_garden",
  "living_island",
  "living_rock",
  "land_feeler",
  "weather_nose",
  "breathless",
  "inner_sun",
];

// The new creature drawing (src/render/creature_volume.gdshader) in the web build's
// gl_compatibility renderer: the creature steps page in Debug draws one creature of each
// body plan, and the browser logs no shader error. The milliseconds go to the report; the
// owner measures on a phone.
const PLANS = { walker: "WalkerButton", coil: "CoilButton", star: "StarButton", bell: "BellButton" };
// Step 5 of each path that needs a rock in the ground (issue #638).
const ROCK_ENDS = ["facet_body", "walking_tree", "great_web", "field_sight", "living_lightning", "acid_heart"];
const QUEUED_ENDS = [...PLANET_PATH_ENDS, ...ROCK_ENDS];

test("the creature steps in Debug draw every body plan without a shader error", async ({ page }, info) => {
  test.setTimeout(CREATURE_TIMEOUT_MS * 2);
  const shaderErrors = [];
  const problems = [];
  page.on("console", (message) => {
    if (["error", "warning"].includes(message.type())) {
      problems.push(message.text());
      if (/shader/i.test(message.text())) {
        shaderErrors.push(message.text());
      }
    }
  });
  page.on("crash", () => problems.push("the page crashed"));
  const query = `${SMALL_CREATURE[info.project.name] ?? ""}&creature_steps=${QUEUED_ENDS.join(",")}`;
  await openCreatureSteps(page, query);
  const started = Date.now();
  let seen = "";
  // The page draws the seed's plan when it opens. A tap during a drawing shows only the
  // latest choice, so the test taps the next plan once the one before it is drawn.
  const drawnOr = async (plan) => {
    const now = await state(page);
    const progress = `${JSON.stringify(now.creature_ms)} cannot draw ${now.creature_cannot_draw}`;
    if (progress !== seen) {
      seen = progress;
      console.log(`${info.project.name}: after ${Date.now() - started} ms: ${progress}`);
    }
    const drawn = Object.keys(now.creature_ms ?? {});
    return now.creature_cannot_draw === true || (plan === null ? drawn.length > 0 : drawn.includes(plan));
  };
  // One wait for the seed's plan, one for each other plan, and the sixteen queued path ends
  // get the whole creature timeout, which the test doubles.
  const each = { timeout: (CREATURE_TIMEOUT_MS - 30_000) / 7 };
  try {
    await expect.poll(() => drawnOr(null), each).toBe(true);
    // The queued path ends draw on the seed's plan first. The plans after them then all
    // draw the last one, so their milliseconds measure the same creature.
    await expect
      .poll(async () => {
        const now = await state(page);
        const drawn = now.creature_steps_drawn ?? [];
        return now.creature_cannot_draw === true || QUEUED_ENDS.every((id) => drawn.includes(id));
      }, { timeout: CREATURE_TIMEOUT_MS })
      .toBe(true);
    for (const [plan, button] of Object.entries(PLANS)) {
      const now = await state(page);
      if (now.creature_cannot_draw === true || plan in (now.creature_ms ?? {})) {
        continue;
      }
      await tapButton(page, button);
      await expect.poll(() => drawnOr(plan), each).toBe(true);
    }
  } finally {
    console.log(`${info.project.name}: browser errors and warnings: ${JSON.stringify(problems.slice(0, 20))}`);
  }
  const { creature_ms: ms, creature_cannot_draw: cannotDraw } = await state(page);
  const times = Object.entries(ms)
    .map(([plan, v]) => `${plan} ${Math.round(v)} ms`)
    .join(", ");
  info.annotations.push({ type: "creature ms", description: times });
  console.log(`${info.project.name}: creature drawings ${times}`);
  await page.screenshot({ path: info.outputPath("creature-steps.png") });
  expect(cannotDraw).toBe(false);
  expect(Object.keys(ms).sort()).toEqual(Object.keys(PLANS).sort());
  expect(shaderErrors).toEqual([]);
});

// The last step of each path of a kind of sea (issue 637), drawn one after the other on
// the seed's plan by ?creature_steps=, with no shader error.
const SEA_PATH_ENDS = ["sea_reader", "swarm_gulp", "burning_sweat", "sea_strider", "lava_whale", "great_burrower"];

test("the creature steps in Debug draw the end of each sea path without a shader error", async ({ page }, info) => {
  test.setTimeout(CREATURE_TIMEOUT_MS);
  const shaderErrors = [];
  page.on("console", (message) => {
    if (["error", "warning"].includes(message.type()) && /shader/i.test(message.text())) {
      shaderErrors.push(message.text());
    }
  });
  const query = `${SMALL_CREATURE[info.project.name] ?? ""}&creature_steps=${SEA_PATH_ENDS.join(",")}`;
  await openCreatureSteps(page, query);
  const done = async () => {
    const now = await state(page);
    const drawn = now.creature_steps_drawn ?? [];
    return now.creature_cannot_draw === true || SEA_PATH_ENDS.every((id) => drawn.includes(id));
  };
  await expect.poll(done, { timeout: CREATURE_TIMEOUT_MS - 30_000 }).toBe(true);
  const now = await state(page);
  console.log(`${info.project.name}: sea path ends drawn ${JSON.stringify(now.creature_steps_drawn)}`);
  expect(now.creature_cannot_draw).toBe(false);
  expect(shaderErrors).toEqual([]);
});

// The last step of each path of cold and heat, whose fire glows in the air around it
// (the halo in creature_volume.gdshader), drawn one after the other through the hook's
// creature_steps query, with no shader error.
const COLD_AND_HEAT_ENDS = ["ice_breaker", "one_mind", "stone_sight", "frozen_sleep", "fire_breath"];

test("the creature steps in Debug draw the end of each path of cold and heat", async ({ page }, info) => {
  test.setTimeout(CREATURE_TIMEOUT_MS);
  const shaderErrors = [];
  page.on("console", (message) => {
    if (["error", "warning"].includes(message.type()) && /shader/i.test(message.text())) {
      shaderErrors.push(message.text());
    }
  });
  const query = `${SMALL_CREATURE[info.project.name] ?? ""}&creature_steps=${COLD_AND_HEAT_ENDS.join(",")}`;
  await openCreatureSteps(page, query);
  const allDrawn = async () => {
    const now = await state(page);
    const drawn = now.creature_steps_drawn ?? [];
    return now.creature_cannot_draw === true || COLD_AND_HEAT_ENDS.every((id) => drawn.includes(id));
  };
  await expect.poll(allDrawn, { timeout: CREATURE_TIMEOUT_MS - 30_000 }).toBe(true);
  const now = await state(page);
  expect(now.creature_cannot_draw).toBe(false);
  expect(shaderErrors).toEqual([]);
});

// Opens the creature steps page of Debug on a game page with the extra query.
async function openCreatureSteps(page, query) {
  await openGame(page, query);
  await tapButton(page, "BurgerButton");
  await expect.poll(async () => "DebugButton" in (await state(page)).buttons).toBe(true);
  // The menu may still slide in.
  await page.waitForTimeout(500);
  await tapButton(page, "DebugButton");
  await expect.poll(async () => "CreatureStepsButton" in (await state(page)).buttons).toBe(true);
  // On a small phone the button sits below the fold of the Debug list, so a finger
  // drags the list up until the button shows. A drag cancels the press of a button
  // under the finger, so it can start anywhere on the list.
  const { width, height } = page.viewportSize();
  for (let tries = 0; tries < 6; tries++) {
    if ((await buttonCenter(page, "CreatureStepsButton")).y < height - 60) {
      break;
    }
    await drag(page, { x: width / 2, y: height * 0.8 }, { x: width / 2, y: height * 0.3 });
    // The list glides on for a moment after the finger lifts.
    await page.waitForTimeout(1000);
  }
  expect((await buttonCenter(page, "CreatureStepsButton")).y).toBeLessThan(height - 60);
  await tapButton(page, "CreatureStepsButton");
}

// A browser cannot lock a phone upright, so the page script in export_presets.cfg keeps
// the upright size while the phone is sideways, covers the game and holds its time
// ("On a phone the game is upright only" in research/concept.md, 23 Dec 2026).
async function canvasSize(page) {
  return page.evaluate(() => {
    const canvas = document.querySelector("canvas");
    return [canvas.width, canvas.height];
  });
}

// A few frames, so the engine has read the new size if it was going to.
async function letFramesPass(page) {
  const frames = (await state(page)).frames;
  await expect.poll(async () => (await state(page)).frames, { timeout: 30_000 }).toBeGreaterThan(frames + 3);
}

test("turned sideways, the game keeps its upright size and its time stands still", async ({ page }, info) => {
  await openGame(page);
  const upright = page.viewportSize();
  const size = await canvasSize(page);
  expect((await state(page)).clock_runs).toBe(true);
  const cover = page.locator("#turn-upright");
  await expect(cover).toBeHidden();

  await page.setViewportSize({ width: upright.height, height: upright.width });
  await expect(cover).toBeVisible();
  await expect.poll(async () => (await state(page)).clock_runs).toBe(false);
  await letFramesPass(page);
  expect(await canvasSize(page)).toEqual(size);
  await page.screenshot({ path: info.outputPath("sideways.png") });

  // During a turn the browser reports the upright width with the sideways height.
  await page.setViewportSize({ width: upright.width, height: upright.width });
  await letFramesPass(page);
  expect(await canvasSize(page)).toEqual(size);

  await page.setViewportSize(upright);
  await expect(cover).toBeHidden();
  await expect.poll(async () => (await state(page)).clock_runs).toBe(true);
  expect(await canvasSize(page)).toEqual(size);
  await letFramesPass(page);
});

async function tapArea(page, name) {
  await expect.poll(async () => name in (await state(page)).areas).toBe(true);
  const rect = (await state(page)).areas[name];
  await page.touchscreen.tap(rect[0] + rect[2] / 2, rect[1] + rect[3] / 2);
}

test("a tap on the creature of the Species sheet shows it full screen, and a pinch zooms it", async ({ page }, info) => {
  await openGame(page);
  await tapArea(page, "Values");
  await expect.poll(async () => "SpeciesCloseButton" in (await state(page)).buttons).toBe(true);
  // The sheet fades in, and on a slow phone builds its three-tree creature, before the
  // creature takes a tap, so the tap is tried again until the full view opens.
  await page.waitForTimeout(300);
  await expect
    .poll(async () => {
      if ((await state(page)).creature_zoom === undefined) await tapArea(page, "Creature");
      return (await state(page)).creature_zoom;
    }, { timeout: 20_000 })
    .toBe(1);
  const viewport = page.viewportSize();
  const center = { x: viewport.width / 2, y: viewport.height / 2 };
  await pinch(page, center, viewport.width * 0.2, viewport.width * 0.6);
  await expect.poll(async () => (await state(page)).creature_zoom).toBeGreaterThan(1);
  await page.screenshot({ path: info.outputPath("creature-zoomed.png") });
  await tapButton(page, "CreatureCloseButton");
  await expect.poll(async () => (await state(page)).creature_zoom).toBeUndefined();
  expect("SpeciesCloseButton" in (await state(page)).buttons).toBe(true);
});

test.describe("on a page that is not a phone", () => {
  test.use({ hasTouch: false, isMobile: false, viewport: { width: 1280, height: 800 }, deviceScaleFactor: 1 });

  test("nothing covers the game, and the canvas fills the page", async ({ page }) => {
    await page.goto("index.html?test=1");
    await expect.poll(() => state(page), { timeout: 60_000 }).toMatchObject({ screen: "MapScreen" });
    await expect(page.locator("#turn-upright")).toHaveCount(0);
    const fills = await page.evaluate(() => {
      const rect = document.querySelector("canvas").getBoundingClientRect();
      return [rect.width, rect.height, window.innerWidth, window.innerHeight];
    });
    expect(fills).toEqual([1280, 800, 1280, 800]);
  });
});

// Drags the list up or down until the button lies inside the page, as a finger would. A
// drag cancels the press of a button under the finger, so it can start anywhere.
// The Back button sits at the very top of its screen, so the top margin is small.
async function dragUntilShown(page, name) {
  const { width, height } = page.viewportSize();
  for (let tries = 0; tries < 8; tries++) {
    const { y } = await buttonCenter(page, name);
    if (y > 20 && y < height - 60) {
      return;
    }
    const down = y >= height - 60;
    const from = { x: width / 2, y: height * (down ? 0.7 : 0.3) };
    const to = { x: width / 2, y: height * (down ? 0.3 : 0.7) };
    await drag(page, from, to);
    // The list glides on for a moment after the finger lifts.
    await page.waitForTimeout(1000);
  }
  const { y } = await buttonCenter(page, name);
  expect(y).toBeGreaterThan(20);
  expect(y).toBeLessThan(height - 60);
}
