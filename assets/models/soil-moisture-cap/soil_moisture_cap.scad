// =============================================================
//  土壌水分センサー用 防水キャップ＋深さストッパー
//   対象：静電容量式 土壌水分センサー v1.2 / v2.0（基板 98 × 23 mm）
//   - キャップ前／キャップ後ろ：基板上部の電子部品を前後から挟んで覆う
//     下端のつばが地面に当たり、毎回同じ深さで挿さる
//   - 下穴へら：センサーを挿す前に土に切れ目を入れ、基板を傷めないようにする
//  単位: mm   OpenSCAD 2021.01 以降
//  出力したい部品を part に指定して F6 → STL 書き出し
// =============================================================

part = "assembly"; // "front" "back" "pilot" "assembly"

$fn = 48;
eps = 0.01;
tol = 0.3;              // はめ合いのすき間

// ---------- センサー基板 ----------
pcb_w = 23;             // 幅
pcb_l = 98;             // 長さ
pcb_t = 1.6;            // 厚さ
cover_h = 30;           // 上端から何 mm を覆うか（基板の白線＝挿してよい限界に合わせる）
front_parts = 7;        // 部品面（表）の部品の高さ
back_parts  = 1.5;      // 裏面のはんだの出っ張り
conn_h = 9;             // 基板上端から上に出るコネクタとケーブルの曲がり
conn_w = 16;            // コネクタまわりの空間の幅

// ---------- ケース ----------
wall   = 2.0;
back_wall = 4.0;        // 後ろ側は厚くして、タッピングねじがしっかり効くように
side   = 7.0;           // 左右の壁（ねじ穴が入る厚さ）
cable_d = 5.0;          // ケーブルの穴（太いケーブルなら 6〜7）
screw_clear = 3.4;      // M3 ねじが通る穴（前側）
screw_tap   = 2.6;      // M3 タッピングの下穴（後ろ側）
screw_head  = 6.2;      // ねじ頭のざぐり
screw_z = [-cover_h + 7, -4];   // ねじの高さ（基板上端が z=0）

// ---------- つば（深さストッパー） ----------
fl_w = 84;              // 左右の幅（前後は本体と同じ厚さ。外側の面を下にして印刷できるように）
fl_t = 3;

// ---------- 下穴へら ----------
pl_w = pcb_w + 3;       // 刃の幅（基板より少し広く）
pl_t = 3.2;             // 刃の厚さ
pl_len = pcb_l - cover_h + 6;   // 刃の長さ（挿す深さ＋少し）
pl_tip = 14;            // とがった部分
pl_grip_w = 84;         // 持ち手の幅
pl_grip_h = 22;         // 持ち手の高さ
pl_grip_t = 10;         // 持ち手の厚さ

// 外形
in_x  = pcb_w/2 + tol;
out_x = in_x + side;
y_front = pcb_t/2 + front_parts + wall;
y_back  = -(pcb_t/2 + back_parts + back_wall);
z_bot = -cover_h;
z_top = conn_h + wall;

// =============================================================
module shell() {
    // 外形（角を少し丸めた箱）＋上面の水切りの面取り
    hull() {
        translate([-out_x, y_back, z_bot]) cube([2*out_x, y_front-y_back, z_top-z_bot-3]);
        translate([-out_x+3, y_back+1, z_top-eps]) cube([2*out_x-6, y_front-y_back-2, eps]);
    }
    // つば
    hull() for (sx=[-1, 1]) translate([sx*(fl_w/2-4), 0, z_bot])
        translate([0, y_back, 0]) cube([eps, y_front-y_back, fl_t], center=false);
    // つばの補強（本体とのつなぎ目）
    for (sx=[-1, 1]) hull() {
        translate([sx*out_x - (sx>0 ? 0 : 1), y_back, z_bot]) cube([1, y_front-y_back, fl_t+8]);
        translate([sx*(fl_w/2-6) - (sx>0 ? 0 : 1), y_back, z_bot]) cube([1, y_front-y_back, fl_t]);
    }
}

module cavities() {
    // 基板が入る溝（下は抜けている）
    translate([-in_x, -pcb_t/2-0.2, z_bot-1]) cube([2*in_x, pcb_t+0.4, cover_h+1+tol]);
    // 表側の部品の空間
    translate([-in_x, 0, z_bot+fl_t+1]) cube([2*in_x, pcb_t/2+front_parts, cover_h-fl_t-1+tol]);
    // 裏側のはんだの空間
    translate([-in_x, -pcb_t/2-back_parts, z_bot+fl_t+1]) cube([2*in_x, pcb_t/2+back_parts, cover_h-fl_t-1+tol]);
    // コネクタとケーブルの空間
    translate([-conn_w/2, -pcb_t/2-back_parts, 0]) cube([conn_w, pcb_t+back_parts+front_parts, conn_h]);
    // ケーブルの穴（上面。前後で半分ずつ）
    translate([0, 0, conn_h-1]) cylinder(d=cable_d, h=wall+5);
}

module screw_holes(front=true) {
    for (sx=[-1, 1], z=screw_z) translate([sx*(in_x+side/2), 0, z]) {
        if (front) {
            rotate([-90,0,0]) translate([0,0,-1]) cylinder(d=screw_clear, h=y_front+2);
            translate([0, y_front-2, 0]) rotate([-90,0,0]) cylinder(d=screw_head, h=3);
        } else {
            rotate([90,0,0]) translate([0,0,-1]) cylinder(d=screw_tap, h=-y_back-0.6+1);
        }
    }
}

// 組み立てた向きのキャップ（y=0 が前後の合わせ目）
module cap_front_asm() {
    difference() {
        intersection() { shell(); translate([-100, 0, -100]) cube([200, 100, 200]); }
        cavities();
        screw_holes(true);
    }
}
module cap_back_asm() {
    difference() {
        intersection() { shell(); translate([-100, -100, -100]) cube([200, 100, 200]); }
        cavities();
        screw_holes(false);
    }
}

// 印刷する向き：外側の面を下に（内側の空間が上を向くのでサポート不要）
module cap_front() { translate([0, 0, y_front]) rotate([-90,0,0]) cap_front_asm(); }
module cap_back()  { translate([0, 0, -y_back]) rotate([90,0,0]) cap_back_asm(); }

// ---------- 下穴へら（印刷する向き：寝かせる） ----------
// y = 長さ方向（y=0 が刃先）、z = 厚さ
module pilot() {
    // 刃
    hull() {
        translate([-1, 0, 0]) cube([2, eps, pl_t]);
        translate([-pl_w/2, pl_tip, 0]) cube([pl_w, eps, pl_t]);
    }
    translate([-pl_w/2, pl_tip, 0]) cube([pl_w, pl_len-pl_tip, pl_t]);
    // 刃のつけ根（持ち手へ広がる）
    hull() {
        translate([-pl_w/2, pl_len-eps, 0]) cube([pl_w, eps, pl_t]);
        translate([-pl_w/2-6, pl_len+8, 0]) cube([pl_w+12, eps, pl_grip_t]);
    }
    // 持ち手（角を丸める）
    translate([0, pl_len+8, 0]) hull() for (x=[-pl_grip_w/2+5, pl_grip_w/2-5], y=[5, pl_grip_h-5])
        translate([x, y, 0]) cylinder(r=5, h=pl_grip_t);
}

// ---------- 組み立て確認 ----------
module sensor_dummy() {   // 基板の目安（印刷しない）
    color("DimGray") hull() {
        translate([-pcb_w/2, -pcb_t/2, -pcb_l+8]) cube([pcb_w, pcb_t, pcb_l-8]);
        translate([-pcb_w/2+6, -pcb_t/2, -pcb_l]) cube([pcb_w-12, pcb_t, 8]);
    }
    color("White") translate([-5, pcb_t/2, -1]) cube([10, 5.5, 7]);   // コネクタ
}

module assembly() {
    sensor_dummy();
    color("WhiteSmoke") cap_front_asm();
    color("Gainsboro") cap_back_asm();
    color("LightSkyBlue") translate([60, -50, -pcb_l]) rotate([0,0,90]) pilot();   // 地面に置いた下穴へら
}

if (part == "front") cap_front();
if (part == "back") cap_back();
if (part == "pilot") pilot();
if (part == "dummy") sensor_dummy();
if (part == "assembly") assembly();
