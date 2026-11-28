// =============================================================
//  QR 圃場杭（圃場ラベル）
//   - 杭（T 字断面。土に挿す先がとがっている）
//   - QR プレート（50 mm 角の QR シール＋圃場名シールを貼るくぼみつき）
//  スマホで QR を読むと、その圃場の記録画面（GAP Tracker など）が開く。
//  単位: mm   OpenSCAD 2021.01 以降
//  出力したい部品を part に指定して F6 → STL 書き出し
// =============================================================

part = "assembly"; // "stake" "plate" "assembly"

$fn = 48;
eps = 0.01;
tol = 0.3;              // はめ合いのすき間（きつければ 0.4）

// ---------- 杭 ----------
stake_len = 200;        // 杭の長さ（印刷できるベッドの対角に収まる長さに）
tip_len   = 50;         // とがった部分の長さ
fl_w = 18;              // フランジ（平らな板）の幅
fl_t = 3;               // フランジの厚さ
rib_h = 8;              // リブ（立てた板）の高さ
rib_t = 3.6;            // リブの厚さ

// ---------- QR プレート ----------
pl_w = 80;              // 幅
pl_h = 88;              // 高さ
pl_t = 3.2;             // 厚さ
pl_r = 6;               // 角の丸み
qr_size  = 52;          // QR シールのくぼみ（50 mm のシール＋すき間）
qr_top   = 6;           // 上端から QR くぼみまで
name_w = 68;            // 圃場名シールのくぼみ
name_h = 16;
name_bottom = 8;        // 下端から圃場名くぼみまで
recess = 0.8;           // くぼみの深さ

// ---------- ソケット（杭を差し込む部分） ----------
sock_len  = 40;         // 差し込む深さ
sock_wall = 2.4;
pin_d     = 3.3;        // 抜け止めピン（M3 ボルト・結束バンド・針金）の穴

// =============================================================
module rounded_plate(w, h, t, r) {
    hull() for (x=[-w/2+r, w/2-r], y=[r, h-r]) translate([x, y, 0]) cylinder(r=r, h=t);
}

// ---------- 杭（印刷する向き：フランジを下に寝かせる） ----------
// x = 長さ方向（x=0 が先端）、y = 幅、z = 高さ
module stake() {
    difference() {
        union() {
            // フランジ
            hull() {
                translate([0, -0.6, 0]) cube([eps, 1.2, fl_t]);
                translate([tip_len, -fl_w/2, 0]) cube([eps, fl_w, fl_t]);
            }
            translate([tip_len, -fl_w/2, 0]) cube([stake_len-tip_len, fl_w, fl_t]);
            // リブ
            hull() {
                translate([0, -rib_t/2, 0]) cube([eps, rib_t, fl_t]);
                translate([tip_len, -rib_t/2, 0]) cube([eps, rib_t, fl_t+rib_h]);
            }
            translate([tip_len, -rib_t/2, 0]) cube([stake_len-tip_len, rib_t, fl_t+rib_h]);
        }
        // 抜け止めピンの穴（ソケットの穴と同じ位置）
        translate([stake_len - sock_len/2, 0, fl_t + rib_h/2]) rotate([90,0,0])
            cylinder(d=pin_d, h=rib_t+2, center=true);
    }
}

// ---------- QR プレート（印刷する向き：表を下に） ----------
// x = 幅、y = 高さ（使うときの上）、z = 厚さ（z=0 が表）
module plate() {
    so_w = fl_w + 2*tol + 2*sock_wall;
    so_d = fl_t + rib_h + 2*tol + sock_wall;
    difference() {
        union() {
            rounded_plate(pl_w, pl_h, pl_t, pl_r);
            // ソケット：背面の下側
            hull() {
                translate([-so_w/2, 0, pl_t-eps]) cube([so_w, sock_len, so_d]);
                // 上側を斜めにしてサポートなしで印刷できるように
                translate([-so_w/2, sock_len, pl_t-eps]) cube([so_w, so_d, eps]);
            }
        }
        // QR シールのくぼみ
        translate([-qr_size/2, pl_h-qr_top-qr_size, -eps]) cube([qr_size, qr_size, recess]);
        // 圃場名シールのくぼみ
        translate([-name_w/2, name_bottom, -eps]) cube([name_w, name_h, recess]);
        // 杭を差し込む穴（下から。T 字断面）
        translate([0, -1, pl_t]) {
            translate([-(fl_w/2+tol), 0, 0]) cube([fl_w+2*tol, sock_len-2+1, fl_t+tol]);
            translate([-(rib_t/2+tol), 0, 0]) cube([rib_t+2*tol, sock_len-2+1, fl_t+rib_h+2*tol]);
        }
        // 抜け止めピンの穴（左右に貫通）
        translate([0, sock_len/2, pl_t + fl_t + rib_h/2 + tol/2]) rotate([0,90,0])
            cylinder(d=pin_d, h=so_w+2, center=true);
    }
}

// ---------- 組み立て確認 ----------
module assembly() {
    z0 = stake_len - (sock_len - 2);            // プレート下端の高さ
    color("WhiteSmoke") translate([0, 0, z0]) rotate([90,0,0]) plate();
    color("Peru") translate([0, -(pl_t + tol/2), 0]) rotate([0,-90,90]) stake();
}

if (part == "stake") stake();
if (part == "plate") plate();
if (part == "assembly") assembly();
