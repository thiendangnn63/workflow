import { spawnSync } from "node:child_process";
import { mkdirSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync } from "node:zlib";

const args = process.argv.slice(2);
const overhead = args.at(-1) === "--overhead";
if (overhead) args.pop();
const [modelPath, outputDirectory, front = "+Z", lune = "lune"] = args;
const headings = { "+Z": 0, "+X": Math.PI / 2, "-Z": Math.PI, "-X": -Math.PI / 2 };
if (!modelPath || !outputDirectory || args.length > 4 || !Object.hasOwn(headings, front)) {
  console.error("Usage: node render-preview.mjs <model.rbxm or .rbxmx> <output directory> [+Z, +X, -Z or -X] [lune executable] [--overhead]");
  process.exit(1);
}
const exporter = fileURLToPath(new URL("./export-preview-geometry.luau", import.meta.url));
const exported = spawnSync(lune, ["run", exporter, resolve(modelPath)], {
  encoding: "utf8",
  maxBuffer: 32 * 1024 * 1024,
});
if (exported.error) {
  console.error(`Unable to run Lune. ${exported.error.message}`);
  process.exit(1);
}
if (exported.status !== 0) {
  process.stderr.write(exported.stderr);
  process.exit(exported.status ?? 1);
}
const parts = JSON.parse(exported.stdout);
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
const subtract = (a, b) => a.map((value, index) => value - b[index]);
const unit = a => a.map(value => value / Math.hypot(...a));
const faces = [];

for (const { frame, size, color, sphere, cylinder } of parts) {
  const center = frame.slice(0, 3);
  const basis = [frame.slice(3, 6), frame.slice(6, 9), frame.slice(9, 12)];
  function transform(point) {
    const scaled = point.map((coordinate, index) => coordinate * size[index] / 2);
    return basis.map((row, index) => dot(row, scaled) + center[index]);
  }
  function addFace(points) {
    const vertices = points.map(transform);
    const normal = unit(cross(subtract(vertices[1], vertices[0]), subtract(vertices[2], vertices[0])));
    if (Number.isFinite(normal[0])) faces.push({ vertices, normal, color });
  }
  if (cylinder) {
    const edge = (x, angle) => [x, Math.cos(angle), Math.sin(angle)];
    const sections = 36;
    for (let i = 0; i < sections; i++) {
      const angle = i * Math.PI * 2 / sections;
      const next = (i + 1) * Math.PI * 2 / sections;
      const nearA = edge(1, angle);
      const nearB = edge(1, next);
      const farA = edge(-1, angle);
      const farB = edge(-1, next);
      addFace([nearA, farA, farB, nearB]);
      addFace([[1, 0, 0], nearA, nearB]);
      addFace([[-1, 0, 0], farB, farA]);
    }
  } else if (sphere) {
    const onSphere = (phi, theta) => [Math.sin(phi) * Math.cos(theta), Math.cos(phi), Math.sin(phi) * Math.sin(theta)];
    for (let i = 0; i < 8; i++) for (let j = 0; j < 12; j++) {
      const p = i * Math.PI / 8;
      const q = (i + 1) * Math.PI / 8;
      const a = j * Math.PI / 6;
      const b = (j + 1) * Math.PI / 6;
      addFace([onSphere(p, a), onSphere(p, b), onSphere(q, b)]);
      addFace([onSphere(p, a), onSphere(q, b), onSphere(q, a)]);
    }
  } else {
    const box = [
      [-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1],
      [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1],
    ];
    for (const indices of [[4, 5, 6, 7], [1, 0, 3, 2], [5, 1, 2, 6], [0, 4, 7, 3], [7, 6, 2, 3], [0, 1, 5, 4]]) {
      addFace(indices.map(index => box[index]));
    }
  }
}

const minimum = [Infinity, Infinity, Infinity];
const maximum = [-Infinity, -Infinity, -Infinity];
for (const { vertices } of faces) {
  for (const vertex of vertices) for (let i = 0; i < 3; i++) {
    minimum[i] = Math.min(minimum[i], vertex[i]);
    maximum[i] = Math.max(maximum[i], vertex[i]);
  }
}
const dimensions = maximum.map((value, i) => value - minimum[i]);
const origin = [(minimum[0] + maximum[0]) / 2, minimum[1], (minimum[2] + maximum[2]) / 2];
for (const face of faces) face.vertices = face.vertices.map(vertex => subtract(vertex, origin));

function axes(direction) {
  const depth = unit(direction);
  const right = unit(cross([0, 1, 0], depth));
  return { depth, right, up: cross(depth, right) };
}

function project(point, camera, bounds) {
  return [bounds.x + dot(point, camera.right) * bounds.scale, bounds.y - dot(point, camera.up) * bounds.scale,
    dot(point, camera.depth)];
}

function depthPass(camera, bounds) {
  const { width, height } = bounds;
  const zBuffer = new Float32Array(width * height).fill(-Infinity);
  const visible = new Int32Array(width * height).fill(-1);
  function triangle(a, b, c, index) {
    const left = Math.max(0, Math.ceil(Math.min(a[0], b[0], c[0]) - .5));
    const right = Math.min(width - 1, Math.floor(Math.max(a[0], b[0], c[0]) - .5));
    const top = Math.max(0, Math.ceil(Math.min(a[1], b[1], c[1]) - .5));
    const bottom = Math.min(height - 1, Math.floor(Math.max(a[1], b[1], c[1]) - .5));
    const area = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1]);
    if (Math.abs(area) < .001) return;
    for (let y = top; y <= bottom; y++) for (let x = left; x <= right; x++) {
      const u = ((b[1] - c[1]) * (x + .5 - c[0]) + (c[0] - b[0]) * (y + .5 - c[1])) / area;
      const v = ((c[1] - a[1]) * (x + .5 - c[0]) + (a[0] - c[0]) * (y + .5 - c[1])) / area;
      const w = 1 - u - v;
      if (u < 0 || v < 0 || w < 0) continue;
      const depth = u * a[2] + v * b[2] + w * c[2];
      const pixel = y * width + x;
      if (depth > zBuffer[pixel]) {
        zBuffer[pixel] = depth;
        visible[pixel] = index;
      }
    }
  }
  for (const [index, face] of faces.entries()) {
    if (dot(camera.depth, face.normal) < .0001) continue;
    const vertices = face.vertices.map(point => project(point, camera, bounds));
    for (let i = 1; i < vertices.length - 1; i++) triangle(vertices[0], vertices[i], vertices[i + 1], index);
  }
  return { zBuffer, visible };
}

const sun = axes([-0.49, .85, .55]);
const shadowBounds = { width: 512, height: 512, x: 256, y: 300, scale: 280 / Math.max(...dimensions) };
const shadowDepth = depthPass(sun, shadowBounds).zBuffer;

function lightAt(point, bias) {
  const [sx, sy, depth] = project(point, sun, shadowBounds);
  const x = Math.floor(sx);
  const y = Math.floor(sy);
  if (x <= 1 || x >= 510 || y <= 1 || y >= 510) return 1;
  let blocked = 0;
  for (const dx of [-1, 0, 1]) for (const dy of [-1, 0, 1]) {
    blocked += shadowDepth[(y + dy) * 512 + x + dx] > depth + bias ? 1 : 0;
  }
  return 1 - blocked / 9;
}

function encodePng(width, height, bytes) {
  function chunk(name, payload) {
    const data = Buffer.concat([Buffer.from(name), payload]);
    let crc = 0xffffffff;
    for (const byte of data) {
      crc ^= byte;
      for (let bit = 0; bit < 8; bit++) crc = (crc >>> 1) ^ ((crc & 1) ? 0xedb88320 : 0);
    }
    const start = Buffer.alloc(4);
    const end = Buffer.alloc(4);
    start.writeUInt32BE(payload.length);
    end.writeUInt32BE((crc ^ 0xffffffff) >>> 0);
    return Buffer.concat([start, data, end]);
  }
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width);
  header.writeUInt32BE(height, 4);
  header[8] = 8;
  header[9] = 2;
  return Buffer.concat([
    Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]),
    chunk("IHDR", header), chunk("IDAT", deflateSync(bytes)), chunk("IEND", Buffer.alloc(0)),
  ]);
}

function render(name, direction, width, height) {
  const camera = axes(direction);
  let minX = Infinity;
  let maxX = -Infinity;
  let minY = Infinity;
  let maxY = -Infinity;
  for (const { vertices } of faces) for (const vertex of vertices) {
    const x = dot(vertex, camera.right);
    const y = dot(vertex, camera.up);
    minX = Math.min(minX, x);
    maxX = Math.max(maxX, x);
    minY = Math.min(minY, y);
    maxY = Math.max(maxY, y);
  }
  const scale = Math.min((width - 160) / (maxX - minX), (height - 134) / (maxY - minY));
  const bounds = { width, height, x: (width - scale * (minX + maxX)) / 2, y: (height + scale * (minY + maxY)) / 2 - 5, scale };
  const { visible, zBuffer } = depthPass(camera, bounds);
  const stride = width * 3 + 1;
  const bytes = Buffer.alloc(stride * height);
  for (let y = 0; y < height; y++) for (let x = 0; x < width; x++) {
    const index = y * width + x;
    const base = bytes.subarray(y * stride + 1 + x * 3, y * stride + 4 + x * 3);
    const sx = (x + .5 - bounds.x) / scale;
    const sy = (bounds.y - y - .5) / scale;
    const plane = camera.right.map((value, axis) => value * sx + camera.up[axis] * sy);
    if (visible[index] >= 0) {
      const face = faces[visible[index]];
      const point = plane.map((value, axis) => value + camera.depth[axis] * zBuffer[index]);
      const incidence = Math.max(0, dot(face.normal, sun.depth));
      const direct = incidence > 0 ? incidence * lightAt(point, .067) : 0;
      const lower = .92 + .08 * Math.min(point[1] / dimensions[1], 1);
      const ambient = (.73 + .10 * Math.max(face.normal[1], 0)) * lower;
      for (let rgb = 0; rgb < 3; rgb++) base[rgb] = Math.min(255, Math.round(face.color[rgb] * (ambient + direct * .27)));
    } else {
      const groundDistance = -plane[1] / camera.depth[1];
      const ground = plane.map((value, axis) => value + camera.depth[axis] * groundDistance);
      const shadow = lightAt(ground, .046);
      const vignette = Math.hypot((x - width / 2) / width, (y - height / 2) / height);
      const neutral = 1.018 - .112 * vignette - .17 * (1 - shadow);
      base[0] = Math.round(220 * neutral);
      base[1] = Math.round(223 * neutral);
      base[2] = Math.round(211 * neutral);
    }
  }
  writeFileSync(join(outputDirectory, name), encodePng(width, height, bytes));
}

function relativeToFront([x, y, z]) {
  const angle = headings[front];
  return [x * Math.cos(angle) + z * Math.sin(angle), y, z * Math.cos(angle) - x * Math.sin(angle)];
}

mkdirSync(outputDirectory, { recursive: true });
render("Three-quarter.png", relativeToFront([15.9, 8.45, 22.75]), 1100, 880);
render("Rear three-quarter.png", relativeToFront([-15.9, 8.45, -22.75]), 1100, 880);
render("Player approach.png", relativeToFront([1.6, 1.05, 20]), 1100, 820);
if (overhead) render("Overhead.png", relativeToFront([.5, 8.9, 2.7]), 1100, 880);
console.log(`Rendered ${parts.length} visible parts. Approximate X × Y × Z bounds: ${dimensions.map(value => value.toFixed(2)).join(" × ")} studs.`);
