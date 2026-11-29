// Plays the voice speed test scene in the browser and records what reaches the speakers,
// for each playback type. Recordings go to build/voice_speed/web-<browser>-<playback>/.
// The page's audio is tapped where it enters the AudioContext's destination, so the
// recording holds what the player hears, whether Godot mixed it (stream) or the browser
// did (sample).
import { test, expect } from "@playwright/test";
import { mkdirSync, writeFileSync } from "node:fs";

for (const playback of ["sample", "stream"]) {
  test(`speed-up with ${playback} playback`, async ({ page, browserName }) => {
    const errors = [];
    const log = [];
    page.on("pageerror", (error) => errors.push(error.message));
    page.on("console", (message) => log.push(`${message.type()}: ${message.text()}`));
    const why = () => `the scene did not start. Page errors: ${JSON.stringify(errors)}\nConsole:\n${log.join("\n")}`;
    await page.route("**/index.html", async (route) => {
      const response = await route.fetch();
      // A release web build refuses a scene path in its args. The preset's feature tag
      // voice_speed_test makes the test scene the main scene, so only user args go here.
      const args = JSON.stringify(["--", `--playback=${playback}`]);
      const body = (await response.text()).replace('"args":[]', `"args":${args}`);
      await route.fulfill({ response, body });
    });
    await page.addInitScript(tapAudio);
    await page.goto("index.html");
    try {
      await expect.poll(() => page.evaluate(() => window.__voiceSpeedTest?.ready), { timeout: 60_000 }).toBe(true);
    } catch (error) {
      throw new Error(`${why()}\n${error.message}`);
    }
    await page.mouse.click(200, 200);
    await expect
      .poll(() => page.evaluate(() => window.__voiceSpeedTest?.done), { timeout: 90_000, intervals: [500] })
      .toBe(true);

    const takes = await page.evaluate(() => window.__audioTap.export());
    const dir = `build/voice_speed/web-${browserName}-${playback}`;
    mkdirSync(dir, { recursive: true });
    for (const [take, base64] of Object.entries(takes.takes)) {
      writeFileSync(`${dir}/${take}.wav`, wav(Buffer.from(base64, "base64"), takes.rate));
    }
    console.log(`${dir}: ${Object.keys(takes.takes).join(", ")} at ${takes.rate} Hz`);
    expect(errors).toEqual([]);
    expect(Object.keys(takes.takes).length).toBe(4);
  });
}

// Runs in the page before Godot starts. Every node that connects to the destination
// also feeds one ScriptProcessor, which keeps each block under the take that the scene
// says is playing.
function tapAudio() {
  const connect = AudioNode.prototype.connect;
  const blocks = [];
  let rate = 0;
  AudioNode.prototype.connect = function (target, ...rest) {
    if (target instanceof AudioDestinationNode) {
      const context = this.context;
      if (!context.__tap) {
        const tap = context.createScriptProcessor(4096, 2, 2);
        tap.onaudioprocess = (event) => {
          const take = window.__voiceSpeedTest?.playing;
          if (!take) return;
          const left = event.inputBuffer.getChannelData(0);
          const right = event.inputBuffer.getChannelData(1);
          const mono = new Int16Array(left.length);
          for (let i = 0; i < left.length; i++) {
            mono[i] = Math.max(-32768, Math.min(32767, Math.round(((left[i] + right[i]) / 2) * 32767)));
          }
          blocks.push({ take, mono });
        };
        connect.call(tap, context.destination);
        context.__tap = tap;
        rate = context.sampleRate;
      }
      connect.call(this, context.__tap);
    }
    return connect.call(this, target, ...rest);
  };
  window.__audioTap = {
    export() {
      const takes = {};
      for (const name of new Set(blocks.map((block) => block.take))) {
        const parts = blocks.filter((block) => block.take === name).map((block) => block.mono);
        const all = new Int16Array(parts.reduce((total, part) => total + part.length, 0));
        let at = 0;
        for (const part of parts) {
          all.set(part, at);
          at += part.length;
        }
        let binary = "";
        const bytes = new Uint8Array(all.buffer);
        for (let i = 0; i < bytes.length; i += 0x8000) {
          binary += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
        }
        takes[name] = btoa(binary);
      }
      return { rate, takes };
    },
  };
}

// A mono 16-bit PCM WAV file around the given samples.
function wav(pcm, rate) {
  const header = Buffer.alloc(44);
  header.write("RIFF", 0);
  header.writeUInt32LE(36 + pcm.length, 4);
  header.write("WAVEfmt ", 8);
  header.writeUInt32LE(16, 16);
  header.writeUInt16LE(1, 20);
  header.writeUInt16LE(1, 22);
  header.writeUInt32LE(rate, 24);
  header.writeUInt32LE(rate * 2, 28);
  header.writeUInt16LE(2, 32);
  header.writeUInt16LE(16, 34);
  header.write("data", 36);
  header.writeUInt32LE(pcm.length, 40);
  return Buffer.concat([header, pcm]);
}
