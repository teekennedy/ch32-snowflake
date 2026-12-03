// Jig to hold bottom-mounted through hole components in place while they're soldered from above

include <BOSL2/std.scad>

$fn=64;

// Diameter of the jig's main platform
platform_diameter = 100;
platform_height = 18;

// Amount to chamfer the top edge of the part cutouts
part_chamfer = -2;

// board positions taken from KiCAD model, made relative to board center
board_center = [150, 150];

// convert kicad positions to OpenSCAD by subtracting the board center and flipping the Y axis
function kicad_to_scad(pos) = [[1, 0], [0, -1]] * (pos - board_center);

module platform(diameter, height) {
  shape = regular_ngon(6, id=diameter, rounding=1);
  offset_sweep(shape, h=height, top=os_chamfer(width=2), anchor=BOT);
}

// battery holder dimensions from its datasheet
// https://s3.amazonaws.com/snapeda/datasheet/2462_Keystone.pdf
// z height is purposely longer than battery holder.
// Unlike the other components, the battery holder will be adhered to PCB with
// double sided tape, so the jig is not responsible for holding it flush
// against the PCB.
battery_holder_dimensions = [32.92 + 1.01, 59.51 + 1.52, platform_height + 1];
module battery_holder() {
  offset_sweep(rect(battery_holder_dimensions.xy, rounding=0.5), h=battery_holder_dimensions.z, top=os_chamfer(width=part_chamfer), anchor=TOP);
}

// USB-C port's position from the footprint's KiCAD properties
usb_c_port_pos = kicad_to_scad([170.925, 143.725]);
usb_c_port_rot = 90;
// Dimensions from USB-C port's datasheet
usb_c_port_tolerance = 0.2;
usb_c_port_dimensions = [8.95 + usb_c_port_tolerance, 3.16 + usb_c_port_tolerance, 10 + usb_c_port_tolerance];

module usb_c_port() {
  shape = glued_circles(d=usb_c_port_dimensions.y, spread=usb_c_port_dimensions.x - usb_c_port_dimensions.y, tangent=0);
  offset_sweep(shape, h=usb_c_port_dimensions.z, top=os_chamfer(width=part_chamfer), anchor=TOP);
}

// Dimensions from switch's datasheet
// https://s3.amazonaws.com/snapeda/datasheet/SWS045-030R22TSK_Global_Connector_Technology.pdf
switch_dimensions = [8.6 + 0.3, 6.9 + 0.3, 4.8];
switch_actuator_dimensions = [4.0 + 0.3, 3.0 + 0.25];
// switch's position, rotation from the footprint's KiCAD properties
switch_pos = kicad_to_scad([171.65, 158.225]);
switch_rot = -90;

module switch() {
  s = switch_dimensions;
  sa = switch_actuator_dimensions;
  // switch actuator offset
  sao = (s.x - sa.x)/2;
  // offset between the center of the combined shape and the shield center, which is what KiCAD uses as the origin
  switch_center_offset = [0, sa.y/4];

  move(switch_pos) zrot(switch_rot) move(switch_center_offset) {
    switch_shape = [[0,0], [s.x, 0], s.xy, [s.x - sao, s.y], [s.x - sao, s.y + sa.y], [sao, s.y + sa.y], [sao, s.y], [0, s.y]];
    offset_sweep(round_corners(switch_shape, r=0.15), h=s.z, top=os_chamfer(width=part_chamfer), anchor=TOP);
  }
}

difference() {
  platform(platform_diameter, platform_height);
  up(platform_height) {
    battery_holder();
    move(usb_c_port_pos) zrot(usb_c_port_rot) usb_c_port();
    switch();
  }
}
