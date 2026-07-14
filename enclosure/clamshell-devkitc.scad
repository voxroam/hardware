// ============================================================================
// Open intercom node — openable clamshell enclosure (PROTOBOARD STAGE)
// Two-board sandwich (classic ESP32 WROOM + ESP32-S3 WROOM-1U) + I2S amp,
// chipsets facing outward, foam between, connectorized + reflashable.
//
// SCOPE: this is the protoboard/dev-board enclosure, NOT the production
// PCB-over-cell module (that envelope is size-estimate.md; that BOM is
// ../schematics/BOM-production.md). Different mechanical concept — do not
// conflate the two.
//
// Units: mm. Renderer: OpenSCAD 2021.01+  (`openscad -o out.stl this.scad`)
// License: CC-BY-SA 4.0 (see ../LICENSE-enclosure.txt).
//
// ⚠ EVERY dimension below marked  // MEASURE  is a PLACEHOLDER. Put calipers on
//   your actual boards/connectors and replace it. Nothing here is a spec value.
//   Envelope planning numbers (battery-dominated) live in size-estimate.md;
//   this file is the parametric geometry, gated on the same unmeasured items.
// ============================================================================

$fn = 48;

// ---- Board sandwich (MEASURE all of these) --------------------------------
board_l         = 55;   // MEASURE: longest board footprint (S3-WROOM-1U devkit)
board_w         = 28;   // MEASURE: widest board footprint
board_th        = 1.6;  // MEASURE: PCB thickness
comp_clear_out  = 6;    // MEASURE: tallest part on the OUTWARD face (USB jack / can)
comp_clear_in   = 3;    // MEASURE: tallest part on the INWARD (foam) face
foam_th         = 6;    // foam damping layer between the two boards
amp_l           = 20;   // MEASURE: I2S amp board
amp_w           = 17;   // MEASURE
amp_th          = 1.6;  // MEASURE

// Stack height = board+parts | foam | board+parts, plus amp tucked beside.
stack_h = comp_clear_out + board_th + comp_clear_in
        + foam_th
        + comp_clear_in + board_th + comp_clear_out;

// ---- Case shell -----------------------------------------------------------
wall        = 2.4;   // side wall
floor_th    = 2.0;   // base floor
lid_th      = 2.0;   // lid top
clear       = 1.5;   // clearance board edge -> inner wall (per side)
lip_h       = 4;     // overlap lip between base and lid (keeps rain out, aligns)
lip_gap     = 0.25;  // print clearance on the lip fit

inner_l = board_l + 2*clear;
inner_w = board_w + 2*clear + amp_w + clear;   // amp sits alongside the stack
inner_h = stack_h + 2;                          // +2 breathing room

// ---- Corner screw bosses (M3, heat-set insert) ----------------------------
boss_d      = 7;
screw_dia   = 3.2;   // clearance for M3
insert_dia  = 4.2;   // MEASURE: your M3 heat-set insert OD
boss_inset  = boss_d/2 + 1;

// ---- Power variant --------------------------------------------------------
// "helmet" = internal 18650 (3.0-4.2V) + buck-boost to 3.3V, USB-C charge only.
// "car"    = 12V rail in via XT30 + buck + reverse-polarity/load-dump protect.
power_variant = "helmet";   // "helmet" | "car"

// ---- Panel connector cutouts (positions along the +X end wall) ------------
// MEASURE each connector's body/thread against its datasheet.
xt30_w = 16;  xt30_h = 16;      // XT30PW panel window (car only)       MEASURE
usbc_w = 9.2; usbc_h = 3.4;     // USB-C panel jack (helmet charge)     MEASURE
sma_d  = 6.5;                    // SMA bulkhead thread hole             MEASURE
jst_gh_w = 6;  jst_gh_h = 5;     // mic JST-GH panel slot                MEASURE
jst_ph_w = 8;  jst_ph_h = 6;     // speaker JST-PH panel slot            MEASURE

// ---- Thermal pad boss (S3 module can -> lid) ------------------------------
// A pillar off the lid presses a thermal pad onto the S3 shield can so the
// lid acts as a spreader. Position over the S3 can. MEASURE can_x/can_y.
therm_pad   = true;
can_x       = inner_l*0.5;
can_y       = inner_w*0.30;
can_w       = 16;   // MEASURE: WROOM-1U shield can footprint
can_l       = 16;   // MEASURE
pad_gap     = 1.0;  // compressed thermal-pad thickness

// ---- Antenna keep-out window (classic PCB-antenna edge) -------------------
// If the classic stays PCB-antenna, its meandered trace edge must NOT sit
// behind solid wall/foam. This thins the wall to a window over that edge.
// Set keepout_enable=false if you take the classic external too.
keepout_enable = true;
keepout_w = 20;  keepout_h = 8;  keepout_wall = 0.8;  // thinned wall
keepout_y = inner_w*0.7;

// ===========================================================================
// MODULES
// ===========================================================================

module rounded_box(l, w, h, r, wt) {
    // hollow box, open top, rounded vertical edges
    difference() {
        linear_extrude(h) offset(r) offset(-r) square([l, w]);
        translate([wt, wt, wt])
            linear_extrude(h) offset(r) offset(-r) square([l-2*wt, w-2*wt]);
    }
}

module corner_bosses(l, w, h, top=false) {
    pts = [[boss_inset, boss_inset],
           [l-boss_inset, boss_inset],
           [boss_inset, w-boss_inset],
           [l-boss_inset, w-boss_inset]];
    for (p = pts) translate([p[0], p[1], 0]) {
        difference() {
            cylinder(d=boss_d, h=h);
            if (top)  translate([0,0,-0.1]) cylinder(d=screw_dia, h=h+0.2);
            else      translate([0,0,h-6])  cylinder(d=insert_dia, h=6.1);
        }
    }
}

module end_wall_cutouts() {
    // cut through the +X end wall (x = outer_l). Y positions spread across wall.
    x = inner_l + 2*wall;
    // Power: XT30 window (car) OR USB-C charge jack (helmet)
    if (power_variant == "car")
        translate([x, inner_w*0.20, floor_th+2])
            rotate([0,90,0]) translate([0,0,-wall-1])
            linear_extrude(wall+2) translate([-xt30_h/2,-xt30_w/2]) square([xt30_h,xt30_w]);
    else
        translate([x, inner_w*0.20, floor_th+2])
            rotate([0,90,0]) translate([0,0,-wall-1])
            linear_extrude(wall+2)
            offset(usbc_h/2) offset(-usbc_h/2)
            translate([-usbc_h/2,-usbc_w/2]) square([usbc_h,usbc_w]);
    // SMA antenna
    translate([x, inner_w*0.45, floor_th+stack_h*0.6])
        rotate([0,90,0]) cylinder(d=sma_d, h=wall+2, center=true);
    // mic JST-GH
    translate([x, inner_w*0.68, floor_th+3])
        rotate([0,90,0]) translate([0,0,-wall-1])
        linear_extrude(wall+2) translate([-jst_gh_h/2,-jst_gh_w/2]) square([jst_gh_h,jst_gh_w]);
    // speaker JST-PH
    translate([x, inner_w*0.88, floor_th+3])
        rotate([0,90,0]) translate([0,0,-wall-1])
        linear_extrude(wall+2) translate([-jst_ph_h/2,-jst_ph_w/2]) square([jst_ph_h,jst_ph_w]);
}

module antenna_keepout() {
    // thin the -Y side wall to a window over the classic PCB antenna edge
    translate([inner_l*0.5, wall, floor_th+stack_h*0.5])
        cube([keepout_w, (wall-keepout_wall)*2, keepout_h], center=true);
}

// ---- BASE -----------------------------------------------------------------
module base() {
    outer_l = inner_l + 2*wall;
    outer_w = inner_w + 2*wall;
    difference() {
        union() {
            // floored shell
            difference() {
                rounded_box(outer_l, outer_w, floor_th+inner_h, 3, wall);
                // hollow already open-top; add floor by NOT cutting below floor_th
            }
            translate([0,0,0]) linear_extrude(floor_th)
                offset(3) offset(-3) square([outer_l, outer_w]);  // floor plate
            translate([wall,wall,floor_th]) corner_bosses(inner_l, inner_w, inner_h, top=false);
            // lip (inner ring rising above wall for lid overlap)
            translate([0,0,floor_th+inner_h])
                difference() {
                    linear_extrude(lip_h) offset(3) offset(-3) square([outer_l,outer_w]);
                    translate([wall-lip_gap, wall-lip_gap, -0.1])
                        linear_extrude(lip_h+0.2) square([inner_l+2*lip_gap, inner_w+2*lip_gap]);
                }
        }
        translate([0,0,floor_th]) end_wall_cutouts();
        if (keepout_enable) antenna_keepout();
    }
    // Standoffs to lift lower board off the floor (mount to CASE, not board-to-board)
    for (p=[[inner_l*0.25,inner_w*0.25],[inner_l*0.75,inner_w*0.25],
            [inner_l*0.25,inner_w*0.75],[inner_l*0.75,inner_w*0.75]])
        translate([wall+p[0], wall+p[1], floor_th]) cylinder(d=5, h=3);
}

// ---- LID ------------------------------------------------------------------
module lid() {
    outer_l = inner_l + 2*wall;
    outer_w = inner_w + 2*wall;
    difference() {
        union() {
            linear_extrude(lid_th) offset(3) offset(-3) square([outer_l,outer_w]);
            // inner plug that drops into the base lip
            translate([wall,wall,-lip_h+lip_gap])
                cube([inner_l, inner_w, lip_h]);
            // corner posts down to meet inserts, with clearance holes
            translate([wall,wall,-inner_h]) corner_bosses(inner_l, inner_w, inner_h, top=true);
            // thermal boss
            if (therm_pad)
                translate([wall+can_x, wall+can_y, -(inner_h - can_th_gap())])
                    cube([can_l, can_w, can_th_gap()], center=false);
        }
    }
}
function can_th_gap() = max(1, comp_clear_out - pad_gap); // pillar length to touch can

// ===========================================================================
// LAYOUT  — comment one out to export a single part
// ===========================================================================
base();
translate([0, inner_w + 3*wall + 8, 0]) lid();   // lid shown beside base
