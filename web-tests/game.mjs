// Helpers that drive the game like a finger and read what web_test_hook.gd writes.
import { expect } from "@playwright/test";

// The seed every test plays. A random planet can have a tree too short to scroll, and the
// drag tests then fail at random. tests/ui/test_web_test_hook.gd checks this seed's tree.
export const TEST_SEED = 42;

export async function openGame(page) {
  await page.goto(`index.html?test=1&seed=${TEST_SEED}`);
  await expect.poll(() => state(page), { timeout: 60_000 }).toMatchObject({ screen: "MapScreen" });
  // A fresh browser has not seen the intro, so the game opens it over the map.
  await expect.poll(async () => "IntroSkipButton" in (await state(page)).buttons).toBe(true);
  await tapButton(page, "IntroSkipButton");
  await expect.poll(async () => "IntroSkipButton" in (await state(page)).buttons).toBe(false);
  // Seed 42 announces a volcano on the first turn. Its choice popup covers the map until
  // it is answered.
  await expect.poll(async () => "StayButton" in (await state(page)).buttons).toBe(true);
  await tapButton(page, "StayButton");
  await expect.poll(async () => "StayButton" in (await state(page)).buttons).toBe(false);
}

export async function state(page) {
  return page.evaluate(() => window.__seedborn ?? null);
}

export async function buttonCenter(page, name) {
  const rect = (await state(page)).buttons[name];
  expect(rect, `button ${name} on screen`).toBeTruthy();
  return { x: rect[0] + rect[2] / 2, y: rect[1] + rect[3] / 2 };
}

export async function tapButton(page, name) {
  const at = await buttonCenter(page, name);
  await page.touchscreen.tap(at.x, at.y);
}

// iPhone Safari gives every touch a large identifier, not 0 as Chromium does. The game
// must not rely on 0, so the tests touch with an iPhone-like identifier.
const TOUCH_ID = 1874;

// A touch drag in steps, the way a phone sends it. Chromium gets real touches through
// its debugging protocol. WebKit has none, so it gets touch events on the game's canvas.
export async function drag(page, from, to, steps = 12) {
  const points = [];
  for (let i = 0; i <= steps; i++) {
    points.push({ x: from.x + ((to.x - from.x) * i) / steps, y: from.y + ((to.y - from.y) * i) / steps });
  }
  if (page.context().browser().browserType().name() === "chromium") {
    const cdp = await page.context().newCDPSession(page);
    const send = (type, p) =>
      cdp.send("Input.dispatchTouchEvent", { type, touchPoints: p ? [{ x: p.x, y: p.y, id: TOUCH_ID }] : [] });
    await send("touchStart", points[0]);
    for (const p of points.slice(1)) {
      await send("touchMove", p);
      await page.waitForTimeout(16);
    }
    await send("touchEnd", null);
    return;
  }
  // WebKit on Linux has no Touch constructor. Its older document.createTouch is tried
  // first; without it the drag falls back to a mouse drag, which the game handles too.
  const canTouch = await page.evaluate(() => typeof document.createTouch === "function");
  if (!canTouch) {
    await page.mouse.move(points[0].x, points[0].y);
    await page.mouse.down();
    for (const p of points.slice(1)) {
      await page.mouse.move(p.x, p.y);
      await page.waitForTimeout(16);
    }
    await page.mouse.up();
    return;
  }
  const fire = (type, p) =>
    page.evaluate(
      ({ type, p, TOUCH_ID }) => {
        const canvas = document.querySelector("canvas");
        const touch = document.createTouch(window, canvas, TOUCH_ID, p.x, p.y, p.x, p.y);
        const list = type === "touchend" ? document.createTouchList() : document.createTouchList(touch);
        const changed = document.createTouchList(touch);
        const event = new TouchEvent(type, {
          touches: list, targetTouches: list, changedTouches: changed, bubbles: true, cancelable: true,
        });
        canvas.dispatchEvent(event);
      },
      { type, p, TOUCH_ID },
    );
  await fire("touchstart", points[0]);
  for (const p of points.slice(1)) {
    await fire("touchmove", p);
    await page.waitForTimeout(16);
  }
  await fire("touchend", points[points.length - 1]);
}
