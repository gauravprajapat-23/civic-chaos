class_name CivicStreetCarShell
extends RefCounted
## Three original low-poly lower bodies. Same width envelope, wheelbase,
## attachment points and collision for every variant. Cached per profile.

const PROFILES := ["city_compact", "family_saloon", "fleet_notchback"]
# Ring values: Z, overall half-width, upper shoulder Y, chamfer. Relative to
# the original chassis origin at Y=0.58; all coordinates stay inside its box.
const RINGS := [
    [Vector4(-1.47,0.680,0.175,0.080),Vector4(-1.19,0.755,0.245,0.090),Vector4(-0.86,0.800,0.260,0.075),
     Vector4(0.64,0.792,0.259,0.070),Vector4(1.10,0.758,0.240,0.077),Vector4(1.47,0.692,0.205,0.082)],
    [Vector4(-1.47,0.726,0.185,0.055),Vector4(-1.20,0.771,0.249,0.065),Vector4(-0.86,0.800,0.260,0.054),
     Vector4(0.64,0.796,0.260,0.050),Vector4(1.10,0.780,0.252,0.060),Vector4(1.47,0.730,0.207,0.065)],
    [Vector4(-1.47,0.750,0.176,0.034),Vector4(-1.22,0.783,0.245,0.045),Vector4(-0.86,0.800,0.260,0.048),
     Vector4(0.64,0.800,0.260,0.042),Vector4(1.10,0.792,0.258,0.042),Vector4(1.47,0.754,0.226,0.048)]
]
static var _shells: Dictionary = {}
static var _arches: Dictionary = {}

static func profile_for_lane(lane_id: int) -> int:
    return posmod(lane_id * 7 + 1, PROFILES.size())

static func mesh_for_profile(profile: int) -> ArrayMesh:
    var selected: int = clampi(profile,0,PROFILES.size()-1)
    if _shells.has(selected):
        return _shells[selected] as ArrayMesh
    var points: Array[PackedVector3Array] = []
    for section: Vector4 in RINGS[selected]:
        var z: float = section.x
        var w: float = section.y
        var y: float = section.z
        var cut: float = section.w
        points.append(PackedVector3Array([
            Vector3(-w+cut,-0.26,z), Vector3(w-cut,-0.26,z),
            Vector3(w,-0.17,z), Vector3(w,y-0.07,z),
            Vector3(w-cut,y,z), Vector3(-w+cut,y,z),
            Vector3(-w,y-0.07,z), Vector3(-w,-0.17,z)]))
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for index in range(1,points.size()):
        var previous: PackedVector3Array = points[index-1]
        var current: PackedVector3Array = points[index]
        for j in range(8):
            var next: int = (j+1)%8
            var average: Vector3 = (previous[j]+previous[next]+current[j]+current[next])*0.25
            var normal := Vector3(average.x,average.y,0.0)
            _triangle(surface,previous[j],previous[next],current[j],normal)
            _triangle(surface,current[j],previous[next],current[next],normal)
    for end in [0,points.size()-1]:
        var section: PackedVector3Array = points[end]
        var normal: Vector3 = Vector3.FORWARD if end == 0 else Vector3.BACK
        for j in range(1,section.size()-1):
            _triangle(surface,section[0],section[j],section[j+1],normal)
    var result: ArrayMesh = surface.commit()
    _shells[selected] = result
    return result

static func wheel_arch(side: int) -> ArrayMesh:
    var direction: int = -1 if side < 0 else 1
    if _arches.has(direction):
        return _arches[direction] as ArrayMesh
    var face := SurfaceTool.new()
    face.begin(Mesh.PRIMITIVE_TRIANGLES)
    var normal := Vector3(float(direction),0,0)
    for i in range(12):
        var from: float = PI*float(i)/12.0
        var to: float = PI*float(i+1)/12.0
        var inner_a := Vector3(0,sin(from)*0.350,cos(from)*0.350)
        var inner_b := Vector3(0,sin(to)*0.350,cos(to)*0.350)
        var outer_a := inner_a*1.105
        var outer_b := inner_b*1.105
        _triangle(face,inner_a,outer_a,inner_b,normal)
        _triangle(face,outer_a,outer_b,inner_b,normal)
    var result: ArrayMesh = face.commit()
    _arches[direction] = result
    return result

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward: Vector3) -> void:
    var plane: Vector3 = (b-a).cross(c-a).normalized()
    var reverse: bool = plane.dot(outward) > 0.0
    var norm: Vector3 = plane if reverse else -plane
    for at: Vector3 in [a,c,b] if reverse else [a,b,c]:
        surface.set_normal(norm)
        surface.add_vertex(at)
