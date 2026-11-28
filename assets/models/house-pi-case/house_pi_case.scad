// ハウス設置用 Raspberry Pi 5 ケース + Camera Module 3 チルトポッド
// OpenSCAD で開き、PART を切り替えて STL を書き出す（F6 → F7）
//   "body"   本体（Pi 5 を固定。背面にパイプ取付け用の溝と結束バンド穴）
//   "lid"    ふた（カメラ用のヒンジ耳とケーブル穴つき）
//   "pod"    カメラポッド（CAMS=2 なら2台並び）（Camera Module 3 を固定。前面のラッパがフードを兼ねる。前面を下にして印刷）
//   "podback" カメラポッドの背面ぶた
//   "all"    組み立てた状態の確認用（印刷しない）
//
// 取り付け方向：USB-C（電源）の面が「下」になるように付ける。
//   横のパイプ（直管）にも縦のパイプ（支柱）にも結束バンドで固定できる。
// 推奨材料：PETG か ASA（白・明るい色）。PLA はハウスの夏の熱で変形するので不可。

PART = "all";
TILT = 30;   // 組み立て確認でのカメラの下向き角度

$fn = 48;
eps = 0.01;

// ---------- 基本寸法 ----------
wall   = 2.5;      // 壁の厚さ
floor_t = 2.5;     // 底（背面）の厚さ
in_x   = 104;      // 内寸 X（長辺）
in_y   = 62;       // 内寸 Y（短辺）
in_z   = 28;       // 内寸 高さ（Pi 5 + アクティブクーラーが入る）
out_x  = in_x + 2*wall;
out_y  = in_y + 2*wall;
out_z  = floor_t + in_z;

// ---------- Raspberry Pi 5 ----------
pi_x = 85; pi_y = 56;
pi_off_x = 8;      // 内側の左端からの位置
pi_off_y = 1.5;    // 内側の下端（USB-C 側）からの位置
pi_holes = [[3.5,3.5],[61.5,3.5],[3.5,52.5],[61.5,52.5]];  // M2.5
standoff_h = 5;
usbc_x = 11.2;     // ボード左端から USB-C 中心まで

// ---------- ふたのネジ（M3 タッピング） ----------
lid_boss = 7;
lid_screws = [[lid_boss/2, lid_boss/2], [in_x-lid_boss/2, lid_boss/2],
              [lid_boss/2, in_y-lid_boss/2], [in_x-lid_boss/2, in_y-lid_boss/2]];

// ---------- カメラポッド ----------
cam_board = [25, 24];
cam_holes = [[2,2],[23,2],[2,14.5],[23,14.5]];  // 基板の上端（コネクタの反対側）から。M2
pod_in   = 29;     // 内寸（正方形）
pod_wall = 2.5;
pod_out  = pod_in + 2*pod_wall;   // 34
pod_depth = 30;    // 奥行き（前面のラッパを含む）
pod_axis_from_back = 7;           // ヒンジ軸の位置（背面から）
hinge_d  = 4.4;    // M4 ボルト用
ear_t    = 4;
ear_gap  = 0.6;
axis_h   = 22;     // ふたの表面からヒンジ軸までの高さ
pod_yc   = out_y - 20;            // ふた上でのポッド中心（Y）
CAMS     = 2;      // カメラの台数（1 か 2）。2 = 左：通常カメラ、右：NoIR（並べて同じ方向を撮る）
cam_pitch = pod_in + pod_wall;    // 2台のカメラ中心の間隔（31.5mm）
pod_w    = pod_out + (CAMS-1)*cam_pitch;   // ポッドの横幅

// =====================================================================
module rounded_box(size, r) {
    hull() for (x=[r, size[0]-r], y=[r, size[1]-r])
        translate([x, y, 0]) cylinder(r=r, h=size[2]);
}

module vent_slots(n, w, len, pitch) {
    for (i=[0:n-1]) translate([i*pitch, 0, 0]) cube([w, 20, len]);
}

// ---------------- 本体 ----------------
module body() {
    difference() {
        union() {
            difference() {
                rounded_box([out_x, out_y, out_z], 3);
                translate([wall, wall, floor_t]) cube([in_x, in_y, in_z+1]);
            }
            // Pi 5 のスタンドオフ
            for (h=pi_holes) translate([wall+pi_off_x+h[0], wall+pi_off_y+h[1], floor_t-eps])
                cylinder(d=6, h=standoff_h);
            // ふたのネジ用ボス
            for (s=lid_screws) translate([wall+s[0]-lid_boss/2, wall+s[1]-lid_boss/2, floor_t-eps])
                cube([lid_boss, lid_boss, in_z]);
            // 背面のパイプ取付けパッド
            translate([0, 0, eps]) mirror([0,0,1]) mount_pads();
        }
        // スタンドオフの下穴（M2.5 タッピング）
        for (h=pi_holes) translate([wall+pi_off_x+h[0], wall+pi_off_y+h[1], floor_t])
            cylinder(d=2.2, h=standoff_h+1);
        // ふたネジの下穴（M3 タッピング）
        for (s=lid_screws) translate([wall+s[0], wall+s[1], floor_t+3])
            cylinder(d=2.6, h=in_z);
        // USB-C 電源の穴（下を向く面）
        bz = floor_t + standoff_h;
        translate([wall+pi_off_x+usbc_x-7, -1, bz-1.5]) cube([14, wall+2, 10]);
        // 通気スリット：左右の短い面
        for (xx=[-1, out_x-wall-1]) translate([xx, wall+8, floor_t+6])
            rotate([0,0,0]) for (i=[0:7]) translate([0, i*6, 0]) cube([wall+2, 2.5, 15]);
        // 通気スリット：下を向く面（吸気、USB-C から離す）
        translate([wall+45, -1, floor_t+4]) for (i=[0:8]) translate([i*6, 0, 0]) cube([2.5, wall+2, 14]);
        // 結束バンドの通り道
        tie_tunnels();
    }
}

// 背面パッド：X方向とY方向の V 溝（φ19〜25 のパイプ用）＋結束バンド穴
pad_t = 11;
module mount_pads() {
    // パイプが当たる面（z=pad_t）は 88×54。本体側に向かって45°以内で広がる形にして、
    // パッド面を下にして印刷してもサポートが要らないようにしている
    cx = out_x/2; cy = out_y/2;
    difference() {
        hull() {
            rounded_box([out_x, out_y, eps], 3);
            translate([cx-44, cy-27, pad_t-eps]) cube([88, 54, eps]);
        }
        // V 溝（X方向：横パイプ用、Y方向：縦パイプ用）。90°の V なのでサポート不要
        for (r=[0, 90]) translate([cx, cy, pad_t]) rotate([0,0,r])
            rotate([0,45,0]) cube([8, 200, 8], center=true);
        // 溝の交差部分（円すい形なのでサポート不要）
        translate([cx, cy, pad_t-6]) cylinder(h=6+eps, d1=0, d2=12);
    }
}
module tie_tunnels() {
    cx = out_x/2; cy = out_y/2;
    // 背面側（z<0）、パッドの中を通るトンネル（幅 6 × 高さ 3）
    for (dx=[-22, 22]) translate([cx+dx-3, cy-40, -4.5]) cube([6, 80, 3]);   // 横パイプ用（Y方向に通す）
    for (dy=[-14, 14]) translate([cx-50, cy+dy-3, -9]) cube([100, 6, 3]);  // 縦パイプ用（X方向に通す）
}

// ---------------- ふた ----------------
module lid() {
    // 平らな面を下にして印刷（耳が上）。外側 = 上面
    difference() {
        rounded_box([out_x, out_y, 2.5], 3);
        for (s=lid_screws) translate([wall+s[0], wall+s[1], -1]) {
            cylinder(d=3.4, h=10);
            translate([0,0,1+2.5-1.6]) cylinder(d1=3.4, d2=6.5, h=1.6+eps);  // 皿ネジ用
        }
        // カメラケーブルの穴（ポッドの真下）
        for (i=[0:CAMS-1]) translate([out_x/2 + (i-(CAMS-1)/2)*cam_pitch - 10, pod_yc-pod_out/2-7, -1]) cube([20, 3, 10]);
    }
    for (side=[-1, 1]) {
        ex = out_x/2 + side*(pod_w/2 + ear_gap + ear_t/2);
        translate([ex, pod_yc, 2.5-eps]) ear();
    }
}
module ear() {
    difference() {
        hull() {
            translate([-ear_t/2, -7, 0]) cube([ear_t, 14, 1]);
            translate([0, 0, axis_h]) rotate([0,90,0]) cylinder(d=14, h=ear_t, center=true);
        }
        translate([0, 0, axis_h]) rotate([0,90,0]) cylinder(d=hinge_d, h=ear_t+2, center=true);
    }
}

// ---------------- カメラポッド ----------------
// 座標：前面（ラッパ口）が z=0、背面（開口）が z=pod_depth。y+ が上
// 前面を下にして印刷する。ラッパ（45°）がレンズのフードを兼ね、サポート不要
funnel_d = 8;      // ラッパの深さ
plate_t  = 2;      // レンズ穴のある板の厚さ
lens_w = 13; lens_h = 17;
module pod_single() {
    off = [(pod_in-cam_board[0])/2, (pod_in-cam_board[1])/2];   // 基板の位置（内側の左下から）
    lens_cy = cam_top_y(off) - 3 - lens_h/2;                     // レンズ穴の中心（基板上端から3〜20mm）
    plate_back = funnel_d + plate_t;
    difference() {
        union() {
            difference() {
                translate([-pod_out/2, -pod_out/2, 0]) rounded_box([pod_out, pod_out, pod_depth], 2);
                translate([-pod_in/2, -pod_in/2, plate_back]) cube([pod_in, pod_in, pod_depth]);
            }
            // カメラ固定ボス（M2 タッピング、高さ 2mm）
            for (h=cam_holes) translate(cam_xy(h, off)) translate([0,0,plate_back-eps]) cylinder(d=4.5, h=2);
        }
        // ラッパ：前面の口（内寸いっぱい）からレンズ穴へ 45° 以内で絞る
        hull() {
            translate([-pod_in/2, -pod_in/2, -eps]) cube([pod_in, pod_in, eps]);
            translate([-lens_w/2, lens_cy-lens_h/2, funnel_d]) cube([lens_w, lens_h, eps]);
        }
        // レンズ穴
        translate([-lens_w/2, lens_cy-lens_h/2, funnel_d-1]) cube([lens_w, lens_h, plate_t+2]);
        // ボスの下穴
        for (h=cam_holes) translate(cam_xy(h, off)) translate([0,0,plate_back-1]) cylinder(d=1.8, h=5);
        // ヒンジ軸（M4）
        translate([0, 0, pod_depth-pod_axis_from_back]) rotate([0,90,0]) cylinder(d=hinge_d, h=pod_out+2, center=true);
    }
}
module pod() {
    for (i=[0:CAMS-1]) translate([(i-(CAMS-1)/2)*cam_pitch, 0, 0]) pod_single();
}
function cam_top_y(off) = -pod_in/2 + off[1] + cam_board[1];          // 基板の上端
function cam_xy(h, off) = [-pod_in/2 + off[0] + h[0], cam_top_y(off) - h[1], 0];

module podback() {
    difference() {
        union() {
            translate([-pod_w/2, -pod_out/2, 0]) rounded_box([pod_w, pod_out, 2], 2);
            for (i=[0:CAMS-1]) translate([(i-(CAMS-1)/2)*cam_pitch, 0, 0])
                translate([-pod_in/2+0.3, -pod_in/2+0.3, 2-eps]) difference() {
                    cube([pod_in-0.6, pod_in-0.6, 3]);
                    translate([1.5, 1.5, -1]) cube([pod_in-3.6, pod_in-3.6, 5]);
                }
        }
        // カメラケーブル（FPC）の出口：下側、カメラごとに1つ
        for (i=[0:CAMS-1]) translate([(i-(CAMS-1)/2)*cam_pitch - 9, -pod_out/2-1, -1]) cube([18, 4, 10]);
    }
}

// ---------------- 組み立て確認 ----------------
module assembly(tilt=30) {
    color("WhiteSmoke") body();
    color("Gainsboro") translate([0, 0, out_z]) lid();
    // ポッド（tilt 度だけ下に向ける。下 = USB-C 側 = -Y）
    translate([out_x/2, pod_yc, out_z + 2.5 + axis_h])
        rotate([tilt, 0, 0]) translate([0, 0, pod_depth-pod_axis_from_back]) mirror([0,0,1]) {
            color("LightSkyBlue") pod();
            color("SteelBlue") translate([0,0,pod_depth+2]) mirror([0,0,1]) podback();
        }
}

if (PART == "body") body();
else if (PART == "lid") lid();
else if (PART == "pod") pod();
else if (PART == "podback") podback();
else assembly(TILT);
