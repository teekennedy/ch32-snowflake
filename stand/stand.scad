// Adjustable, locking stand for the snowflake PCB.
//
// Print one base, one post, one arm and one holder, plus two bolts. Each part is
// already in its print orientation and none of them need supports.
//
// Assembly: the post slides into the base from the right (as seen from the
// front). The dovetail is a wedge, so push until it's tight. Each bolt goes
// through the plain hole in the post (or holder) ear from the right, and screws
// into the threaded arm. To change an angle, loosen the bolt until the teeth
// clear each other, rotate, then tighten it again.
//
// Disassembled, everything fits in a 7x7x1 inch box along with the PCB. See the
// "box" view, where the holder lies on its side and the base is upside down.
//
// Export a single part with e.g.
//   openscad -D 'part="holder"' -o holder.stl stand.scad

include <BOSL2/std.scad>
include <BOSL2/threading.scad>
include <BOSL2/rounding.scad>
include <BOSL2/skin.scad>
use <../holiday-snowflake.scad>

/* [View] */
part = "assembly"; // [assembly, plate, box, base, post, arm, holder, bolt]
// Backwards tilt of the arm in the assembly view. If this is 30 degrees or more
// above holder_tilt, the arm hits the bottom of the holder.
arm_tilt = 30; // [-90:15:90]
// Backwards tilt of the PCB in the assembly view
holder_tilt = 15; // [0:15:75]
// Show the PCB and battery pack in the assembly and box views
show_pcb = true;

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
// The holder gets packed on its side, so this is also its height in the box
back_width = 20;
back_thickness = 4;
// Top of the back plate, measured from the center of the PCB
back_top = 32;
// Distance from the back plate to the center of the joint
holder_standoff = 18;
// Height of the joint, measured from the center of the PCB. Raising it gives the
// curve below the joint more room, but the arm hits the holder at smaller angles.
holder_pivot_height = 4;
// The curve below the joint gets gradually closer to horizontal until it reaches
// this angle (measured from vertical), where it blends into the joint.
holder_max_overhang = 50; // [30:1:55]
// Radius of the curve between the top of the joint and the back plate
holder_top_radius = 12;

/* [Locking joint] */
joint_diameter = 22;
joint_teeth = 24; // 360 / 24 = 15 degree steps
// Tooth height as a fraction of the radius
tooth_slope = 0.1;
// Portion of each crest to flatten, so the sides of the teeth make contact first
tooth_crest_clip = 0.12;
ear_thickness = 6;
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
arm_thickness = 6;
arm_width = 13;

/* [Base] */
// Size of the base compared to the PCB, which is about 149mm from tip to tip
base_scale = 0.8;
base_thickness = 2.2;
base_pivot_height = 26;

/* [Post] */
// Size of the post and the raised part of the base: front to back, where it meets
// the flat part of the base
foot_length = 36;
// Same, but left to right. This is also the height of the post in the box.
foot_depth = 18;
// Radius of the curve between the joint and the base
foot_curve_radius = 20;
// Rounds the left edges of the post and the raised part of the base
foot_rounding = 1.5;
// Height where the post and base meet
dovetail_top = 7.2;
// Thickness of the base below the dovetail
dovetail_floor = 1.2;
// Width of the dovetail's neck, at its narrow end
dovetail_width = 14;
// Slope of the dovetail's sides, measured from vertical
dovetail_angle = 30;
// How much each side tapers along the dovetail's length, so that it wedges itself
// in place instead of wobbling
dovetail_taper = 4;
// Gap on each side when the post is flush with the base. This only changes where
// it gets tight. Increase if the post sticks out, decrease if it goes in too far.
dovetail_tolerance = 0.1;
// Gap below the dovetail, so that the post rests on top of the raised part
dovetail_floor_gap = 0.3;
// Wall that closes off the left end of the slot
dovetail_end_wall = 2.5;

/* [Box] */
// Inside of the box that everything gets packed into (7x7x1 inches)
box_size = [177.8, 177.8, 25.4];
// Space for the parts on the front of the PCB, which is packed facing down
pcb_front_height = 2;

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
holder_pivot = [0, back_thickness + holder_standoff, holder_pivot_height];

// Post position. The teeth are at X=0, and the bolt head is on the +X side.
post_right = ear_thickness;
post_left = post_right - foot_depth;
// Gap between the post and the end of the arm
arm_clearance = 1;
// How far the dovetail can be pushed past flush, with some room to spare
dovetail_travel = dovetail_tolerance / cos(dovetail_angle) / tan(dovetail_taper) + 0.8;
dovetail_left = post_left + dovetail_end_wall + dovetail_travel;
dovetail_depth = dovetail_top - dovetail_floor;

// Height available for anything packed on top of the PCB
box_height_above_pcb = box_size.z - pcb_front_height - pcb_thickness;
holder_packed_height = max(back_width, 2 * hook_outer);

assert(tooth_inner_radius < joint_radius - 2, "joint_diameter is too small for the bolt");
assert(holder_standoff > max(joint_diameter, bolt_head_diameter) / 2 + 1,
    "holder_standoff is too small for the joint or bolt head");
assert(base_pivot_height > dovetail_top + max(joint_diameter, bolt_head_diameter) / 2 + 2,
    "base_pivot_height is too small for the joint or bolt head");
assert(max(holder_packed_height, foot_depth, bolt_head_height + ear_thickness + arm_thickness)
    < box_height_above_pcb, "The holder, post or bolts are too tall for the box");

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

// Maps X/Y/Z to Y/Z/-X. Used to turn joints so that their teeth face -X, and to
// turn 2D side profiles so that 2D X/Y become 3D Y/Z. This is a mirror image, so
// don't use it for threads. The teeth are symmetrical, so they're unaffected.
module face_left() {
    multmatrix([[0,0,-1,0], [1,0,0,0], [0,1,0,0], [0,0,0,1]]) children();
}

// Ear with its pivot at the origin and its teeth facing -X. The back is 1mm too
// thick, so that it can be trimmed along with whatever it's attached to.
// The children are the 2D side profile, where 2D X/Y become 3D Y/Z.
module ear() {
    face_left() {
        joint_end(ear_thickness + 1, half_step=true);
        down(ear_thickness + 1)
            linear_extrude(ear_thickness + 1 - body_recess, convexity=6) children();
    }
}

// Cuts off everything past the back of an ear, so that it's perfectly flat
module ear_trim() {
    right(ear_thickness) cuboid([10, 200, 200], anchor=LEFT);
}

// Side profile of the holder's ear, relative to its pivot. It's shaped like an
// upside down teardrop, whose tip gets cut off by the print bed.
// Both curves are tangent to the joint and to the back plate.
function holder_ear_profile() =
    let (
        r = ear_radius,
        a = holder_max_overhang,
        plate = -holder_standoff,
        // Underside: vertical at the plate, and sloped by `a` at the joint
        r1 = (holder_standoff + r * cos(a)) / (1 - cos(a)),
        c1 = (r + r1) * [cos(a), -sin(a)],
        // Top side
        r2 = holder_top_radius,
        c2 = [plate + r2, sqrt((r + r2)^2 - (plate + r2)^2)],
        top_angle = atan2(c2.y, c2.x)
    )
    deduplicate(concat(
        [[plate - 1, c1.y]],
        arc(n=48, r=r1, cp=c1, start=180, angle=-a),
        arc(n=48, r=r, start=-a, angle=top_angle + a),
        arc(n=24, r=r2, cp=c2, start=top_angle - 180, angle=-top_angle),
        [[plate - 1, c2.y]]
    ));

// Side profile shared by the post and the raised part of the base, where Y=0 is
// the bottom of the base. The curves are tangent to the joint.
function foot_profile() =
    let (
        r = ear_radius,
        pivot = [0, base_pivot_height],
        corner = [foot_length / 2, base_thickness],
        centers = circle_circle_intersection(
            r1=r + foot_curve_radius, cp1=pivot,
            r2=foot_curve_radius, cp2=corner
        ),
        dummy = assert(len(centers) == 2, "foot_curve_radius doesn't fit"),
        // The other one would curve around the wrong side of the corner
        c = centers[0].x > centers[1].x ? centers[0] : centers[1],
        corner_angle = posmod(atan2(corner.y - c.y, corner.x - c.x), 360),
        joint_angle = posmod(atan2(pivot.y - c.y, pivot.x - c.x), 360),
        right_side = concat(
            [[corner.x, base_thickness / 2]],
            arc(n=40, r=foot_curve_radius, cp=c, start=corner_angle,
                angle=joint_angle - corner_angle),
            arc(n=48, r=r, cp=pivot, start=joint_angle - 180, angle=270 - joint_angle)
        )
    )
    deduplicate(concat(right_side, reverse(xflip(right_side))), closed=true);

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
            for (y = [0, arm_length]) back(y) joint_end(arm_thickness + 1);
            down(arm_thickness + 1)
                cuboid(
                    [arm_width, arm_length, arm_thickness + 1 - body_recess],
                    chamfer=1, edges=[TOP+LEFT, TOP+RIGHT],
                    anchor=BOTTOM+FRONT
                );
        }
        // Trim the extra 1mm in a single cut, so that the bottom is perfectly flat
        down(arm_thickness) cuboid([200, 3 * arm_length, 10], anchor=TOP);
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

            // Only the ear gets trimmed, since the back plate is wider
            translate(holder_pivot) difference() {
                ear() polygon(holder_ear_profile());
                ear_trim();
                // The flattened teardrop lets this horizontal hole print without
                // supports
                zrot(90) teardrop(
                    d=hole_diameter, h=3 * ear_thickness,
                    cap_h=hole_diameter / 2 + 0.4
                );
            }
        }
        up(holder_bottom) cuboid([200, 200, 100], anchor=TOP);
    }
}

// Solid that gets split into the post and the raised part of the base, so that
// the curves line up where they meet. The right side gets trimmed by ear_trim().
module foot_body() {
    right(post_right + 1) face_left()
        offset_sweep(
            foot_profile(), height=foot_depth + 1,
            top=os_circle(r=foot_rounding), steps=8, convexity=6
        );
}

// Wedge shaped dovetail along the X axis, whose neck is at Z=0. It narrows
// towards -X. `sections` is a list of [x, inset], where a negative inset makes it
// bigger. It extends above the neck, to overlap whatever it's attached to.
module dovetail_wedge(sections, depth) {
    function half_width(x, z) = dovetail_width / 2
        + (x - dovetail_left) * tan(dovetail_taper) - z * tan(dovetail_angle);
    skin([
        for (section = sections)
            let (
                x = section[0],
                inset = section[1] / cos(dovetail_angle),
                top = half_width(x, 1) - inset,
                bottom = half_width(x, -depth) - inset
            )
            [[x, -top, 1], [x, top, 1], [x, bottom, -depth], [x, -bottom, -depth]]
    ], slices=0);
}

// Modeled in base coordinates. The teeth face -X.
module post() {
    difference() {
        union() {
            difference() {
                foot_body();
                // Make room for the arm. The thick part below it follows the round
                // end of the arm, up to where the arm would hit it when tilted.
                up(base_pivot_height) face_left()
                    down(body_recess) linear_extrude(foot_depth, convexity=4) {
                        circle(r=joint_radius + arm_clearance);
                        translate([-foot_length, -arm_width / 2 - 2.5])
                            square(2 * foot_length);
                    }
            }
            up(base_pivot_height) face_left()
                joint_end(ear_thickness + 1, half_step=true);
        }
        ear_trim();
        up(base_pivot_height) xcyl(d=hole_diameter, h=3 * foot_depth);
        // Split from the base
        up(dovetail_top) cuboid([200, 200, 100], anchor=TOP);
        // Keeps the first layers from bulging out and lifting the post
        translate([post_right, 0, dovetail_top]) yrot(45) cuboid([0.6, 200, 0.6]);
    }
    // Both ends are slightly smaller, so that they don't get caught
    up(dovetail_top)
        dovetail_wedge([
            [dovetail_left, 0.4],
            [dovetail_left + 0.8, 0],
            [post_right - 0.6, 0],
            [post_right, 0.4],
        ], dovetail_depth - dovetail_floor_gap);
}

// Scaled down copy of the PCB, with one of its tips pointing forward
module base() {
    difference() {
        union() {
            linear_extrude(base_thickness, convexity=10)
                scale(base_scale) snowflake_board($fn=32);
            difference() {
                foot_body();
                ear_trim();
                up(dovetail_top) cuboid([200, 200, 100], anchor=BOTTOM);
            }
        }
        up(dovetail_top)
            dovetail_wedge([
                [post_left + dovetail_end_wall, -dovetail_tolerance],
                [post_right + 1, -dovetail_tolerance],
            ], dovetail_depth);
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

// Stands the arm up, with its teeth facing the ears (+X)
module arm_upright() {
    // This has to be a rotation. Mirroring the arm would reverse its threads.
    multmatrix([[0,0,1,0], [1,0,0,0], [0,1,0,0], [0,0,0,1]]) arm();
}

// Turns a bolt so that it goes through an ear, towards -X
module bolt_in_ear() {
    right(ear_thickness + bolt_head_height) yrot(-90) bolt();
}

module assembly() {
    color("steelblue") base();
    color("cornflowerblue") post();
    up(base_pivot_height) {
        color("gold") bolt_in_ear();
        xrot(-arm_tilt) {
            color("lightsteelblue") arm_upright();
            up(arm_length) xrot(arm_tilt - holder_tilt) {
                color("gold") bolt_in_ear();
                translate(-holder_pivot) {
                    color("steelblue") holder();
                    if (show_pcb && $preview) board_preview();
                }
            }
        }
    }
}

// Example of how everything fits in the box. Nothing overlaps, and only the base
// goes over the switch and USB port, which are next to the battery pack. (They
// aren't shown, but the base is at least as high as the top of the battery pack
// there, except for its raised part, which is 14mm above the PCB.)
module box_contents(items=["pcb", "base", "post", "arm", "holder", "bolts"]) {
    above_pcb = pcb_front_height + pcb_thickness;
    module show(item) if (in_list(item, items)) children();

    show("pcb") translate([100, box_size.y / 2, 0]) {
        up(pcb_front_height) {
            color("white") linear_extrude(pcb_thickness) snowflake_board($fn=16);
            up(pcb_thickness) color("dimgray")
                cuboid([battery_size.x, battery_size.z, battery_size.y], anchor=BOTTOM);
        }
    }
    // Upside down, on top of the battery pack
    show("base") color("steelblue")
        translate([124.5, box_size.y / 2, box_size.z - 0.5]) yrot(180) base();
    // Everything else goes between the base and the PCB, or to the left of them
    show("holder") color("lightsteelblue")
        translate([36, 45, above_pcb + holder_packed_height / 2])
            yrot(90) holder();
    show("post") color("cornflowerblue")
        translate([8, 106, above_pcb]) post_printable();
    show("arm") color("gold")
        translate([162, 43, above_pcb]) arm_printable();
    show("bolts") color("orange")
        for (x = [17, 43]) translate([x, 160, above_pcb]) bolt();
}

module box_view() {
    if (show_pcb) box_contents();
    else box_contents(["base", "post", "arm", "holder", "bolts"]);
    %linear_extrude(box_size.z) difference() {
        translate([-1, -1]) square([box_size.x + 2, box_size.y + 2]);
        square([box_size.x, box_size.y]);
    }
}

// Lies flat with the teeth facing up
module post_printable() up(post_right) yrot(90) post();
module holder_printable() up(-holder_bottom) holder();
module arm_printable() up(arm_thickness) arm();

if (part == "assembly") assembly();
else if (part == "box") box_view();
else if (part == "post") post_printable();
else if (part == "base") base();
else if (part == "arm") arm_printable();
else if (part == "holder") holder_printable();
else if (part == "bolt") bolt();
else if (part == "plate") {
    base();
    translate([75, -arm_length / 2, 0]) arm_printable();
    translate([115, 0, 0]) holder_printable();
    for (y = [-1, 1]) translate([145, y * 18, 0]) bolt();
    translate([95, 60, 0]) post_printable();
}
else assert(false, str("Unknown part: ", part));
