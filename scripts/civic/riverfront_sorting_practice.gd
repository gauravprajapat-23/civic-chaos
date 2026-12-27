class_name CivicRiverfrontSortingPractice
extends Node3D
## EDU-P04 extends the original can exercise, never replaces it or adds
## a new permanent bin. The local fictional classification is explicit:
## clean empty drinks bottles -> Cans & Bottles; food-soiled wrapper ->
## General Waste. This is not a claim about every municipal facility.
signal feedback_changed(message:String)

const Target=preload("res://scripts/civic/riverfront_habit_target.gd")
const ORIGINAL_CAN:String="riverfront_habits:recycled_can"
const RECEIPT:String="riverfront_sorting:separated_clean_bottle_food_wrapper"
const REASON:String="riverfront_sorting_verified_material_condition"
const START_OFFSET:=Vector3(0,0,-1.9)
const SAMPLE_OFFSETS:Dictionary={"bottle":Vector3(-2.0,0,1.7),"wrapper":Vector3(0,0,1.7)}
const BIN_OFFSETS:Dictionary={"recycle":Vector3(1.8,0,.2),"rubbish":Vector3(3.5,0,.2)}
const MATERIALS:Dictionary={
    "bottle":{"condition":"Empty clean drinks bottle; check for liquid or food residue. This sample is empty and clean.","bin":"recycle","hint":"Use the existing Cans & Bottles bin."},
    "wrapper":{"condition":"Food-soiled wrapper; the brown food residue is visible. It is not a clean drinks container.","bin":"rubbish","hint":"Use the existing General Waste bin; don't contaminate Cans & Bottles."}}
const ITEM_NAMES:Dictionary={"bottle":"Clean empty bottle","wrapper":"Food-soiled wrapper"}
const MAX_REACH:float=1.65
const ATTEMPT_LIMIT:float=90.0
const PARK_RANGE:float=12.0
const MONITOR:float=0.75

var active:bool=false
var _actor:CivicPlayerController
var _session:CivicGameplaySession
var _ledger:CivicCityMetrics
var _park:Node3D
var _bins:Dictionary={}
var _start:CivicRiverfrontHabitTarget
var _samples:Dictionary={}
var _visuals:Dictionary={}
var _inspected:Dictionary={}
var _sorted:Dictionary={}
var _carrying:String=""
var _carried_visual:Node3D
var _elapsed:float=0
var _monitor:float=0
var _message:String=""

func configure(actor:CivicPlayerController,session:CivicGameplaySession,park:Node3D,bins:Dictionary)->bool:
    if not is_inside_tree() or _actor!=null or not is_instance_valid(actor) or not is_instance_valid(session) or not is_instance_valid(park): return false
    for id in BIN_OFFSETS:
        var target:=bins.get(id) as CivicRiverfrontHabitTarget
        if not is_instance_valid(target) or target.action!=id or target.get_parent()!=park or not target.position.is_equal_approx(BIN_OFFSETS[id]): return false
    _actor=actor;_session=session;_ledger=session.metrics;_park=park;_bins=bins.duplicate()
    process_mode=Node.PROCESS_MODE_PAUSABLE
    process_physics_priority=14
    _start=_make_target("start","MATERIAL SORTING • E / USE",START_OFFSET,Vector3(.60,.42,.60),.87)
    var plate:=BoxMesh.new();plate.size=Vector3(.56,.025,.56)
    _mesh(_start,plate,Vector3(0,.025,0),Color("#287f69"))
    _start.set_available(false)
    return true

func _original_done()->bool:
    return _ledger!=null and _ledger.processed_events.has(ORIGINAL_CAN)

func _on_foot()->bool:
    return is_instance_valid(_actor) and _actor.is_on_floor() and not is_instance_valid(_actor.city_car) and not is_instance_valid(_actor.ridden_bike)

func _near(target:Node3D)->bool:
    return _on_foot() and is_instance_valid(target) and target.is_inside_tree() and target.visible and _actor.global_position.distance_to(target.global_position)<=MAX_REACH

func _make_target(id:String,title:String,offset:Vector3,extent:Vector3,label_y:float)->CivicRiverfrontHabitTarget:
    var target:=Target.new() as CivicRiverfrontHabitTarget
    target.name="Sorting_"+id
    target.position=offset
    _park.add_child(target)
    target.configure(id,title,extent,label_y)
    target.activated.connect(_on_sample)
    return target

func _mesh(parent:Node3D,shape:Mesh,at:Vector3,color:Color)->MeshInstance3D:
    var m:=MeshInstance3D.new();m.mesh=shape;m.position=at
    var paint:=StandardMaterial3D.new();paint.albedo_color=color;paint.roughness=.7
    m.material_override=paint
    parent.add_child(m)
    return m

func _build_visual(id:String,target:Node3D)->Node3D:
    var visual:=Node3D.new();visual.name="MaterialObject_"+id;target.add_child(visual)
    if id=="bottle":
        var body:=CylinderMesh.new();body.top_radius=.095;body.bottom_radius=.095;body.height=.29;body.radial_segments=12
        var shell:=_mesh(visual,body,Vector3(0,.12,0),Color("#75baca"));shell.rotation.z=PI*.5
        var neck:=CylinderMesh.new();neck.top_radius=.047;neck.bottom_radius=.065;neck.height=.085
        var n:=_mesh(visual,neck,Vector3(.18,.12,0),Color("#ccebf2"));n.rotation.z=PI*.5
        var cap:=CylinderMesh.new();cap.top_radius=.051;cap.bottom_radius=.051;cap.height=.037
        var c:=_mesh(visual,cap,Vector3(.224,.12,0),Color("#f2f2e6"));c.rotation.z=PI*.5
        var label:=BoxMesh.new();label.size=Vector3(.13,.008,.17)
        _mesh(visual,label,Vector3(0,.215,0),Color("#eff8ee"))
    else:
        var packet:=BoxMesh.new();packet.size=Vector3(.31,.035,.22)
        _mesh(visual,packet,Vector3(0,.036,0),Color("#d8c696"))
        var stain:=BoxMesh.new();stain.size=Vector3(.17,.009,.13)
        var residue:=_mesh(visual,stain,Vector3(.04,.059,.015),Color("#8f4c27"));residue.rotation.y=.18
        var fold:=BoxMesh.new();fold.size=Vector3(.10,.018,.22)
        var edge:=_mesh(visual,fold,Vector3(-.10,.062,0),Color("#f2e5bc"));edge.rotation.z=.21
    return visual

func _sync_ledger()->void:
    if _session.metrics==_ledger: return
    _ledger=_session.metrics
    _retire("Incomplete sorting practice restarted after checkpoint; earned receipts retained.")

func _on_sample(actor:Node,id:String)->void:
    if actor!=_actor or not is_instance_valid(_session): return
    _sync_ledger()
    if id=="start":
        if not _near(_start) or not _original_done(): return
        if active:
            _retire("Practice canceled. Unsaved items reset, no new reward.")
        else:
            _begin()
        return
    if not active or not MATERIALS.has(id) or _sorted.has(id) or not _near(_samples.get(id)): return
    if not _routes_clear():
        _retire("The actual park route is blocked. Practice reset without reward.");return
    if _carrying!="":
        _say("You already carry "+ITEM_NAMES[_carrying]+". Use a bin before picking up another sample.")
        return
    if not _inspected.has(id):
        _inspected[id]=true
        (_samples[id] as CivicRiverfrontHabitTarget).label.text="PICK UP | "+str(ITEM_NAMES[id])
        _say(str(MATERIALS[id]["condition"])+" Use the sample again to pick it up and sort by condition.")
        return
    var visual:=_visuals.get(id) as Node3D
    if not is_instance_valid(visual) or visual.get_parent()!=_samples[id]: 
        _retire("Sample missing; practice reset without reward.");return
    _carrying=id
    _carried_visual=visual
    # Same visible scene-model identity from pickup to actual avatar. No
    # authored collision mask or world geometry is changed by the carried item.
    visual.reparent(_actor.visual,false)
    visual.position=Vector3(.43,1.12,-.20);visual.rotation=Vector3.ZERO
    (_samples[id] as CivicRiverfrontHabitTarget).set_available(false)
    _say("Carrying "+ITEM_NAMES[id]+". Choose between Cans & Bottles and General Waste based on material and condition.")

func _begin()->void:
    if not _original_done() or not _routes_clear():
        _say("The practice floor or route is blocked. Try again once the actual park is clear.");return
    _elapsed=0;_monitor=0;_inspected={};_sorted={};_carrying=""
    for id in ["bottle","wrapper"]:
        var sample:=_make_target(id,"CHECK "+("SAMPLE A" if id=="bottle" else "SAMPLE B"),SAMPLE_OFFSETS[id],Vector3(.52,.32,.52),.75)
        _samples[id]=sample
        _visuals[id]=_build_visual(id,sample)
    active=true
    refresh_bin_labels()
    _start.label.text="CANCEL SORTING • E / USE"
    _say("Inspect both materials. Pick up one, physically carry it to a bin, then do the other. Local labels: Cans & Bottles / General Waste.")

func refresh_bin_labels()->void:
    if not active: return
    (_bins["recycle"] as CivicRiverfrontHabitTarget).label.text="CANS & BOTTLES"
    (_bins["rubbish"] as CivicRiverfrontHabitTarget).label.text="GENERAL WASTE"

## Called from the existing authored bin signals. True means this active
## extension consumed the interaction, not that a new score was awarded.
func use_bin(actor:Node,id:String)->bool:
    if not active: return false
    if actor!=_actor or not _bins.has(id) or not _near(_bins[id]): return true
    if not _routes_clear():
        _retire("The actual park route is blocked. Practice reset without reward.");return true
    if _carrying=="":
        _say("Inspect a sample and pick it up before using a bin.")
        return true
    if not is_instance_valid(_carried_visual) or _carried_visual!=_visuals.get(_carrying) or _carried_visual.get_parent()!=_actor.visual or not _inspected.has(_carrying):
        _retire("Carry evidence was lost; practice reset without reward.")
        return true
    if id!=MATERIALS[_carrying]["bin"]:
        _say("Wrong bin: "+str(MATERIALS[_carrying]["condition"])+" "+str(MATERIALS[_carrying]["hint"])+" Item retained; retry without contamination.")
        return true
    var just_sorted:String=_carrying
    _sorted[just_sorted]=id
    _carrying=""
    _carried_visual.hide();_carried_visual.queue_free();_carried_visual=null
    _visuals.erase(just_sorted)
    if _sorted.size()==2:
        var already:bool=_ledger.processed_events.has(RECEIPT)
        if not already and not _ledger.apply_outcome(RECEIPT,maxi(_session.tick,_ledger.last_tick),{"trust":4,"cooperation":4},REASON):
            _retire("Receipt could not be recorded. Practice reset.");return true
        _retire("Both materials sorted correctly! "+("Replay: score already recorded." if already else "+4 Trust, +4 Cooperation.")+" No municipal processing is simulated.")
    else:
        _say(ITEM_NAMES[just_sorted]+" sorted correctly. Inspect and carry the remaining sample; no partial receipt.")
    return true

func _safe_point(at:Vector3)->bool:
    var query:=PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at+Vector3.DOWN*.7,1,[_actor.get_rid()])
    var hit:=get_world_3d().direct_space_state.intersect_ray(query)
    if hit.is_empty() or not (hit["collider"] is StaticBody3D) or (hit["normal"] as Vector3).y<.8 or absf((hit["position"] as Vector3).y-at.y)>.24: return false
    var floor:=hit["collider"] as StaticBody3D
    if not ["GardenNorthWalk","ParkActivityFloor","DestinationWalk_1_4","OpenLawn"].has(str(floor.name)): return false
    var probe:=BoxShape3D.new();probe.size=Vector3(.8,1.5,.8)
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=probe;q.transform.origin=(hit["position"] as Vector3)+Vector3.UP*.84;q.collision_mask=1|2|4|8|32;q.exclude=[_actor.get_rid()]
    return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _routes_clear()->bool:
    if not is_inside_tree() or not is_instance_valid(_park) or not _park.global_position.is_equal_approx(Vector3(-22,.12,173)): return false
    if not _safe_point(_park.to_global(START_OFFSET)): return false
    for id in BIN_OFFSETS:
        var bin:=_bins.get(id) as CivicRiverfrontHabitTarget
        if not is_instance_valid(bin) or not bin.visible or bin.collision_layer!=16 or not bin.position.is_equal_approx(BIN_OFFSETS[id]): return false
        var approach:Vector3=bin.global_position+Vector3(0,0,1.3)
        for sample in SAMPLE_OFFSETS:
            var from:Vector3=_park.to_global(SAMPLE_OFFSETS[sample])
            var steps:int=maxi(1,ceili(from.distance_to(approach)/.25))
            for step in range(steps+1):
                if not _safe_point(from.lerp(approach,float(step)/float(steps))): return false
    return true

func _physics_process(delta:float)->void:
    if not is_instance_valid(_session) or not is_instance_valid(_actor): return
    _sync_ledger()
    if is_instance_valid(_start) and _start.visible!=_original_done(): _start.set_available(_original_done())
    if not active: return
    _elapsed+=minf(delta,.25)
    if _elapsed>=ATTEMPT_LIMIT:
        _retire("Sorting practice expired; incomplete materials reset without reward.");return
    if is_instance_valid(_actor.city_car) or is_instance_valid(_actor.ridden_bike) or _actor.global_position.distance_to(_park.global_position)>PARK_RANGE:
        _retire("Stay on foot in the park. Sorting practice reset without reward.");return
    _monitor+=delta
    if _monitor>=MONITOR:
        _monitor=0
        if not _routes_clear():
            _retire("The real walking route is blocked. Practice safely reset; retry when clear.")

func _retire(message:String)->void:
    for item in _samples.values():
        if is_instance_valid(item):
            item.collision_layer=0
            item.hide()
            if item.get_parent()!=null: item.get_parent().remove_child(item)
            item.queue_free()
    if is_instance_valid(_carried_visual):
        _carried_visual.hide()
        _carried_visual.queue_free()
    _samples.clear();_visuals.clear();_inspected.clear();_sorted.clear();_carrying="";_carried_visual=null;active=false;_elapsed=0;_monitor=0
    if is_instance_valid(_start): _start.label.text="MATERIAL SORTING • E / USE"
    if is_instance_valid(_bins.get("recycle")): (_bins["recycle"] as CivicRiverfrontHabitTarget).label.text="CAN RECYCLED" if _original_done() else "CANS & BOTTLES"
    _say(message)

func checkpoint_token()->Dictionary:
    return {"active":active,"ledger":JSON.stringify(_ledger.snapshot(),"",true)} if active else {}

func finish_checkpoint(token:Dictionary,loaded:bool)->void:
    _ledger=_session.metrics
    if loaded:
        if active: _retire("Incomplete sorting reset on successful Continue; earned receipts retained.")
        if is_instance_valid(_start): _start.set_available(_original_done())
    elif not token.is_empty() and (not active or not _original_done() or JSON.stringify(_ledger.snapshot(),"",true)!=str(token.get("ledger","")) or not _routes_clear()):
        _retire("Rejected checkpoint left uncertain sorting placement; incomplete practice reset safely.")

func local_feedback()->String:
    if not is_instance_valid(_actor) or not _original_done() or not _on_foot() or _actor.global_position.distance_to(_park.global_position)>8.0: return ""
    if active: return "SORT MATERIALS | %d/2 • %ds. %s"%[_sorted.size(),maxi(0,ceili(ATTEMPT_LIMIT-_elapsed)),_message]
    return "SORT MATERIALS | "+(_message if not _message.is_empty() else "Use the marked second practice point after the original can.")

func guidance_state()->Dictionary:
    if not active or not _on_foot(): return {}
    var mark:Node3D=null
    var instruction:String=""
    if _carrying!="":
        # Show both existing choices in the scene; route to the bin area
        # without choosing the answer for the learner.
        mark=_bins["recycle"]
        instruction="Carry "+ITEM_NAMES[_carrying]+" to the bin area; choose condition"
    else:
        for id in ["bottle","wrapper"]:
            if not _sorted.has(id):
                mark=_samples.get(id);instruction=("Pick up " if _inspected.has(id) else "Inspect ")+"remaining sample";break
    if not is_instance_valid(mark): return {}
    var target:Vector3=mark.global_position
    if _carrying!="": target=(_bins["recycle"] as Node3D).global_position.lerp((_bins["rubbish"] as Node3D).global_position,.5)+Vector3(0,0,1.3)
    return {"title":"Civic practice | Material sorting","objective":"%s | %ds"%[instruction,maxi(0,ceili(ATTEMPT_LIMIT-_elapsed))],"speaker":"Park mentor","dialogue":_message,"has_target":true,"target":target,"recovery_available":false}

func _say(message:String)->void:
    _message=message
    feedback_changed.emit("Riverfront sorting | "+message)
