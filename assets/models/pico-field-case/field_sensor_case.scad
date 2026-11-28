// =============================================================
//  圃場用 Pico W センサーケース（DHT22 / SHT31 対応）
//   - Picoボックス（本体）＋フタ
//   - 日射よけシェルター（キャップ＋リング×4＋ベース）
//  単位: mm   OpenSCAD 2021.01 以降
//  出力したい部品を part に指定して F6 → STL書き出し
//  土壌水分センサーも一緒につなぐときは cables = 3 にして box と lid を書き出す
// =============================================================

part = "assembly"; // "box" "lid" "cap" "ring" "base" "assembly"

$fn = 72;

// ---------- 共通 ----------
tol = 0.3;              // はめ合いのすき間（きつい場合は 0.4 に）

// ---------- Picoボックス ----------
in_L = 90;              // 内寸 長さ（USB側〜反対側）
in_W = 40;              // 内寸 幅
in_H = 30;              // 内寸 高さ（ピンヘッダ上向き＋ジャンパ線を想定）
wall = 2.4;
floor_t = 2.0;
lid_t   = 2.5;
lip_h   = 4.0;          // フタ裏のはめ込みリブ高さ
lip_t   = 1.6;

boss_d  = 8;            // フタ固定ボス
boss_hole = 2.6;        // M3タッピングビス用下穴（M3ネジ×10〜12mm）
boss_in = 3.5;           // 内壁からボス中心まで

pico_x  = 15;           // Pico中心のX位置（USB側に約35mmの余裕）
pico_hole_dx = 47;      // Pico取付穴ピッチ（長手）
pico_hole_dy = 11.4;    // Pico取付穴ピッチ（短手）
standoff_h = 6;
standoff_d = 5;
standoff_hole = 1.8;    // M2タッピングビス用下穴

notch_w = 5.2;          // ケーブル切り欠き幅（ケーブル径に合わせる）
notch_depth = 14;       // 上端からの切り欠き深さ
cables = 2;             // ケーブルの本数。3 にすると土壌水分センサー用の切り欠きが増える
notch_y = cables == 3 ? [-9, 0, 9]    // [USB, 温湿度センサー, 土壌水分センサー]
                      : [-9, 9];      // [USB, センサー] の位置
vent_d = 2.5;           // 結露水抜き穴

ear_w = 14;             // 取付耳の張り出し
ear_t = 3.5;
slot_len = 10;          // 結束バンド/ホースバンド穴（最大9mm幅まで）
slot_w = 3.5;

// ---------- 日射よけシェルター ----------
sh_in_r   = 18;         // 中心の通風・センサー空間（直径36）
fl_r      = 27;         // フランジ外半径
sh_out_r  = 40;         // 傘の外半径（直径80）
fl_t      = 2.0;        // フランジ厚
cone_t    = 2.5;        // 傘の厚み（鉛直方向）
cone_drop = sh_out_r - fl_r;  // 45度
post_r    = 22.5;       // 支柱穴の位置
post_od   = 7;
post_len  = 12;         // スペーサー長（段間 = post_len + fl_t）
rod_d     = 3.4;        // M3全ネジ用
post_ang  = [90, 210, 330];
n_rings   = 4;

base_t    = 14;
nut_af    = 5.5;        // M3ナット二面幅

// =============================================================
module rbox(l, w, h, r=3) {
    hull() for (sx=[-1,1], sy=[-1,1])
        translate([sx*(l/2-r), sy*(w/2-r), 0]) cylinder(r=r, h=h);
}

boss_pos = [for (sx=[-1,1], sy=[-1,1])
            [sx*(in_L/2-boss_in), sy*(in_W/2-boss_in)]];

module box() {
    oL = in_L + 2*wall;  oW = in_W + 2*wall;  oH = floor_t + in_H;
    difference() {
        union() {
            difference() {
                rbox(oL, oW, oH);
                translate([0,0,floor_t]) rbox(in_L, in_W, in_H+1, 1);
            }
            // フタ固定ボス
            for (p = boss_pos) translate([p[0], p[1], 0])
                cylinder(d=boss_d, h=oH);
            // Pico用スタンドオフ
            for (sx=[-1,1], sy=[-1,1])
                translate([pico_x + sx*pico_hole_dx/2, sy*pico_hole_dy/2, 0])
                    cylinder(d=standoff_d, h=floor_t+standoff_h);
            // 取付耳
            difference() {
                rbox(oL - 10, oW + 2*ear_w, ear_t, 5);
                for (sx=[-1,1], sy=[-1,1]) {
                    translate([sx*(in_L/2-17), sy*(oW/2+ear_w/2), 0])
                        cube([slot_len, slot_w, 20], center=true);
                }
                for (sy=[-1,1]) translate([0, sy*(oW/2+ear_w/2), -1])
                    cylinder(d=4.5, h=20);   // 杭・板へのビス止め用
            }
        }
        // ボス下穴
        for (p = boss_pos) translate([p[0], p[1], oH-20]) cylinder(d=boss_hole, h=21);
        // スタンドオフ下穴
        for (sx=[-1,1], sy=[-1,1])
            translate([pico_x + sx*pico_hole_dx/2, sy*pico_hole_dy/2, floor_t])
                cylinder(d=standoff_hole, h=standoff_h+1);
        // ケーブル切り欠き（USB側の短辺 = 設置時の下面）
        for (y = notch_y)
            translate([-in_L/2 - wall - 1, y, 0])
            hull() {
                translate([0,0,oH - notch_depth + notch_w/2])
                    rotate([0,90,0]) cylinder(d=notch_w, h=wall+2);
                translate([0, -notch_w/2, oH]) cube([wall+2, notch_w, 1]);
            }
        // 水抜き穴
        translate([-in_L/2 - wall - 1, 0, floor_t + vent_d/2 + 0.5])
            rotate([0,90,0]) cylinder(d=vent_d, h=wall+2);
    }
}

module lid() {
    oL = in_L + 2*wall;  oW = in_W + 2*wall;
    difference() {
        union() {
            rbox(oL, oW, lid_t);
            // はめ込みリブ
            difference() {
                translate([0,0,lid_t]) rbox(in_L-2*tol, in_W-2*tol, lip_h, 1);
                translate([0,0,lid_t-1])
                    rbox(in_L-2*tol-2*lip_t, in_W-2*tol-2*lip_t, lip_h+2, 0.5);
                for (p = boss_pos) translate([p[0], p[1], 0])
                    cylinder(d=boss_d+2*tol+0.4, h=20);
            }
            // 切り欠きをふさぐ舌（ケーブル径ぶんの穴を残す）
            for (y = notch_y)
                translate([-in_L/2 - wall + tol, y - (notch_w-2*tol)/2, lid_t])
                    cube([wall - 2*tol, notch_w - 2*tol, notch_depth - notch_w]);
        }
        for (p = boss_pos) translate([p[0], p[1], -1]) cylinder(d=3.4, h=lid_t+2);
    }
}

// ---------- シェルター（使用時の向きで定義） ----------
module shelter_plate(solid=false) {
    rin = solid ? 0 : sh_in_r;
    difference() {
        union() {
            rotate_extrude($fn=120) polygon([
                [rin, 0], [rin, fl_t], [fl_r, fl_t],
                [sh_out_r, fl_t - cone_drop],
                [sh_out_r, fl_t - cone_drop - cone_t],
                [fl_r, fl_t - cone_t], [fl_r, 0]
            ]);
            for (a = post_ang) rotate([0,0,a]) translate([post_r,0,-post_len])
                cylinder(d=post_od, h=post_len);
        }
        for (a = post_ang) rotate([0,0,a]) translate([post_r,0,-post_len-1])
            cylinder(d=rod_d, h=post_len+fl_t+2);
    }
}

// 印刷向き（フランジ面を下に、お椀状に）
module print_flip() { translate([0,0,fl_t]) mirror([0,0,1]) children(); }

module base() {
    difference() {
        union() {
            translate([0,0,-base_t]) cylinder(r=fl_r, h=base_t);
            // アーム
            translate([20, -8, -base_t]) cube([37, 16, base_t-5]);
            // 支柱取付板
            translate([52, -20, -base_t]) cube([5, 40, 40]);
            // 補強リブ
            hull() {
                translate([44, -3, -base_t]) cube([1, 6, base_t-5]);
                translate([52, -3, -base_t]) cube([1, 6, base_t+15]);
            }
            // センサー取付タブ
            translate([7, -9, 0]) cube([3, 18, 34]);
        }
        // M3全ネジ穴＋下面ナット凹み
        for (a = post_ang) rotate([0,0,a]) translate([post_r,0,0]) {
            translate([0,0,-base_t-1]) cylinder(d=rod_d, h=base_t+2);
            translate([0,0,-base_t-1]) cylinder(d=nut_af/cos(30)+0.4, h=4, $fn=6);
        }
        // ケーブル穴＋側面スリット（コネクタ付きでも通せる）
        translate([-4,0,-base_t-1]) cylinder(d=10, h=base_t+2);
        translate([-fl_r-1, -2.5, -base_t-1]) cube([fl_r-3, 5, base_t+2]);
        // センサー用結束バンド穴
        for (z=[9, 23], y=[-6, 6]) translate([8.5, y, z])
            cube([5, 2.2, 4], center=true);
        translate([5, 0, 30]) rotate([0,90,0]) cylinder(d=3.2, h=10);
        // 支柱用バンド穴
        for (z=[-6, 16], y=[-13, 13]) translate([54.5, y, z])
            cube([8, slot_w, slot_len], center=true);
    }
}

module sensor_dummy() {   // DHT22（25 x 15.1 x 7.7）の目安
    color("white", 0.9) translate([-1, -7.55, 5]) cube([7.7, 15.1, 25]);
}

module assembly() {
    pitch = post_len + fl_t;
    color("gainsboro") base();
    sensor_dummy();
    for (i = [0:n_rings-1]) color("whitesmoke")
        translate([0,0,post_len + i*pitch]) shelter_plate();
    color("white") translate([0,0,post_len + n_rings*pitch]) shelter_plate(solid=true);
    // Picoボックス（支柱の下に設置した例）
    translate([90, 0, -150]) rotate([0,-90,0]) rotate([0,0,180]) {
        color("lightsteelblue") box();
        color("steelblue", 0.6) translate([0,0,floor_t+in_H+lid_t+0.5]) mirror([0,0,1]) lid();
    }
}

// =============================================================
if (part == "box")      box();
if (part == "lid")      lid();
if (part == "cap")      print_flip() shelter_plate(solid=true);
if (part == "ring")     print_flip() shelter_plate();
if (part == "base")     translate([0,0,base_t]) base();
if (part == "assembly") assembly();
