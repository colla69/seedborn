// The web build on a phone: it starts, the buttons work, and a finger drag scrolls.
import { test, expect } from "@playwright/test";
import { openGame, state, tapButton, buttonCenter, drag } from "./game.mjs";

test("the game starts on the map", async ({ page }, info) => {
  await openGame(page);
  await page.screenshot({ path: info.outputPath("map.png") });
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

test("History opens the history panel and Close shuts it", async ({ page }, info) => {
  await openGame(page);
  // Seed 42 announces a volcano on the first turn, and End turn waits for the answer.
  await tapButton(page, "StayButton");
  await tapButton(page, "EndTurnButton");
  await tapButton(page, "HistoryButton");
  const closeShown = async () => "HistoryCloseButton" in (await state(page)).buttons;
  await expect.poll(closeShown).toBe(true);
  // The panel slides in for a quarter second.
  await page.waitForTimeout(500);
  await page.screenshot({ path: info.outputPath("history.png") });
  await tapButton(page, "HistoryCloseButton");
  await expect.poll(closeShown).toBe(false);
});

// On a phone the seed of life stands above the tier 1 traits, so the tree fits the width.
test("a sideways finger drag does not move the skill tree", async ({ page }) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("TreeScreen");
  const back = await buttonCenter(page, "BackButton");
  const viewport = page.viewportSize();
  const from = { x: viewport.width * 0.7, y: back.y + viewport.height * 0.3 };
  await drag(page, from, { x: from.x - viewport.width * 0.4, y: from.y });
  expect((await state(page)).scroll[0]).toBe(0);
});
