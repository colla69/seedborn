// Helpers that drive the game like a finger and read what web_test_hook.gd writes.
import { expect } from "@playwright/test";

export async function openGame(page) {
  await page.goto("/index.html?test=1");
  await expect.poll(() => state(page), { timeout: 60_000 }).toMatchObject({ screen: "MapScreen" });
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
      cdp.send("Input.dispatchTouchEvent", { type, touchPoints: p ? [{ x: p.x, y: p.y, id: 0 }] : [] });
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
      ({ type, p }) => {
        const canvas = document.querySelector("canvas");
        const touch = document.createTouch(window, canvas, 0, p.x, p.y, p.x, p.y);
        const list = type === "touchend" ? document.createTouchList() : document.createTouchList(touch);
        const event = document.createEvent("TouchEvent");
        event.initTouchEvent(
          type, true, true, window, 0, p.x, p.y, p.x, p.y,
          false, false, false, false, list, list, document.createTouchList(touch), 1, 0,
        );
        canvas.dispatchEvent(event);
      },
      { type, p },
    );
  await fire("touchstart", points[0]);
  for (const p of points.slice(1)) {
    await fire("touchmove", p);
    await page.waitForTimeout(16);
  }
  await fire("touchend", points[points.length - 1]);
}
