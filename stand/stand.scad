// Adjustable, locking stand for the snowflake PCB.
//
// Print one base, one arm and one holder, plus two bolts. Each part is already
// in its print orientation and none of them need supports.
//
// Assembly: a bolt goes through the plain hole in the base (or holder) ear and
// screws into the threaded arm. To change an angle, loosen the bolt until the
// teeth clear each other, rotate, then tighten it again.
//
// Export a single part with e.g.
//   openscad -D 'part="holder"' -o holder.stl stand.scad

include <BOSL2/std.scad>
include <BOSL2/threading.scad>
use <../holiday-snowflake.scad>

/* [View] */
part = "assembly"; // [assembly, plate, base, arm, holder, bolt]
// Backwards tilt of the arm in the assembly view. If this is 30 degrees or more
// above holder_tilt, the arm hits the bottom of the holder.
arm_tilt = 30; // [-90:15:90]
// Backwards tilt of the PCB in the assembly view
holder_tilt = 15; // [0:15:75]
// Show the PCB and battery pack in the assembly view
show_board = true;

/* [PCB hooks] */
// Width of each hook arm (the slot in the PCB measures 4.75)
hook_width = 4;
// Added to the 10mm branch width to get the gap between the hook arms
hook_gap_tolerance = 0.6;
// Slope of the hook arms, matching the bottom edges of the hexagon
hook_angle = 30;
// Vertical thickness at the inner (thinnest) side of each hook arm
hook_thickness = 3.5;
// Flat undersides print without supports. false = underside is also sloped
hook_flat_underside = true;
// How far the lip rises in front of the PCB. The battery pins are soldered just
// above the lips, so anything over 1.5 can touch the solder joints.
lip_height = 1.5;
lip_thickness = 2.5;
pcb_thickness = 1.6;
// Extra room between the battery keepout and the lip
pcb_tolerance = 0.6;

/* [Battery pack] */
// Keystone 2462 (2xAA): [width, depth, height]. Measure depth with batteries in!
battery_size = [32.9, 16, 59.5];
battery_tolerance = 0.5;

/* [Holder] */
back_width = 35;
back_thickness = 4;
// Top of the back plate, measured from the center of the PCB
back_top = 32;
// Distance from the back plate to the center of the joint
holder_standoff = 18;

/* [Locking joint] */
joint_diameter = 22;
joint_teeth = 24; // 360 / 24 = 15 degree steps
// Tooth height as a fraction of the radius
tooth_slope = 0.1;
// Portion of each crest to flatten, so the sides of the teeth make contact first
tooth_crest_clip = 0.12;
ear_thickness = 8;
// Keeps everything but the teeth away from the neighboring part
joint_relief = 0.45;

/* [Bolt] */
bolt_diameter = 10;
bolt_pitch = 2.5;
thread_depth = 1;
// Added to the diameter of the threaded holes. Increase if the bolts are tight
thread_tolerance = 0.5;
// Added to the diameter of the plain holes
hole_tolerance = 0.6;
bolt_head_diameter = 22;
bolt_head_height = 6;

/* [Arm] */
// Distance between the two joints
arm_length = 70;
arm_thickness = 8;
arm_width = 13;

/* [Base] */
// Center to corner
base_radius = 55;
base_thickness = 5;
base_rim = 9;
base_spoke = 8;
base_pivot_height = 22;

/* [Hidden] */
$fa = 3;
$fs = 0.4;
eps = 0.01;

// Joint
joint_radius = joint_diameter / 2;
// Slightly inside the toothed ring. Overlapping walls that almost line up would
// leave tiny slivers, resulting in a non-manifold mesh.
ear_radius = joint_radius - 0.1;
hole_diameter = bolt_diameter + hole_tolerance;
tooth_inner_radius = hole_diameter / 2 + 0.5;
// How far the teeth reach above and below the plane where the two parts meet
function tooth_amplitude(r) = r * tooth_slope / 2;
body_recess = tooth_amplitude(joint_radius) + joint_relief;
core_recess = tooth_amplitude(tooth_inner_radius) + 0.1;

// PCB position. The PCB is centered on X=0, Z=0 and faces -Y.
// Y=0 is the front of the back plate, which the battery pack rests against.
hook_inner = (snowflake_branch_thickness() + hook_gap_tolerance) / 2;
hook_outer = hook_inner + hook_width;
// Height of the bottom edge of the hexagon, whose lowest corner is at X=0
function hex_edge_z(x) = -snowflake_hex_radius() + x * tan(hook_angle);
// Sloped undersides stay just above the bottom, since touching it along a single
// edge would result in a non-manifold mesh
holder_bottom = hex_edge_z(hook_inner) - hook_thickness
    - (hook_flat_underside ? 0 : 0.5);
pcb_slot_start = battery_size.y + battery_tolerance;
pcb_slot_end = pcb_slot_start + pcb_thickness + pcb_tolerance;
holder_pivot = [0, back_thickness + holder_standoff, 0];

assert(tooth_inner_radius < joint_radius - 2, "joint_diameter is too small for the bolt");
assert(holder_standoff > max(joint_diameter, bolt_head_diameter) / 2 + 1,
    "holder_standoff is too small for the joint or bolt head");
assert(base_pivot_height > base_thickness + max(joint_diameter, bolt_head_diameter) / 2 + 1,
    "base_pivot_height is too small for the joint or bolt head");

//
// Locking joint
//

// Ring with teeth facing up. The parts meet at Z=0, and the ring extends down
// to Z=-thickness. Mating rings have to be half a tooth apart, so that the
// crests of one line up with the valleys of the other: the arm uses
// half_step=false and both ears use half_step=true.
// The height of the teeth is proportional to the radius (like a Hirth joint),
// so they make contact along their full length.
module toothed_ring(thickness, half_step=false) {
    steps = joint_teeth * 16;
    phase = half_step ? 180 : 0;
    rings = [
        for (i = [0:steps-1])
            let (
                a = 360 * i / steps,
                wave = min(cos(joint_teeth * a + phase), 1 - tooth_crest_clip)
            )
            [
                for (p = [
                    [tooth_inner_radius - eps, -thickness],
                    [joint_radius, -thickness],
                    [joint_radius, tooth_amplitude(joint_radius) * wave],
                    [tooth_inner_radius - eps, tooth_amplitude(tooth_inner_radius) * wave],
                ])
                [p.x * cos(a), p.x * sin(a), p.y]
            ]
    ];
    vnf_polyhedron(vnf_vertex_array(rings, col_wrap=true, row_wrap=true));
}

// Toothed ring including the solid core that the bolt hole gets cut from
module joint_end(thickness, half_step=false) {
    toothed_ring(thickness, half_step);
    down(thickness) cyl(r=tooth_inner_radius, h=thickness - core_recess, anchor=BOTTOM);
}

// Ear with its pivot at the origin and its teeth facing +X.
// The children are the 2D side profile, where 2D X/Y become 3D Y/Z.
module ear() {
    difference() {
        union() {
            // Maps the joint's Z axis to +X, and its X/Y axes to Y/Z
            multmatrix([[0,0,1,0], [1,0,0,0], [0,1,0,0], [0,0,0,1]]) {
                joint_end(ear_thickness + 1, half_step=true);
                down(ear_thickness + 1)
                    linear_extrude(ear_thickness + 1 - body_recess) children();
            }
        }
        // Trim the extra 1mm in a single cut, so that the back is perfectly flat
        left(ear_thickness) cuboid([10, 200, 200], anchor=RIGHT);
        // The flattened teardrop lets this horizontal hole print without supports
        zrot(90)
            teardrop(d=hole_diameter, h=3 * ear_thickness, cap_h=hole_diameter / 2 + 0.4);
    }
}

//
// Parts
//

module bolt_thread(length, internal=false) {
    trapezoidal_threaded_rod(
        d=bolt_diameter + (internal ? thread_tolerance : 0),
        l=length,
        pitch=bolt_pitch,
        thread_angle=90, // 45 degree overhangs
        thread_depth=thread_depth,
        internal=internal,
        bevel1=internal,
        bevel2=true,
        blunt_start=false,
        anchor=BOTTOM
    );
}

// Sits on its head, which is at the bottom
module bolt() {
    grips = 16;
    difference() {
        cyl(d=bolt_head_diameter, h=bolt_head_height, chamfer=0.8, anchor=BOTTOM);
        zrot_copies(n=grips, r=bolt_head_diameter / 2 + 0.5)
            down(eps) cyl(d=2.6, h=bolt_head_height + 1, anchor=BOTTOM);
    }
    // Overlaps the head slightly, and ends just short of the outside of the arm
    up(bolt_head_height - 0.5)
        bolt_thread(ear_thickness + arm_thickness);
}

// Lies flat with the teeth facing up. Runs along +Y from the base joint (at the
// origin) to the holder joint. The parts meet at Z=0.
module arm() {
    difference() {
        union() {
            for (y = [0, arm_length]) back(y) joint_end(arm_thickness);
            down(arm_thickness)
                cuboid(
                    [arm_width, arm_length, arm_thickness - body_recess],
                    chamfer=1, edges="Y",
                    anchor=BOTTOM+FRONT
                );
        }
        for (y = [0, arm_length]) back(y) {
            // Remove the parts of the bar that stick into the joint's center
            down(arm_thickness)
                bolt_thread(arm_thickness - core_recess, internal=true);
            down(core_recess + eps)
                cyl(r=tooth_inner_radius - eps, h=2, anchor=BOTTOM);
        }
    }
}

// Right hook arm, as seen from the front of the PCB. The sides are vertical and
// only the top is sloped. A rectangle rotated by 30 degrees would be
// 4*cos(30) + 3.5*sin(30) = 5.2mm wide, which is too wide for the slot.
module hook() {
    // Flat undersides get trimmed to size by holder()
    function underside(x) = hook_flat_underside
        ? holder_bottom - 1
        : hex_edge_z(x) - hook_thickness;
    function profile(rise) = [
        [hook_inner, underside(hook_inner)],
        [hook_outer, underside(hook_outer)],
        [hook_outer, hex_edge_z(hook_outer) + rise],
        [hook_inner, hex_edge_z(hook_inner) + rise],
    ];
    // Extrudes from Y=0 towards -Y
    module extrude_forward(length) xrot(90) linear_extrude(length) children();

    // Starts inside the back plate
    back(1) extrude_forward(pcb_slot_end + lip_thickness + 1)
        polygon(profile(0));
    fwd(pcb_slot_end) extrude_forward(lip_thickness)
        polygon(profile(lip_height));
}

// Space for the battery pack. Its bottom corners are lower than the outer sides
// of the hooks, so the hooks need to be trimmed behind the PCB.
module battery_keepout() {
    cuboid(
        [
            battery_size.x + 2 * battery_tolerance,
            pcb_slot_start,
            battery_size.z + 2 * battery_tolerance
        ],
        anchor=BACK
    );
}

// Modeled in PCB coordinates (see "PCB position" above)
module holder() {
    back_height = back_top - holder_bottom;
    // The gusset's underside is tangent to the joint, at 45 degrees
    gusset_bottom = holder_pivot.z - holder_standoff - joint_radius * sqrt(2);

    // Everything extends below the print bed and gets trimmed in a single cut, so
    // that the bottom is perfectly flat
    difference() {
        union() {
            // Back plate. Only the top corners are rounded, since it prints standing up
            up(holder_bottom - 1)
                cuboid(
                    [back_width, back_thickness, back_height + 1],
                    rounding=6, edges=[TOP+LEFT, TOP+RIGHT],
                    anchor=BOTTOM+FRONT
                );

            difference() {
                xflip_copy() hook();
                battery_keepout();
            }

            translate(holder_pivot) ear() hull() {
                circle(r=ear_radius);
                translate([-holder_standoff - 1, gusset_bottom - holder_pivot.z])
                    square([1, joint_radius - gusset_bottom + holder_pivot.z]);
            }
        }
        up(holder_bottom) cuboid([200, 200, 100], anchor=TOP);
    }
}

// Hexagonal rim with spokes, like a simplified snowflake
module base() {
    foot = joint_diameter + 8;
    // Rim width is measured perpendicular to the sides
    inner_radius = base_radius - base_rim / cos(30);

    linear_extrude(base_thickness) {
        difference() {
            hexagon(r=base_radius, rounding=4, spin=30);
            hexagon(r=inner_radius, rounding=2, spin=30);
        }
        zrot_copies(n=6, sa=30)
            rect([base_radius - base_rim, base_spoke], anchor=LEFT);
        hexagon(r=foot / 2 + 5, rounding=2, spin=30);
    }

    up(base_pivot_height) ear() hull() {
        circle(r=ear_radius);
        translate([-foot / 2, -base_pivot_height])
            square([foot, base_thickness]);
    }
}

//
// Views
//

module board_preview() {
    fwd(battery_size.y) xrot(90)
        color("white") linear_extrude(pcb_thickness) snowflake_board($fn=16);
    color("dimgray") cuboid(battery_size, anchor=BACK);
}

// Stands the arm up, with its teeth facing the ears (-X)
module arm_upright() {
    // This has to be a rotation. Mirroring the arm would reverse its threads.
    multmatrix([[0,0,-1,0], [-1,0,0,0], [0,1,0,0], [0,0,0,1]]) arm();
}

// Turns a bolt so that it goes through an ear, towards +X
module bolt_in_ear() {
    left(ear_thickness + bolt_head_height) yrot(90) bolt();
}

module assembly() {
    color("steelblue") base();
    up(base_pivot_height) {
        color("gold") bolt_in_ear();
        xrot(-arm_tilt) {
            color("lightsteelblue") arm_upright();
            up(arm_length) xrot(arm_tilt - holder_tilt) {
                color("gold") bolt_in_ear();
                translate(-holder_pivot) {
                    color("steelblue") holder();
                    if (show_board && $preview) board_preview();
                }
            }
        }
    }
}

module holder_printable() up(-holder_bottom) holder();
module arm_printable() up(arm_thickness) arm();

if (part == "assembly") assembly();
else if (part == "base") base();
else if (part == "arm") arm_printable();
else if (part == "holder") holder_printable();
else if (part == "bolt") bolt();
else if (part == "plate") {
    base();
    translate([75, -arm_length / 2, 0]) arm_printable();
    translate([115, 0, 0]) holder_printable();
    for (y = [-1, 1]) translate([155, y * 18, 0]) bolt();
}
else assert(false, str("Unknown part: ", part));
