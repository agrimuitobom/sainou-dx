/* 3D モデルのプレビュー（data/models.js の内容を表示します）
 * three.js は assets/vendor/three に同梱しているので、外部 CDN なしで動きます。 */
import * as THREE from "three";
import { OrbitControls } from "three/addons/controls/OrbitControls.js";
import { STLLoader } from "three/addons/loaders/STLLoader.js";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { OBJLoader } from "three/addons/loaders/OBJLoader.js";

const MODELS = window.MODELS || [];
const $ = (s) => document.querySelector(s);
const el = (tag, cls, text) => {
  const n = document.createElement(tag);
  if (cls) n.className = cls;
  if (text !== undefined) n.textContent = text;
  return n;
};

const section = $("#models");
if (section && !MODELS.length) section.hidden = true;

const PALETTE = ["#9ccfa8", "#e9e4d4", "#8fd0f5", "#f0c987", "#c9b8e8"];
const ext = (url) => (String(url).split("?")[0].match(/\.([a-z0-9]+)$/i) || [])[1]?.toLowerCase() || "";

/* ---------- OpenSCAD と同じ書き方の transform を行列にする ---------- */
function opMatrix(op) {
  const [name, v = [0, 0, 0]] = op;
  const m = new THREE.Matrix4();
  if (name === "translate") return m.makeTranslation(v[0] || 0, v[1] || 0, v[2] || 0);
  if (name === "rotate") {
    // OpenSCAD の rotate([x,y,z]) は X → Y → Z の順に回す（行列では Rz·Ry·Rx。three.js の "ZYX" と同じ）
    const d = THREE.MathUtils.DEG2RAD;
    return m.makeRotationFromEuler(new THREE.Euler((v[0] || 0) * d, (v[1] || 0) * d, (v[2] || 0) * d, "ZYX"));
  }
  if (name === "scale") return m.makeScale(v[0] ?? 1, v[1] ?? 1, v[2] ?? 1);
  if (name === "mirror") {
    const n = new THREE.Vector3(v[0] || 0, v[1] || 0, v[2] || 0).normalize();
    return m.set(
      1 - 2 * n.x * n.x, -2 * n.x * n.y, -2 * n.x * n.z, 0,
      -2 * n.x * n.y, 1 - 2 * n.y * n.y, -2 * n.y * n.z, 0,
      -2 * n.x * n.z, -2 * n.y * n.z, 1 - 2 * n.z * n.z, 0,
      0, 0, 0, 1
    );
  }
  return m;
}
function transformMatrix(list) {
  const m = new THREE.Matrix4();
  (list || []).forEach((op) => m.multiply(opMatrix(op)));
  return m;
}

/* ---------- 読み込み（同じファイルは 1 回だけ取りに行く） ---------- */
const cache = new Map();
function loadFile(url) {
  if (cache.has(url)) return cache.get(url);
  const kind = ext(url);
  let p;
  if (kind === "stl") p = new STLLoader().loadAsync(url).then((g) => ({ geometry: g }));
  else if (kind === "glb" || kind === "gltf") p = new GLTFLoader().loadAsync(url).then((g) => ({ object: g.scene, keepMaterial: true }));
  else if (kind === "obj") p = new OBJLoader().loadAsync(url).then((o) => ({ object: o }));
  else p = Promise.reject(new Error("未対応の形式です: ." + kind));
  cache.set(url, p);
  p.catch(() => cache.delete(url));
  return p;
}

function makeMaterial(color) {
  return new THREE.MeshStandardMaterial({ color: new THREE.Color(color), roughness: 0.62, metalness: 0.02 });
}

function buildMesh(loaded, color) {
  if (loaded.geometry) {
    const mesh = new THREE.Mesh(loaded.geometry, makeMaterial(color));
    mesh.castShadow = true;
    mesh.receiveShadow = true;
    return mesh;
  }
  const obj = loaded.object.clone(true);
  obj.traverse((n) => {
    if (n.isMesh) {
      n.castShadow = true;
      n.receiveShadow = true;
      // glTF は色・質感をファイルに持っているのでそのまま。OBJ は指定色で塗る
      n.material = loaded.keepMaterial ? n.material.clone() : makeMaterial(color);
    }
  });
  return obj;
}

/* ---------- ビューア本体 ---------- */
let renderer, scene, camera, controls, root, shadowPlane, keyLight;
let current = { model: null, part: -1 };
let wire = false;
let loadToken = 0;
const canvas = $("#viewer-canvas");
const viewerBox = $("#viewer");

function initThree() {
  renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.05;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  scene = new THREE.Scene();
  camera = new THREE.PerspectiveCamera(35, 1, 0.1, 10000);

  scene.add(new THREE.HemisphereLight(0xffffff, 0xb9b2a0, 1.6));
  keyLight = new THREE.DirectionalLight(0xffffff, 2.2);
  keyLight.castShadow = true;
  keyLight.shadow.mapSize.set(2048, 2048);
  keyLight.shadow.radius = 6;
  keyLight.shadow.bias = -0.0005;
  scene.add(keyLight);
  scene.add(keyLight.target);
  const rim = new THREE.DirectionalLight(0xcfe8ff, 0.8);
  rim.position.set(-1, 0.6, -1.2);
  scene.add(rim);

  shadowPlane = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShadowMaterial({ opacity: 0.16 }));
  shadowPlane.rotation.x = -Math.PI / 2;
  shadowPlane.receiveShadow = true;
  scene.add(shadowPlane);

  controls = new OrbitControls(camera, canvas);
  controls.enableDamping = true;
  controls.dampingFactor = 0.08;
  controls.autoRotate = true;
  controls.autoRotateSpeed = 1.1;
  controls.addEventListener("start", () => { if (controls.autoRotate) setRotate(false); });

  new ResizeObserver(resize).observe(viewerBox);
  resize();
  renderer.setAnimationLoop(() => {
    controls.update();
    renderer.render(scene, camera);
  });
}

function resize() {
  const w = viewerBox.clientWidth, h = viewerBox.clientHeight;
  if (!w || !h) return;
  renderer.setSize(w, h, false);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
}

function setLoading(on, text) {
  const box = $("#viewer-loading");
  box.hidden = !on;
  if (text) $("#viewer-loading-text").textContent = text;
}

async function show(model, partIndex) {
  const token = ++loadToken;
  current = { model, part: partIndex };
  updateDetailState();
  setLoading(true, "読み込んでいます…");

  const parts = model.parts && model.parts.length
    ? model.parts
    : [{ name: model.title, file: model.file, color: model.color }];
  // assembly: false の部品（別バージョンなど）は組み立て表示に出さない
  const list = partIndex >= 0 ? [parts[partIndex]] : parts.filter((p) => p.assembly !== false);

  let loaded;
  try {
    loaded = await Promise.all(list.map((p) => loadFile(p.file)));
  } catch (e) {
    if (token === loadToken) setLoading(true, "読み込めませんでした：" + e.message);
    return;
  }
  if (token !== loadToken) return;

  if (root) {
    scene.remove(root);
    root.traverse((n) => { if (n.isMesh && n.material) n.material.dispose(); });
  }
  root = new THREE.Group();
  const inner = new THREE.Group();
  root.add(inner);

  list.forEach((p, i) => {
    const color = p.color || model.color || PALETTE[(partIndex >= 0 ? partIndex : i) % PALETTE.length];
    // 部品だけを見るときは、印刷するときの向きのまま原点に置く
    const placements = partIndex >= 0 ? [null] : (p.instances || [p.transform || null]);
    placements.forEach((t) => {
      const mesh = buildMesh(loaded[i], color);
      if (t) {
        mesh.matrixAutoUpdate = false;
        mesh.matrix.copy(transformMatrix(t));
      }
      inner.add(mesh);
    });
  });

  // 寸法はモデル本来の座標（OpenSCAD の X・Y・Z）で測る
  inner.updateMatrixWorld(true);
  const raw = new THREE.Box3().setFromObject(inner);
  const sz = raw.getSize(new THREE.Vector3());
  const up = model.up || (ext(list[0].file) === "stl" || ext(list[0].file) === "obj" ? "z" : "y");
  if (up === "z") inner.rotation.x = -Math.PI / 2;
  applyWire(root);

  // 中心を原点・底面を床に合わせる
  root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(root);
  const center = box.getCenter(new THREE.Vector3());
  root.position.set(-center.x, -box.min.y, -center.z);
  scene.add(root);

  const size = box.getSize(new THREE.Vector3());
  const radius = size.length() * 0.5 || 1; // 外接球の半径
  shadowPlane.scale.setScalar(radius * 8);
  shadowPlane.position.y = 0;
  keyLight.position.set(radius * 1.6, radius * 3.2, radius * 2.2)
    .applyAxisAngle(new THREE.Vector3(0, 1, 0), THREE.MathUtils.degToRad(model.view || 0));
  keyLight.target.position.set(0, size.y / 2, 0);
  const cam = keyLight.shadow.camera;
  cam.left = cam.bottom = -radius * 2.5;
  cam.right = cam.top = radius * 2.5;
  cam.near = 0.1;
  cam.far = radius * 12;
  cam.updateProjectionMatrix();

  const target = new THREE.Vector3(0, size.y / 2, 0);
  // 縦横どちらの画角にも収まる距離（スマホの正方形表示でもはみ出さない）
  const vHalf = THREE.MathUtils.degToRad(camera.fov / 2);
  const hHalf = Math.atan(Math.tan(vHalf) * camera.aspect);
  const dist = radius / Math.sin(Math.min(vHalf, hHalf)) * 0.98;
  // model.view … 最初に見る向き（水平方向に何度まわすか）。正面が奥を向いているモデルは 180
  const dir = new THREE.Vector3(0.9, 0.62, 1.15).normalize()
    .applyAxisAngle(new THREE.Vector3(0, 1, 0), THREE.MathUtils.degToRad(model.view || 0));
  camera.near = dist / 100;
  camera.far = dist * 100;
  camera.updateProjectionMatrix();
  home = { pos: dir.multiplyScalar(dist).add(target), target };
  resetView();

  const unit = model.unit || "mm";
  const f = (n) => (Math.round(n * 10) / 10).toLocaleString("ja-JP");
  $("#viewer-name").textContent = partIndex >= 0 ? parts[partIndex].name : (model.parts ? "組み立てた状態" : model.title);
  $("#viewer-size").textContent = `幅 ${f(sz.x)} × 奥行 ${f(up === "z" ? sz.y : sz.z)} × 高さ ${f(up === "z" ? sz.z : sz.y)} ${unit}`;
  setLoading(false);
}

let home = null;
function resetView() {
  if (!home) return;
  camera.position.copy(home.pos);
  controls.target.copy(home.target);
  controls.update();
}

function applyWire(obj) {
  obj.traverse((n) => { if (n.isMesh) n.material.wireframe = wire; });
}

function setRotate(on) {
  controls.autoRotate = on;
  $("#v-rotate").setAttribute("aria-pressed", String(on));
}

/* ---------- 一覧と詳細 ---------- */
function renderList() {
  const ul = $("#model-list");
  MODELS.forEach((m, i) => {
    const li = el("li");
    const btn = el("button", "model-item");
    btn.type = "button";
    btn.dataset.index = i;
    if (m.thumb) {
      const img = el("img");
      img.src = m.thumb;
      img.alt = "";
      img.loading = "lazy";
      btn.appendChild(img);
    } else {
      btn.appendChild(el("span", "model-item-ph", "3D"));
    }
    const txt = el("span", "model-item-text");
    txt.appendChild(el("b", null, m.title));
    txt.appendChild(el("small", null, [m.year, m.parts ? m.parts.filter((p) => !p.ref).length + " 部品" : ext(m.file).toUpperCase()].filter(Boolean).join(" ・ ")));
    btn.appendChild(txt);
    if (m.sample) btn.appendChild(el("span", "badge-sample", "サンプル"));
    btn.addEventListener("click", () => { renderDetail(m); show(m, -1); });
    li.appendChild(btn);
    ul.appendChild(li);
  });
  ul.hidden = MODELS.length < 2;
}

function renderDetail(m) {
  const box = $("#model-detail");
  box.innerHTML = "";
  box.appendChild(el("h3", null, m.title));
  if (m.description) box.appendChild(el("p", "model-desc", m.description));

  if (m.parts && m.parts.length) {
    const row = el("div", "part-chips");
    row.setAttribute("role", "group");
    row.setAttribute("aria-label", "表示する部品");
    [{ name: "組み立て", i: -1 }].concat(m.parts.map((p, i) => ({ name: p.name, i, ref: p.ref })).filter((p) => !p.ref)).forEach((p) => {
      const b = el("button", "part-chip", p.name);
      b.type = "button";
      b.dataset.part = p.i;
      b.addEventListener("click", () => show(m, p.i));
      row.appendChild(b);
    });
    box.appendChild(row);
    box.appendChild(el("p", "part-note", "部品ごとに表示すると、3D プリンターで印刷するときの向きで表示されます。"));
  }

  if (m.specs && m.specs.length) {
    const dl = el("dl", "model-specs");
    m.specs.forEach(([k, v]) => {
      const d = el("div");
      d.appendChild(el("dt", null, k));
      d.appendChild(el("dd", null, v));
      dl.appendChild(d);
    });
    box.appendChild(dl);
  }

  if (m.tags && m.tags.length) {
    const tags = el("div", "tags");
    m.tags.forEach((t) => tags.appendChild(el("span", "tag", t)));
    box.appendChild(tags);
  }

  const dls = el("div", "model-downloads");
  const files = m.downloads && m.downloads.length
    ? m.downloads
    : (m.file ? [{ label: ext(m.file).toUpperCase() + " をダウンロード", url: m.file }] : []);
  if (m.download !== false) {
    files.forEach((f, i) => {
      const a = el("a", i === 0 ? "btn btn-primary" : "btn btn-ghost");
      a.append(window.SITE_ICON ? window.SITE_ICON("download") : "", " " + f.label);
      a.href = f.url;
      a.setAttribute("download", "");
      dls.appendChild(a);
    });
    if (m.parts) {
      const each = el("details", "part-files");
      each.appendChild(el("summary", null, "部品ごとの STL"));
      m.parts.filter((p) => !p.ref).forEach((p) => {
        const a = el("a", null, p.name + "（" + p.file.split("/").pop() + "）");
        a.href = p.file;
        a.setAttribute("download", "");
        each.appendChild(a);
      });
      dls.appendChild(each);
    }
  }
  if (m.link) {
    const external = /^https?:\/\//.test(m.link);
    const a = el("a", "btn btn-ghost", (m.linkLabel || "関連リンク") + " ");
    if (window.SITE_ICON) a.append(window.SITE_ICON(external ? "external" : "arrow"));
    a.href = m.link;
    if (external) {
      a.target = "_blank";
      a.rel = "noopener";
    }
    dls.appendChild(a);
  }
  box.appendChild(dls);
}

function updateDetailState() {
  document.querySelectorAll(".model-item").forEach((b) => {
    b.setAttribute("aria-current", String(MODELS[b.dataset.index] === current.model));
  });
  document.querySelectorAll(".part-chip").forEach((b) => {
    b.setAttribute("aria-pressed", String(Number(b.dataset.part) === current.part));
  });
}

/* ---------- ボタン ---------- */
function setupButtons() {
  $("#v-rotate").addEventListener("click", () => setRotate(!controls.autoRotate));
  $("#v-wire").addEventListener("click", (e) => {
    wire = !wire;
    e.currentTarget.setAttribute("aria-pressed", String(wire));
    if (root) applyWire(root);
  });
  $("#v-reset").addEventListener("click", resetView);
  const full = $("#v-full");
  if (!viewerBox.requestFullscreen) full.hidden = true;
  full.addEventListener("click", () => {
    if (document.fullscreenElement) document.exitFullscreen();
    else viewerBox.requestFullscreen().catch(() => {});
  });
}

/* ---------- 起動：画面に近づいてから読み込む ---------- */
function start() {
  if (!MODELS.length || !canvas) return;
  renderList();
  try {
    initThree();
  } catch (e) {
    setLoading(true, "この端末では 3D 表示ができません（WebGL 非対応）");
    renderDetail(MODELS[0]);
    return;
  }
  setupButtons();
  renderDetail(MODELS[0]);
  show(MODELS[0], -1);
}

if (MODELS.length && section) {
  let started = false;
  const go = () => { if (!started) { started = true; start(); } };
  if ("IntersectionObserver" in window) {
    const io = new IntersectionObserver((entries) => {
      if (entries.some((e) => e.isIntersecting)) { io.disconnect(); go(); }
    }, { rootMargin: "400px" });
    io.observe(section);
  } else {
    go();
  }
}
