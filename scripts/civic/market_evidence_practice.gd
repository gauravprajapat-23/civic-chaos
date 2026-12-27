class_name CivicMarketEvidencePractice
extends Node3D
## EDU-P03: optional, physically verified report-or-leave comparison. The
## temporary same-model crate occupies a real north sidewalk; the authored
## mango crate remains untouched in its stall storage position. This is a
## training report, NOT an accusation or a simulated municipal service.
signal incident_card_requested(state: Dictionary)
signal feedback_changed(message: String)

const Marker = preload("res://scripts/civic/riverfront_habit_target.gd")
const CrateModel = preload("res://assets/city/market_chowk/market/mango_crate.glb")
const Network = preload("res://scripts/world/city_network_definition.gd")
const SITES: Array[Vector3] = [Vector3(5.0,0.035,-35.6),Vector3(5.0,0.035,-37.8)]
const RECEIPTS: Array[String] = ["market_evidence:verified_north_near","market_evidence:verified_north_far"]
const REASONS: Array[String] = ["market_evidence_verified_comparison_near","market_evidence_verified_comparison_far"]
const CRATE_SIZE := Vector3(0.68,0.21,0.47) # Exact existing MangoCrate physical shape.
const START_POSITION := Vector3(12.3,0.12,-23.0)
const STORED_POSITION := Vector3(15.1,0.035,-25.36)
const STORED_MARK_POSITION := Vector3(15.1,0.12,-24.25)
const PATH_LEFT: float = 4.0
const PATH_RIGHT: float = 6.0
const PRACTICE_CLEARANCE: float = 1.20 # Fictional in-game learning criterion, not regulatory certification.
const MARK_RANGE: float = 1.65
const ATTEMPT_SECONDS: float = 120.0
const VERIFIED_TRUST: int = 5
const MONITOR_SECONDS: float = 0.75

var active: bool = false
var variant: int = -1
var _last_variant: int = -1
var _actor: CivicPlayerController
var _session: CivicGameplaySession
var _city: Node3D
var _ledger: CivicCityMetrics
var _stored: StaticBody3D
var _start_mark: CivicRiverfrontHabitTarget
var _stored_mark: CivicRiverfrontHabitTarget
var _hazard_mark: CivicRiverfrontHabitTarget
var _hazard: StaticBody3D
var _selected: String = ""
var _observed: Dictionary = {}
var _decisions: Dictionary = {}
var _elapsed: float = 0.0
var _monitor: float = 0.0
var _message: String = ""
var _suspended: bool = false

func configure(city: Node3D, actor: CivicPlayerController, session: CivicGameplaySession) -> bool:
    if not is_inside_tree() or not is_instance_valid(city) or not is_instance_valid(actor) or not is_instance_valid(session) or _actor != null:
        return false
    _stored = city.get_node_or_null("Neighborhood/MarketChowkProps/MangoCrate") as StaticBody3D
    if not is_instance_valid(_stored) or not city.has_node("Neighborhood/MarketChowkProps/PavedPlaza") or not city.has_node("Neighborhood/SidewalkX1_1"):
        return false
    _city=city
    _actor=actor
    _session=session
    _ledger=session.metrics
    process_mode=Node.PROCESS_MODE_PAUSABLE
    process_physics_priority=13
    _start_mark=_make_mark("start","Evidence comparison • E / USE",START_POSITION)
    return true

func _make_mark(id: String, title: String, at: Vector3) -> CivicRiverfrontHabitTarget:
    var target := Marker.new() as CivicRiverfrontHabitTarget
    target.name = "Evidence_"+id
    target.position=at
    add_child(target)
    target.configure(id,title,Vector3(0.58,0.42,0.58),1.03)
    var mesh:=MeshInstance3D.new()
    mesh.name="NeutralSampleMark"
    var plate:=BoxMesh.new()
    plate.size=Vector3(0.56,0.025,0.56)
    mesh.mesh=plate
    mesh.position.y=0.025
    var mat:=StandardMaterial3D.new()
    mat.albedo_color=Color(0.24,0.54,0.65)
    mesh.material_override=mat
    target.add_child(mesh)
    target.activated.connect(_on_mark)
    return target

func _on_foot() -> bool:
    return is_instance_valid(_actor) and _actor.is_on_floor() and not is_instance_valid(_actor.city_car) and not is_instance_valid(_actor.ridden_bike)

func _near(target: Node3D) -> bool:
    return _on_foot() and is_instance_valid(target) and target.is_inside_tree() and _actor.global_position.distance_to(target.global_position)<=MARK_RANGE

func _unlocked() -> bool:
    return is_instance_valid(_city) and _session.finished and bool(_city.get("free_roam_unlocked")) and bool(_city.get("_finale_acknowledged"))

func _sample_label(sample: String) -> String:
    # Neutral labels swap with the variant: appearance/letter is not proof.
    var hazard_a: bool = variant==0
    return "A" if (sample=="hazard" and hazard_a) or (sample=="stored" and not hazard_a) else "B"

func _sync_ledger() -> void:
    if _suspended or _ledger==_session.metrics:
        return
    _ledger=_session.metrics
    _retire_all()
    _message="Incomplete evidence comparison restarted after checkpoint; earned receipts retained."

func _on_mark(actor: Node, sample: String) -> void:
    if actor!=_actor or not is_instance_valid(_session) or _suspended:
        return
    _sync_ledger()
    if sample=="start":
        if not _near(_start_mark): return
        if active:
            _retire_all()
            _say("Practice canceled. Temporary training crate removed; no new score.")
            return
        if not _unlocked():
            _say("Finish the civic story to unlock this evidence comparison.")
            return
        _start_attempt()
        return
    if not active or not ["hazard","stored"].has(sample): return
    var target: Node3D = _hazard_mark if sample=="hazard" else _stored_mark
    if not _near(target): return
    if _evidence(sample).is_empty():
        _abort("The physical evidence changed; report nothing until it can be verified.")
        return
    _selected=sample
    incident_card_requested.emit(incident_card_state())

func _start_attempt() -> bool:
    var preferred: int = 0 if not _ledger.processed_events.has(RECEIPTS[0]) else (1 if not _ledger.processed_events.has(RECEIPTS[1]) else (1-_last_variant if _last_variant in [0,1] else 0))
    var selected: int = -1
    for index in [preferred,1-preferred]:
        if _variant_clear(index): selected=index;break
    if selected<0:
        _say("No safe practice site or off-road bypass is clear. Try again later; no crate was placed.")
        return false
    variant=selected
    _last_variant=selected
    _observed={}
    _decisions={}
    _selected=""
    _elapsed=0.0
    _monitor=0.0
    var at:Vector3=SITES[variant]
    _hazard=StaticBody3D.new()
    _hazard.name="TemporaryEvidenceCrate"
    _hazard.collision_layer=1
    _hazard.collision_mask=0
    _hazard.position=at
    var model:=CrateModel.instantiate() as Node3D
    model.name="SameMarketCrateModel"
    _hazard.add_child(model)
    var collider:=CollisionShape3D.new()
    collider.name="CrateBody"
    var shape:=BoxShape3D.new();shape.size=CRATE_SIZE
    collider.shape=shape
    collider.position.y=CRATE_SIZE.y*0.5
    _hazard.add_child(collider)
    add_child(_hazard)
    _hazard_mark=_make_mark("hazard","Sample "+_sample_label("hazard")+" • INSPECT",at+Vector3(0,0.085,0.9))
    _stored_mark=_make_mark("stored","Sample "+_sample_label("stored")+" • INSPECT",STORED_MARK_POSITION)
    active=true
    _start_mark.label.text="Cancel evidence practice • E / USE"
    _say("Inspect both neutral samples: one north sidewalk, one beside the market stall. Compare actual clearance, then choose REPORT or LEAVE. Unfinished practice resets on successful Continue.")
    return true

## Physical authored sidewalk position, real actor path extent, existing road
## margin and grounded bypass are checked before adding any temporary body.
func _variant_clear(index: int) -> bool:
    if index<0 or index>=SITES.size() or not is_instance_valid(_city) or not is_inside_tree(): return false
    var at: Vector3=SITES[index]
    var walkers:=_city.get_node_or_null("DistrictPedestrians")
    if not is_instance_valid(walkers) or absf(at.z)<=float(walkers.get("district_extent"))*1.65*0.5+2.0:
        return false
    var floor:=_ground(at)
    if floor.is_empty() or not (floor["collider"] is StaticBody3D) or str(floor["collider"].name)!="SidewalkX1_1" or absf((floor["position"] as Vector3).y-at.y)>0.08:
        return false
    if not _road_clear(at,0.45) or not _probe_clear(at,Vector3(0.78,0.35,0.57),0.24,false):
        return false
    return _bypass_clear(at,true) and not _stored_evidence().is_empty() and _probe_clear(STORED_MARK_POSITION,Vector3(0.80,1.5,0.80),0.9,true)

func _ground(at: Vector3) -> Dictionary:
    var world_at:Vector3=to_global(at)
    var omit:Array[RID]=[]
    if is_instance_valid(_actor): omit.append(_actor.get_rid())
    if _suspended and is_instance_valid(_hazard): omit.append(_hazard.get_rid())
    var ray:=PhysicsRayQueryParameters3D.create(world_at+Vector3.UP*0.65,world_at+Vector3.DOWN*0.65,1,omit)
    return get_world_3d().direct_space_state.intersect_ray(ray)

func _road_clear(at: Vector3, margin: float) -> bool:
    var point:=Vector2(at.x,at.z)
    for road in Network.roads():
        var pts:PackedVector3Array=road["centerline"]
        for i in range(1,pts.size()):
            var a:=Vector2(pts[i-1].x,pts[i-1].z);var b:=Vector2(pts[i].x,pts[i].z)
            if Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)<float(road["width_m"])*0.5+margin: return false
    return true

func _probe_clear(at: Vector3, size: Vector3, above: float, omit_player: bool) -> bool:
    var shape:=BoxShape3D.new();shape.size=size
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape
    q.transform.origin=to_global(at)+Vector3.UP*above
    q.collision_mask=1|2|4|8|16|32
    var omit:Array[RID]=[]
    if omit_player and is_instance_valid(_actor): omit.append(_actor.get_rid())
    if _suspended and is_instance_valid(_hazard): omit.append(_hazard.get_rid())
    for mark in [_start_mark,_hazard_mark,_stored_mark]:
        if is_instance_valid(mark): omit.append(mark.get_rid())
    q.exclude=omit
    return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _bypass_clear(at: Vector3, validate_road: bool = false) -> bool:
    # Actual safe verge route stays east of the footpath, not in traffic.
    var points: Array[Vector3]=[at+Vector3(0,0,-1.35),at+Vector3(1.65,0,-1.35),at+Vector3(1.65,0,1.35),at+Vector3(0,0,1.35)]
    for segment in range(1,points.size()):
        var a:Vector3=points[segment-1];var b:Vector3=points[segment]
        var steps:int=maxi(1,ceili(a.distance_to(b)/0.25))
        for step in range(steps+1):
            var p:Vector3=a.lerp(b,float(step)/float(steps))
            var floor:=_ground(p)
            if floor.is_empty() or (floor["normal"] as Vector3).y<0.80 or absf((floor["position"] as Vector3).y-p.y)>0.26 or (validate_road and not _road_clear(p,0.45)):
                return false
            var supported:Vector3=to_local(floor["position"])
            if not _probe_clear(supported,Vector3(0.80,1.55,0.80),0.86,true): return false
    return true

## Read real physical same-model crate body, exact authored shape and world
## overlap. Never infer the answer from object color, actor identity or UI.
func _crate_evidence(body: StaticBody3D, expected: Vector3) -> Dictionary:
    if not is_instance_valid(body) or not body.is_inside_tree() or not body.visible or (body.collision_layer&1)==0 or not body.global_position.is_equal_approx(to_global(expected)):
        return {}
    var collider:=body.get_node_or_null("CrateBody") as CollisionShape3D
    if not is_instance_valid(collider) or collider.disabled or not (collider.shape is BoxShape3D) or not (collider.shape as BoxShape3D).size.is_equal_approx(CRATE_SIZE): return {}
    var aabb:AABB=collider.global_transform*AABB(-CRATE_SIZE*0.5,CRATE_SIZE)
    var q:=PhysicsShapeQueryParameters3D.new()
    var probe:=BoxShape3D.new();probe.size=CRATE_SIZE*0.80
    q.shape=probe;q.transform=collider.global_transform;q.collision_mask=1
    var actual:bool=false
    for hit in get_world_3d().direct_space_state.intersect_shape(q,8):
        if hit.get("collider")==body: actual=true
    if not actual: return {}
    return {"left":aabb.position.x,"right":aabb.end.x,"width":aabb.size.x}

func _stored_evidence() -> Dictionary:
    var geometry:=_crate_evidence(_stored,STORED_POSITION)
    if geometry.is_empty() or float(geometry["left"]) <= PATH_RIGHT: return {}
    return {"obstructed":false,"copy":"Same physical crate is in its authored stall storage position, outside the north walking strip. Its appearance alone is not evidence of an obstruction."}

func _hazard_evidence() -> Dictionary:
    if variant<0 or variant>=SITES.size(): return {}
    var geometry:=_crate_evidence(_hazard,SITES[variant])
    if geometry.is_empty(): return {}
    var left:float=maxf(0.0,float(geometry["left"])-PATH_LEFT)
    var right:float=maxf(0.0,PATH_RIGHT-float(geometry["right"]))
    var gap:float=maxf(left,right)
    if float(geometry["left"])<=PATH_LEFT or float(geometry["right"])>=PATH_RIGHT or gap>=PRACTICE_CLEARANCE: return {}
    return {"obstructed":true,"gap":gap,"copy":"Same physical crate occupies the real 2m sidewalk. Widest remaining side gap: %.2fm, below this exercise's 1.20m clear-walking criterion. The walking strip is genuinely narrowed."%gap}

func _evidence(sample: String) -> Dictionary:
    return _hazard_evidence() if sample=="hazard" else (_stored_evidence() if sample=="stored" else {})

func incident_card_state() -> Dictionary:
    if not active or not ["hazard","stored"].has(_selected):
        return {"title":"Evidence practice","phase":"Practice complete or canceled","hint":_message,"can_inspect":false,"can_report":false}
    var evidence:=_evidence(_selected)
    var observed:bool=_observed.has(_selected)
    var both:bool=_observed.size()==2 and not evidence.is_empty() and not _evidence("hazard").is_empty() and not _evidence("stored").is_empty()
    var pending:bool=not _decisions.has(_selected)
    return {"title":"Evidence comparison | Sample "+_sample_label(_selected),"location":"North sidewalk" if _selected=="hazard" else "Market stall",
        "phase":"%d/2 inspected • %d/2 decisions • %ds"%[_observed.size(),_decisions.size(),maxi(0,ceili(ATTEMPT_SECONDS-_elapsed))],
        "evidence":str(evidence.get("copy","Evidence changed")) if observed else "Inspect the physical sample first; compare the object's relation to the walking strip, not its appearance.",
        "hint":_message,"can_inspect":not observed and not evidence.is_empty(),"can_report":both and pending,
        "report_action":"report_verified_obstruction","report_label":"REPORT actual obstruction","alternative_action":"leave_evidence_clear","alternative_label":"LEAVE clear stored item","can_alternative":both and pending}

func perform_incident_action(actor: Node, action: String) -> bool:
    if not active or _suspended or actor!=_actor or not ["hazard","stored"].has(_selected) or _elapsed>=ATTEMPT_SECONDS: return false
    var mark:Node3D=_hazard_mark if _selected=="hazard" else _stored_mark
    if not _near(mark): return false
    var evidence:=_evidence(_selected)
    if evidence.is_empty():
        _abort("Evidence changed; no report can be justified now.")
        return false
    if action=="inspect":
        if _observed.has(_selected): return false
        _observed[_selected]=true
        _say("Inspection recorded. Compare BOTH samples before choosing REPORT or LEAVE." if _observed.size()<2 else "Both physical observations recorded. Choose based on actual clear walking space.")
        return true
    if not ["report_verified_obstruction","leave_evidence_clear"].has(action) or _observed.size()!=2 or _decisions.has(_selected): return false
    if _hazard_evidence().is_empty() or _stored_evidence().is_empty():
        _abort("One of the two observed samples changed. No training report is accepted.")
        return false
    var should_report:bool=bool(evidence["obstructed"])
    var reported:bool=action=="report_verified_obstruction"
    if reported!=should_report:
        _say("This stored crate is clear of the measured walking strip. Do not report based on appearance; LEAVE it." if reported else "The crate physically narrows the sidewalk. Review the measured clearance; REPORT the verified issue, not the item owner.")
        return false
    _decisions[_selected]=action
    if _decisions.size()<2:
        _say("Correct evidence decision. Inspect and decide on the other physical sample too.")
        return true
    return _complete()

func _complete() -> bool:
    if not active or _decisions.get("hazard")!="report_verified_obstruction" or _decisions.get("stored")!="leave_evidence_clear" or _hazard_evidence().is_empty() or _stored_evidence().is_empty(): return false
    var id:String=RECEIPTS[variant]
    var already:bool=_ledger.processed_events.has(id)
    if not already and not _ledger.apply_outcome(id,maxi(_session.tick,_ledger.last_tick),{"trust":VERIFIED_TRUST},REASONS[variant]):
        _abort("Verified comparison receipt could not be recorded.")
        return false
    _retire_all()
    _say("Evidence comparison complete! Report only verified obstruction, leave safe stored item. %s Temporary TRAINING crate retired; no municipal service or repair is simulated."%("Practice replay; receipt already saved." if already else "+%d Trust."%VERIFIED_TRUST))
    return true

func _physics_process(delta: float) -> void:
    if not is_instance_valid(_session) or _suspended or delta<=0.0: return
    _sync_ledger()
    if not active: return
    _elapsed+=minf(delta,0.25)
    if _elapsed>=ATTEMPT_SECONDS:
        _abort("Evidence practice expired; no new reward.")
        return
    if is_instance_valid(_actor.city_car) or is_instance_valid(_actor.ridden_bike):
        _abort("Evidence practice is on foot. Park and start again.")
        return
    _monitor+=delta
    if _monitor>=MONITOR_SECONDS:
        _monitor=0.0
        if not _bypass_clear(SITES[variant]) or _hazard_evidence().is_empty() or _stored_evidence().is_empty():
            _abort("Physical evidence or the safe off-road bypass changed. Practice canceled before leaving a blocked route.")

func _retire_node(node: Node3D) -> void:
    if not is_instance_valid(node): return
    if node is CollisionObject3D:
        node.collision_layer=0;node.collision_mask=0
    node.visible=false
    if node.get_parent()!=null: node.get_parent().remove_child(node)
    node.queue_free()

func _retire_all() -> void:
    for node in [_hazard,_hazard_mark,_stored_mark]: _retire_node(node)
    _hazard=null;_hazard_mark=null;_stored_mark=null
    active=false;_suspended=false;variant=-1;_selected="";_observed.clear();_decisions.clear();_elapsed=0.0;_monitor=0.0
    if is_instance_valid(_start_mark): _start_mark.label.text="Evidence comparison • E / USE"

func _abort(message:String) -> void:
    _retire_all()
    _say(message+" Temporary training crate removed. Use start marker to retry.")

## Existing checkpoint transaction may need the formerly blocked valid
## player/vehicle destination. Suspend only temporary training evidence;
## do not discard the prior attempt until the Main restore actually commits.
func suspend_for_checkpoint() -> Dictionary:
    if not active or _suspended or not is_instance_valid(_hazard) or not is_instance_valid(_hazard_mark): return {}
    var token:Dictionary={"body":_hazard,"marker":_hazard_mark,"ledger":JSON.stringify(_ledger.snapshot(),"",true),"variant":variant}
    _suspended=true
    _hazard.collision_layer=0;_hazard.hide();remove_child(_hazard)
    _hazard_mark.collision_layer=0;_hazard_mark.hide();remove_child(_hazard_mark)
    return token

func finish_checkpoint(token: Dictionary, loaded: bool) -> void:
    if token.is_empty():
        if loaded: _sync_ledger()
        return
    if not _suspended or token.get("body")!=_hazard or token.get("marker")!=_hazard_mark or int(token.get("variant",-1))!=variant:
        _abort("Training restore token changed; incomplete evidence reset.")
        return
    _ledger=_session.metrics
    if loaded:
        _retire_all()
        _message="Incomplete evidence comparison canceled on successful Continue; earned receipts retained."
        return
    # Reattach exact prior node identities and observation/choice/timer
    # state only after the failed transaction has restored the old ledger
    # and geometry. If its recovery was itself unsafe, never force a crate.
    if JSON.stringify(_ledger.snapshot(),"",true)!=str(token["ledger"]) or not _variant_clear(variant):
        _abort("Checkpoint was rejected and the prior training placement is no longer safe.")
        return
    add_child(_hazard);_hazard.collision_layer=1;_hazard.show();_hazard.force_update_transform()
    add_child(_hazard_mark);_hazard_mark.collision_layer=16;_hazard_mark.show();_hazard_mark.force_update_transform()
    _suspended=false

## Active voluntary practice has a real physical target for the existing
## navigator; explicitly accepted city dispatch retains higher priority.
func guidance_state() -> Dictionary:
    if not active or _suspended: return {}
    var sample:String=""
    for key in ["stored","hazard"]:
        if not _observed.has(key):
            sample=key
            break
    var inspecting:bool=not sample.is_empty()
    if sample.is_empty():
        for key in ["stored","hazard"]:
            if not _decisions.has(key):
                sample=key
                break
    if sample.is_empty(): return {}
    var mark:Node3D=_stored_mark if sample=="stored" else _hazard_mark
    if not is_instance_valid(mark) or not mark.is_inside_tree(): return {}
    return {"title":"Civic practice | Evidence comparison","objective":"%s Sample %s | %ds left"%["Inspect" if inspecting else "Decide for",_sample_label(sample),maxi(0,ceili(ATTEMPT_SECONDS-_elapsed))],
        "speaker":"Market mentor","dialogue":"Use the real marked sample and compare walking clearance. %s"%_message,
        "target":mark.global_position,"has_target":true,"recovery_available":false}

func local_feedback() -> String:
    if not is_instance_valid(_actor) or is_instance_valid(_actor.city_car) or is_instance_valid(_actor.ridden_bike): return ""
    var local:=to_local(_actor.global_position)
    if active:
        if local.distance_to(STORED_MARK_POSITION)>12.0 and local.distance_to(SITES[variant])>10.0 and local.distance_to(START_POSITION)>10.0: return ""
        return "EVIDENCE | %d/2 inspected • %d/2 decisions • %ds. %s"%[_observed.size(),_decisions.size(),maxi(0,ceili(ATTEMPT_SECONDS-_elapsed)),_message]
    if not _unlocked() or local.distance_to(START_POSITION)>7.0: return ""
    var earned:int=int(_ledger.processed_events.has(RECEIPTS[0]))+int(_ledger.processed_events.has(RECEIPTS[1]))
    return "EVIDENCE PRACTICE | %d/2 variants verified. %s"%[earned,_message if not _message.is_empty() else "Use the marked practice point after completing the story."]

func _say(message: String) -> void:
    _message=message
    feedback_changed.emit("EVIDENCE PRACTICE | "+message)
