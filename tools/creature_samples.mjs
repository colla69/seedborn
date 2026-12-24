// Writes data/creature_samples.json: three creatures built by build() of the Beast in
// research/evolution-sketch.html, the sketch the owner approved on 23 Dec 2026. The
// speed test in Debug draws them with src/render/creature_volume.gd.
//   node tools/creature_samples.mjs
import { readFileSync, writeFileSync } from "node:fs";

const SKETCH = "research/evolution-sketch.html";
const OUT = "data/creature_samples.json";

// core[limb][slot] = pick, as looks() in the sketch fills it from the traits on the trees.
// answers holds the side branches against one danger, {limb: level}, and rise and the
// named parts (x) of the hands path.
const SAMPLES = [
  {
    name: "Strong Legs, Big Eyes, Sun Skin",
    plan: "walker",
    core: [[0], [0], [undefined, 1]],
    danger: "",
    answers: { rise: 0, x: [] },
  },
  {
    name: "Tool Hands, Hawk Sight, Blood Rush",
    plan: "walker",
    core: [[0], [undefined, undefined, 0], [undefined, undefined, 2]],
    danger: "",
    answers: { rise: 3, x: [] },
  },
  {
    name: "Eight Legs, Long Whiskers, Woolly Coat",
    plan: "star",
    core: [[0], [2], []],
    danger: "c",
    answers: { 0: 1, rise: 0, x: ["spider"] },
  },
];

const html = readFileSync(SKETCH, "utf8");
const start = html.indexOf("const LAND=");
const end = html.indexOf("const FS=");
if (start < 0 || end < start) throw new Error(`build() not found in ${SKETCH}`);
const build = new Function(`${html.slice(start, end)}\nreturn build;`)();

const round = (v) => Math.round(v * 1e6) / 1e6;
const samples = SAMPLES.map((s) => {
  const b = build(s.core, s.danger, s.answers, s.plan);
  return {
    name: s.name,
    primitives: b.L.map((row) => row.map(round)),
    features: Array.from(b.F, round),
    colors: { skin: b.sk, belly: b.be, dark: b.dk, land: b.land },
    camera: [round(b.cx), round(b.cy), round(b.zoom)],
  };
});
writeFileSync(OUT, JSON.stringify(samples, null, 1) + "\n");
console.log(samples.map((s) => `${s.name}: ${s.primitives.length} primitives`).join("\n"));
