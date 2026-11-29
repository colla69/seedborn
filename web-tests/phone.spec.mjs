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

test("a finger drag pans the skill tree sideways", async ({ page }) => {
  await openGame(page);
  await tapButton(page, "EvolveButton");
  await expect.poll(async () => (await state(page)).screen).toBe("TreeScreen");
  const back = await buttonCenter(page, "BackButton");
  const viewport = page.viewportSize();
  const from = { x: viewport.width * 0.7, y: back.y + viewport.height * 0.3 };
  await drag(page, from, { x: from.x - viewport.width * 0.4, y: from.y });
  await expect.poll(async () => (await state(page)).scroll[0]).toBeGreaterThan(0);
});
