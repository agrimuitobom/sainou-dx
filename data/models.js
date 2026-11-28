/* =====================================================================
 * 3D モデル（トップページの「3D モデル」でプレビューできます）
 * ---------------------------------------------------------------------
 * ■ 追加のしかた
 *   1. モデルのファイルを assets/models/ の中にフォルダを作って置く
 *      対応形式: .stl / .glb / .gltf（1 ファイルにまとめたもの）/ .obj
 *   2. 下の window.MODELS = [ ... ] に { } のかたまりを 1 つ足す
 *
 * ■ 書ける項目
 *   title       … 表示名（必須）
 *   file        … モデルが 1 ファイルのとき、その場所（file か parts のどちらかは必須）
 *   parts       … 部品が分かれているとき。並べた順にボタンが出ます
 *                 { name: "本体", file: "assets/models/xxx/body.stl", color: "#eeeeee",
 *                   transform: [["translate", [0, 0, 30]], ["rotate", [30, 0, 0]], ["mirror", [0, 0, 1]]] }
 *                 transform は OpenSCAD と同じ書き方・同じ順番（外側から内側へ）で、
 *                 「組み立て」表示のときの部品の置き場所になります（省略すると原点のまま）
 *                 同じ部品をいくつも並べるときは transform の代わりに instances: [transform, transform, ...]
 *                 ref: true を付けた部品は「印刷しない参考の形」（センサー基板など）として扱います
 *                 assembly: false を付けた部品は、部品ボタンでは見られるが「組み立て」には出ません（別バージョンなど）
 *   description … 何に使うものか、1〜2 行で
 *   specs       … [["材料", "PETG"], ["印刷", "サポート不要"]] のような [項目, 内容] の並び
 *   tags        … ["3D プリント", "ラズパイ"] のような目印
 *   color       … 表示色（"#4f9d69" など。省略可）
 *   up          … モデルの上方向。STL / OBJ は "z"（OpenSCAD・スライサーと同じ）、glTF は "y" が既定
 *   unit        … 寸法の単位（省略すると "mm"）
 *   view        … 最初に見る向き。水平方向に何度まわすか（正面が裏を向いて見えるときは 180）
 *   thumb       … 一覧に出す画像（省略可）
 *   year        … "2026" など
 *   downloads   … [{ label: "STL 一式（zip）", url: "assets/models/xxx/xxx.zip" }]（省略すると file を出します）
 *   link        … 関連するリポジトリや資料の URL（省略可）
 *   linkLabel   … そのボタンの文言（省略すると「関連リンク」）
 *   sample      … サンプルの印
 *
 * ※ ここに載せた 3D モデルは CC BY 4.0 で公開されます（LICENSE-CONTENT.md）
 * ===================================================================== */

window.MODELS = [
  {
    title: "ハウス設置用 Raspberry Pi 5 ケース＋2 連カメラポッド",
    description:
      "ハウスの直管や支柱に結束バンドで取り付ける、定点観測用のケースです。" +
      "Pi 5 を収める本体のふたに、通常カメラと NoIR カメラ（Camera Module 3）を並べたポッドが載り、" +
      "同じ場所を同じ向きで撮り続けられます。2 台の画像を組み合わせて NDVI を計算するための土台です。" +
      "ポッドはヒンジで下向きの角度を変えられます。",
    up: "z",
    unit: "mm",
    year: "2026",
    thumb: "assets/models/house-pi-case/preview.png",
    tags: ["3D プリント", "Raspberry Pi 5", "定点カメラ", "NDVI", "OpenSCAD"],
    specs: [
      ["推奨材料", "PETG か ASA（白・明るい色）。PLA は夏のハウスの熱で変形するので不可"],
      ["取り付け", "φ19〜25 のパイプ。横の直管・縦の支柱どちらにも結束バンドで固定"],
      ["向き", "USB-C（電源）の面を下にして付ける"],
      ["ねじ", "Pi 固定 M2.5 ／ ふた M3 皿 ／ カメラ M2 ／ ヒンジ M4"],
    ],
    parts: [
      { name: "本体", file: "assets/models/house-pi-case/body.stl", color: "#f2f2ee" },
      { name: "ふた", file: "assets/models/house-pi-case/lid.stl", color: "#dcdcd6",
        transform: [["translate", [0, 0, 30.5]]] },
      { name: "カメラポッド", file: "assets/models/house-pi-case/pod.stl", color: "#8fd0f5",
        transform: [["translate", [54.5, 47, 55]], ["rotate", [30, 0, 0]], ["translate", [0, 0, 23]], ["mirror", [0, 0, 1]]] },
      { name: "ポッド背面ぶた", file: "assets/models/house-pi-case/podback.stl", color: "#4a82b4",
        transform: [["translate", [54.5, 47, 55]], ["rotate", [30, 0, 0]], ["translate", [0, 0, 23]], ["mirror", [0, 0, 1]],
                    ["translate", [0, 0, 32]], ["mirror", [0, 0, 1]]] },
    ],
    downloads: [
      { label: "STL 一式＋OpenSCAD（zip）", url: "assets/models/house-pi-case/house-pi-case.zip" },
      { label: "OpenSCAD ソース", url: "assets/models/house-pi-case/house_pi_case.scad" },
    ],
  },

  {
    title: "圃場用 Pico W センサーケース＋日射よけシェルター",
    description:
      "圃場の支柱に取り付ける、温湿度センサー（DHT22 / SHT31）用のケースです。" +
      "皿を重ねたシェルターがセンサーを直射日光と雨から守りつつ風を通し、" +
      "Raspberry Pi Pico W を収めたボックスは支柱の下に縦向きで固定します。" +
      "STL はすべて印刷する向きで出力してあり、サポート材なしで印刷できます。" +
      "土壌水分センサーも一緒につなぐ場合は、ケーブルの切り欠きが 3 つある「3 穴版」のボックスとフタを使ってください。",
    up: "z",
    unit: "mm",
    year: "2026",
    thumb: "assets/models/pico-field-case/preview.png",
    tags: ["3D プリント", "Raspberry Pi Pico W", "温湿度センサー", "土壌水分", "圃場", "OpenSCAD"],
    specs: [
      ["推奨材料", "PETG（できれば白）か ASA。シェルターは必ず白（濃い色は気温が高めに出る）"],
      ["印刷", "積層 0.2 mm・壁 3 周以上・インフィル 25% 以上。サポート不要"],
      ["枚数", "ボックス・フタ・キャップ・土台 各 1、リング 4"],
      ["3 穴版", "土壌水分センサーも同じ Pico W につなぐときは、ボックスとフタを 3 穴版にする（ケーブル 3 本）"],
      ["金具", "M3 全ネジ 約 95 mm×3・M3 ナット×6／フタ M3 タッピング×4／Pico M2 タッピング×4"],
      ["設置", "センサーは地面から 1.2〜1.5 m。ボックスは切り欠きと水抜き穴を下に"],
    ],
    parts: [
      { name: "シェルター土台", file: "assets/models/pico-field-case/base.stl", color: "#dcdcd6",
        transform: [["translate", [0, 0, -14]]] },
      { name: "リング（×4）", file: "assets/models/pico-field-case/ring.stl", color: "#f4f4f0",
        instances: [0, 1, 2, 3].map((i) => [["translate", [0, 0, 12 + i * 14]], ["mirror", [0, 0, 1]], ["translate", [0, 0, -2]]]) },
      { name: "キャップ", file: "assets/models/pico-field-case/cap.stl", color: "#ffffff",
        transform: [["translate", [0, 0, 68]], ["mirror", [0, 0, 1]], ["translate", [0, 0, -2]]] },
      { name: "Pico ボックス", file: "assets/models/pico-field-case/box.stl", color: "#a9bfdc",
        transform: [["translate", [90, 0, -150]], ["rotate", [0, -90, 0]], ["rotate", [0, 0, 180]]] },
      { name: "ボックスのフタ", file: "assets/models/pico-field-case/lid.stl", color: "#5b84b1",
        transform: [["translate", [90, 0, -150]], ["rotate", [0, -90, 0]], ["rotate", [0, 0, 180]],
                    ["translate", [0, 0, 35]], ["mirror", [0, 0, 1]]] },
      { name: "ボックス（3 穴版）", file: "assets/models/pico-field-case/box_3holes.stl", color: "#a9bfdc", assembly: false },
      { name: "フタ（3 穴版）", file: "assets/models/pico-field-case/lid_3holes.stl", color: "#5b84b1", assembly: false },
    ],
    downloads: [
      { label: "STL 一式＋組立メモ（zip）", url: "assets/models/pico-field-case/pico-field-case.zip" },
      { label: "組立メモ", url: "assets/models/pico-field-case/README_組立メモ.md" },
      { label: "OpenSCAD ソース", url: "assets/models/pico-field-case/field_sensor_case.scad" },
    ],
  },

  {
    title: "QR 圃場杭（圃場ラベル）",
    view: 180,
    description:
      "圃場や畝に立てて、スマホで QR を読むとその圃場の記録画面が開くようにする杭です。" +
      "プレートの表には 50 mm 角の QR シールと圃場名シールを貼るくぼみがあり、背面のソケットに杭を差し込みます。" +
      "電子部品は要らず、印刷してシールを貼るだけで「圃場に立ったまま記録する」入口になります。",
    up: "z",
    unit: "mm",
    year: "2026",
    thumb: "assets/models/qr-field-stake/preview.png",
    tags: ["3D プリント", "QR コード", "圃場管理", "GAP", "OpenSCAD"],
    specs: [
      ["推奨材料", "PETG か ASA。PLA は屋外の長期使用に向かない"],
      ["印刷", "プレートは表を下、杭は平らな面を下に寝かせる。サポート不要"],
      ["シール", "QR 50 mm 角＋圃場名 66 × 14 mm。「圃場ラベル印刷」ページで実寸印刷できる"],
      ["抜け止め", "M3 ボルト約 25 mm・針金・結束バンドのどれか"],
    ],
    parts: [
      { name: "QR プレート", file: "assets/models/qr-field-stake/plate.stl", color: "#f4f4f0",
        transform: [["translate", [0, 0, 162]], ["rotate", [90, 0, 0]]] },
      { name: "杭", file: "assets/models/qr-field-stake/stake.stl", color: "#c98a4b",
        transform: [["translate", [0, -3.35, 0]], ["rotate", [0, -90, 90]]] },
    ],
    downloads: [
      { label: "STL 一式＋組立メモ（zip）", url: "assets/models/qr-field-stake/qr-field-stake.zip" },
      { label: "組立メモ", url: "assets/models/qr-field-stake/README_組立メモ.md" },
      { label: "OpenSCAD ソース", url: "assets/models/qr-field-stake/qr_field_stake.scad" },
    ],
    link: "qr-labels.html",
    linkLabel: "QR シールを印刷する",
  },

  {
    title: "土壌水分センサー用 防水キャップ＋深さストッパー",
    description:
      "静電容量式の土壌水分センサー（v1.2 / v2.0、基板 98 × 23 mm）の上部を前後から挟んで覆うキャップです。" +
      "下端のつばが地面に当たるので、毎回同じ深さで挿さり、測るたびの値のばらつきを抑えられます。" +
      "土に切れ目を入れる下穴へらも付けました。圃場用 Pico W センサーケースの「3 穴版」ボックスと組み合わせると、" +
      "温湿度と同じ Pico W で土の水分も自動で記録できます。",
    up: "z",
    unit: "mm",
    year: "2026",
    view: 25,
    thumb: "assets/models/soil-moisture-cap/preview.png",
    tags: ["3D プリント", "土壌水分", "Raspberry Pi Pico W", "センサー", "OpenSCAD"],
    specs: [
      ["対象", "静電容量式 土壌水分センサー v1.2 / v2.0（98 × 23 mm）"],
      ["推奨材料", "PETG か ASA（白・明るい色）"],
      ["印刷", "キャップは外側の面を下に置く。サポート不要"],
      ["必要なもの", "M3 タッピングねじ 10 mm ×4、シリコンシーラント"],
      ["挿す深さ", "つばの下から約 68 mm（基板の白線までを土に入れる）"],
    ],
    parts: [
      { name: "キャップ前", file: "assets/models/soil-moisture-cap/front.stl", color: "#f4f4f0",
        transform: [["rotate", [90, 0, 0]], ["translate", [0, 0, -9.8]]] },
      { name: "キャップ後ろ", file: "assets/models/soil-moisture-cap/back.stl", color: "#dcdcd6",
        transform: [["rotate", [-90, 0, 0]], ["translate", [0, 0, -6.3]]] },
      { name: "下穴へら", file: "assets/models/soil-moisture-cap/pilot.stl", color: "#8fd0f5",
        transform: [["translate", [60, -50, -98]], ["rotate", [0, 0, 90]]] },
      { name: "センサー（目安）", file: "assets/models/soil-moisture-cap/dummy.stl", color: "#3a3f3c", ref: true },
    ],
    downloads: [
      { label: "STL 一式＋組立メモ（zip）", url: "assets/models/soil-moisture-cap/soil-moisture-cap.zip" },
      { label: "組立メモ", url: "assets/models/soil-moisture-cap/README_組立メモ.md" },
      { label: "OpenSCAD ソース", url: "assets/models/soil-moisture-cap/soil_moisture_cap.scad" },
    ],
  },

  // ↓ この目印の行は消さないでください
  /* AUTO-INSERT:MODELS */
];
