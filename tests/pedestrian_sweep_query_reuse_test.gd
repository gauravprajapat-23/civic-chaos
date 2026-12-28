extends SceneTree
## Independent exact legacy predicate, same actual physics snapshot and
## synthetic local obstacle fixture. No body removal or sample reduction.
const MainScene=preload("res://scenes/core/main.tscn")
var checks: int=0
var failures: int=0
func _initialize() -> void:
    call_deferred("_run")
func check(ok:bool,label:String) -> void:
    checks+=1
    if not ok:
        failures+=1
        push_error(label)
func frames(n:int) -> void:
    for i in range(n): await physics_frame
func obstacle(parent:Node3D,at:Vector3,size:Vector3,layer:int,label:String) -> void:
    var body:=StaticBody3D.new()
    body.name=label
    body.collision_layer=layer
    body.collision_mask=0
    body.position=at
    var shape:=CollisionShape3D.new()
    shape.name="CollisionShape3D"
    var box:=BoxShape3D.new()
    box.size=size
    shape.shape=box
    body.add_child(shape)
    parent.add_child(body)
func reference_sweep(manager: Node3D, index: int, from_position: Vector3, to_position: Vector3, wraps: bool = false) -> bool:
    var walker: AnimatableBody3D = manager._walkers[index]["root"] as AnimatableBody3D
    var collider: CollisionShape3D = walker.get_node("BodyCollision") as CollisionShape3D
    if collider.shape == null:
        return true
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = collider.shape
    query.collision_mask = 1 | 4 | 32 # Solid city/vehicles/parked bikes; people use personal-space rules.
    query.exclude = [walker.get_rid()]
    query.margin = 0.015
    var distance: float = (to_position - from_position).length()
    var samples: int = 1 if wraps else maxi(1, int(ceil(distance / 0.2)))
    for sample in range(1, samples + 1):
        var fraction: float = float(sample) / float(samples)
        var trial: Vector3 = to_position if wraps else from_position.lerp(to_position, fraction)
        query.transform = Transform3D(
            walker.global_transform.basis,
            manager.to_global(trial) + Vector3.UP * collider.position.y
        )
        var contacts: Array[Dictionary] = manager.get_world_3d().direct_space_state.intersect_shape(query, 16)
        for hit in contacts:
            var obstacle := hit.get("collider") as CollisionObject3D
            if obstacle == null:
                continue
            if (obstacle.collision_layer & (4 | 32)) != 0:
                return true # Solid vehicle or parked motorcycle.
            # Roads, terrain and sidewalks are floor surfaces, not obstacles.
            # A capsule grazing their top surface must not freeze the NPC.
            var obstacle_shape := obstacle.get_node_or_null("CollisionShape3D") as CollisionShape3D
            if obstacle_shape != null and obstacle_shape.shape is BoxShape3D:
                var box: BoxShape3D = obstacle_shape.shape as BoxShape3D
                var floor_top: float = obstacle_shape.global_position.y + box.size.y * 0.5
                if floor_top <= manager.to_global(trial).y + 0.04:
                    continue
            return true
    return false

func _run() -> void:
    var observe: bool="--observe-baseline" in OS.get_cmdline_user_args()
    var benchmark: bool="--benchmark-sweep" in OS.get_cmdline_user_args()
    var main:=MainScene.instantiate() as Node3D
    root.add_child(main)
    await frames(12)
    var manager:=main.get_node("DistrictPedestrians") as Node3D
    manager.set_physics_process(false)
    check(manager._walkers.size()==8,"actual default city all eight authoritative walkers")
    var stage:=Node3D.new()
    stage.name="SweepProbeOnly"
    main.add_child(stage)
    obstacle(stage,Vector3(505,-.25,506),Vector3(20,.5,20),1,"Floor")
    var layers: Array[int]=[1,4,32,16,8]
    for i in range(layers.size()):
        obstacle(stage,Vector3(503,.75,500+i*3),Vector3(1.0,1.5,1.0),layers[i],"Layer%d"%layers[i])
    # Actual second walker receives a different test-only capsule, making
    # it impossible for a stale query to pass merely because sizes match.
    var changed: CollisionShape3D=manager._walkers[1]["root"].get_node("BodyCollision")
    var original_shape: Shape3D=changed.shape
    var variant:=CapsuleShape3D.new()
    variant.radius=.43
    variant.height=1.90
    changed.shape=variant
    await frames(4)
    var cases: Array[Dictionary]=[]
    for i in range(manager._walkers.size()):
        var body: AnimatableBody3D=manager._walkers[i]["root"]
        var p:Vector3=body.position
        cases.append({"i":i,"a":p,"b":p,"wrap":false})
        cases.append({"i":i,"a":p,"b":p+Vector3(.021,0,.015),"wrap":false})
        cases.append({"i":i,"a":p,"b":p+Vector3(.8,0,-.4),"wrap":false})
        cases.append({"i":i,"a":p+Vector3(-.4,0,0),"b":p,"wrap":true})
        for j in range(layers.size()):
            var a:=manager.to_local(Vector3(501,.1,500+j*3))
            var b:=manager.to_local(Vector3(504.5,.1,500+j*3))
            cases.append({"i":i,"a":a,"b":b,"wrap":false,"expected":layers[j] in [1,4,32]})
            cases.append({"i":i,"a":a,"b":b,"wrap":true,"expected":false})
        cases.append({"i":i,"a":manager.to_local(Vector3(503,.1,500)),"b":manager.to_local(Vector3(503,.1,500)),"wrap":false,"expected":true})
        cases.append({"i":i,"a":manager.to_local(Vector3(501,.1,500)),"b":manager.to_local(Vector3(501,.1,500)),"wrap":false,"expected":false})
    var reusable: PhysicsShapeQueryParameters3D
    if not observe:
        reusable=manager.get("_sweep_query") as PhysicsShapeQueryParameters3D
        check(reusable!=null,"one actual manager-owned query exists")
    var accepted: int=0
    var blocked: int=0
    # Alternate every kind and every walker in both directions, checking
    # exact current shape, self-exclusion and all policy for each query.
    for sweep_pass in range(3):
        for slot in range(cases.size()):
            var row: Dictionary=cases[slot if sweep_pass%2==0 else cases.size()-1-slot]
            var i: int=row["i"]
            var a: Vector3=row["a"]
            var b: Vector3=row["b"]
            var wraps: bool=row["wrap"]
            var before: bool=reference_sweep(manager,i,a,b,wraps)
            var after: bool=manager._swept_path_blocked(i,a,b,wraps)
            check(before==after,"exact legacy physical sweep parity")
            if row.has("expected"):
                check(after==row["expected"],"actual collision layer/zero/wrap outcome")
            if after: blocked+=1
            else: accepted+=1
            if not observe and reusable!=null:
                var walker: AnimatableBody3D=manager._walkers[i]["root"]
                var shape: CollisionShape3D=walker.get_node("BodyCollision")
                check(manager.get("_sweep_query")==reusable and reusable.shape==shape.shape and reusable.exclude==[walker.get_rid()] and reusable.collision_mask==37 and is_equal_approx(reusable.margin,.015),"query identity and per-call shape, RID, mask, margin")
    check(blocked>0 and accepted>0,"mixed real blocked and clear cases")
    changed.shape=null
    check(reference_sweep(manager,1,Vector3.ZERO,Vector3.ZERO)==true and manager._swept_path_blocked(1,Vector3.ZERO,Vector3.ZERO)==true,"missing collider fails closed even after prior shared query")
    changed.shape=original_shape
    var ref_after:bool=reference_sweep(manager,1,cases[0]["a"],cases[0]["b"],false)
    check(manager._swept_path_blocked(1,cases[0]["a"],cases[0]["b"])==ref_after,"restored collider fresh query parity")
    if not observe and reusable!=null:
        check(reusable.shape==original_shape,"restored actual shape overwrites prior cached container state")
    print("CIVIC_SWEEP_CENSUS ",JSON.stringify({"walkers":8,"cases_per_pass":cases.size(),"evaluations":3*cases.size(),"blocked":blocked,"clear":accepted}))
    if benchmark:
        # Identical snapshot and actual method. Five batches across the
        # same varied geometry; report method wall time, never FPS.
        var measurements: Array[int]=[]
        var tally: int=0
        for j in range(5):
            var start:=Time.get_ticks_usec()
            for repeat in range(8):
                for row in cases:
                    tally+=int(manager._swept_path_blocked(row["i"],row["a"],row["b"],row["wrap"]))
            measurements.append(Time.get_ticks_usec()-start)
        print("CIVIC_SWEEP_TIMING ",JSON.stringify({"calls_per_batch":cases.size()*8,"wall_us":measurements,"checksum":tally}))
    var audio:=main.get_node_or_null("CivicAudio")
    if audio!=null: check(await audio.drain_owned_audio(),"scene-owned audio drains")
    main.free()
    if failures==0:
        if observe: print("CIVIC_SWEEP_BASELINE_OBSERVATION checks=%d failures=0"%checks)
        else: print("CIVIC_CHAOS_PEDESTRIAN_SWEEP_QUERY_REUSE_PASS checks=%d failures=0"%checks)
    else: print("CIVIC_SWEEP_PARITY_FAIL checks=%d failures=%d"%[checks,failures])
    quit(0 if failures==0 else 1)
