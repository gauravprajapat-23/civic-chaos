class_name CivicStationMallQueuePractice
extends Node3D
## EDU-P05: optional extension of the existing one-customer queue exercise.
## Visible training shoppers occupy real positions, join, move and exit in
## measured order. This is a fictional practice, not a live mall service.
signal feedback_changed(message:String)
const Target=preload("res://scripts/civic/riverfront_habit_target.gd")
const Art=preload("res://scripts/rendering/low_poly_character.gd")
const ORIGINAL_QUEUE:String="riverfront_habits:waited_turn"
const RECEIPT:String="station_mall_queue:rejoined_tail_after_interruption"
const REASON:String="station_mall_fair_queue_rejoined_visible_tail"
const PLAYER:String="player"
const CUSTOMERS:Array[String]=["a","b","c"]
const START:=Vector3(28.05,.12,176.0)
const SIDE:=Vector3(28.05,.12,177.5)
const ENTRY:=Vector3(28.05,.045,181.0)
const EXIT_FRONT:=Vector3(28.05,.045,174.5)
const EXIT_END:=Vector3(28.05,.045,181.0)
const LANE_X:float=26.1
const FRONT_Z:float=174.5
const SPACING:float=1.5
const STAND_REACH:float=.85
const ACTOR_SPEED:float=2.10
const SERVICE_SECONDS:float=1.40
const ATTEMPT_SECONDS:float=105.0
const AREA_RADIUS:float=11.0
const MONITOR:float=.75
enum Phase {IDLE,JOIN_INITIAL,ARRIVING,STEP_ASIDE,LEFT,REJOIN,SERVING,YOUR_TURN}
var phase:Phase=Phase.IDLE
var active:bool=false
var _actor:CivicPlayerController
var _session:CivicGameplaySession
var _ledger:CivicCityMetrics
var _mall:Node3D
var _join:CivicRiverfrontHabitTarget
var _desk:CivicRiverfrontHabitTarget
var _start:CivicRiverfrontHabitTarget
var _mark:CivicRiverfrontHabitTarget
var _side:CivicRiverfrontHabitTarget
var _actors:Dictionary={}
var order:Array[String]=[]
var served:Array[String]=[]
var _arrival_step:int=0
var _service_step:int=0
var _dwell:float=0
var _initial_join:bool=false
var _witnessed_arrival:bool=false
var _side_used:bool=false
var _rejoined:bool=false
var _allowed_back_z:float=0
var _displayed_index:int=2
var _elapsed:float=0
var _monitor:float=0
var _message:String=""
var _suspended:bool=false

func configure(actor:CivicPlayerController,session:CivicGameplaySession,mall:Node3D,join:CivicRiverfrontHabitTarget,desk:CivicRiverfrontHabitTarget)->bool:
    if not is_inside_tree() or _actor!=null or not is_instance_valid(actor) or not is_instance_valid(session) or not is_instance_valid(mall) or not is_instance_valid(join) or not is_instance_valid(desk):return false
    if join.get_parent()!=mall or desk.get_parent()!=mall or join.action!="join" or desk.action!="desk" or not desk.global_position.is_equal_approx(Vector3(25.65,.12,173.2)):return false
    _actor=actor;_session=session;_ledger=session.metrics;_mall=mall;_join=join;_desk=desk
    process_mode=Node.PROCESS_MODE_PAUSABLE;process_physics_priority=15
    _start=_make_mark("start","FAIR QUEUE PRACTICE • E / USE",START)
    _start.set_available(false)
    return true

func _original_done()->bool:return _ledger!=null and _ledger.processed_events.has(ORIGINAL_QUEUE)
func _on_foot()->bool:return is_instance_valid(_actor) and _actor.is_on_floor() and not is_instance_valid(_actor.ridden_bike) and not is_instance_valid(_actor.city_car)
func _near(node:Node3D,radius:float=1.55)->bool:return _on_foot() and is_instance_valid(node) and node.is_inside_tree() and node.visible and _actor.global_position.distance_to(node.global_position)<=radius
func _slot(index:int)->Vector3:return Vector3(LANE_X,.045,FRONT_Z+SPACING*float(index))
func _mark_slot(index:int)->Vector3:return _slot(index)+Vector3.UP*.075
func _planar_distance(a:Vector3,b:Vector3)->float:return Vector2(a.x-b.x,a.z-b.z).length()

func _make_mark(id:String,title:String,at:Vector3)->CivicRiverfrontHabitTarget:
    var mark:=Target.new() as CivicRiverfrontHabitTarget
    mark.name="FairQueue_"+id;mark.position=at
    add_child(mark);mark.configure(id,title,Vector3(.64,.30,.64),.9)
    var plate:=BoxMesh.new();plate.size=Vector3(.60,.025,.60)
    var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#408cac") if id!="side" else Color("#cb9a42")
    var m:=MeshInstance3D.new();m.mesh=plate;m.material_override=mat;m.position.y=.02;mark.add_child(m)
    mark.activated.connect(_on_mark)
    return mark

func _make_shopper(id:String,at:Vector3)->bool:
    if _actors.has(id) or not _clear_at(at,[],false):return false
    var body:=AnimatableBody3D.new();body.name="TrainingShopper_"+id;body.position=at;body.collision_layer=8;body.collision_mask=0;body.sync_to_physics=false
    var shape:=CapsuleShape3D.new();shape.radius=.34;shape.height=1.64
    var collision:=CollisionShape3D.new();collision.name="ActualShopperBody";collision.shape=shape;collision.position.y=.85;body.add_child(collision)
    var colors:Dictionary={"a":Color("#6b78bd"),"b":Color("#4f977f"),"c":Color("#c38155")}
    var limbs:Dictionary=Art.build(body,colors[id],Color("#b97d5d"),Color("#303f51"),Color("#dfdfdc"))
    var tag:=Label3D.new();tag.name="ArrivalLabel";tag.text={"a":"1 • SHOPPER","b":"2 • SHOPPER","c":"LATER ARRIVAL"}[id];tag.position.y=1.96;tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED;tag.font_size=32;tag.pixel_size=.0048;tag.outline_size=7;body.add_child(tag)
    add_child(body);body.force_update_transform()
    _actors[id]={"body":body,"limbs":limbs}
    return true

func _body(id:String)->AnimatableBody3D:
    if not _actors.has(id):return null
    return _actors[id]["body"] as AnimatableBody3D

func _animate(id:String,walking:bool,delta:float)->void:
    if not _actors.has(id):return
    var limbs:Dictionary=_actors[id]["limbs"]
    var swing:float=sin(_elapsed*12.0)*.33 if walking else 0.0
    for key in ["LeftLeg","RightLeg","LeftArm","RightArm"]:
        var limb:=limbs.get(key) as Node3D
        if is_instance_valid(limb):limb.rotation.x=lerpf(limb.rotation.x,swing if key in ["LeftLeg","RightArm"] else -swing,minf(1,delta*12.0))

func _move(id:String,target:Vector3,delta:float)->bool:
    var actor:=_body(id)
    if not is_instance_valid(actor) or not actor.is_inside_tree():return false
    var old:Vector3=actor.global_position
    if old.distance_to(target)<.018:
        _animate(id,false,delta);return true
    var next:Vector3=old.move_toward(target,ACTOR_SPEED*delta)
    # Never push the avatar or another queued body. Real broadphase plus
    # actual current node transforms protect same-tick actor changes.
    if not _clear_at(next,[actor.get_rid()],false):
        _animate(id,false,delta);return false
    if _planar_distance(next,_actor.global_position)<.74 and absf(next.y-_actor.global_position.y)<1.4:
        _animate(id,false,delta);return false
    for other in _actors:
        if other==id:continue
        var current:=_body(other)
        if is_instance_valid(current) and _planar_distance(next,current.global_position)<.75:
            _animate(id,false,delta);return false
    var d:Vector3=next-old
    actor.global_position=next;actor.rotation.y=atan2(-d.x,-d.z);actor.force_update_transform()
    _animate(id,true,delta)
    return next.distance_to(target)<.018

func _engaged_slot(index:int)->bool:
    return _on_foot() and _planar_distance(_actor.global_position,_slot(index))<=STAND_REACH

func _in_own_queue_lane()->bool:
    var index:int=order.find(PLAYER)
    if index<0:return false
    var target:Vector3=_slot(_displayed_index)
    return absf(_actor.global_position.x-LANE_X)<=.95 and _actor.global_position.z>=target.z-.75 and _actor.global_position.z<=_allowed_back_z+.95

func _set_slot(index:int,title:String)->void:
    if not is_instance_valid(_mark):return
    _displayed_index=index
    _mark.global_position=_mark_slot(index);_mark.force_update_transform()
    _mark.label.text=title

func _sync_ledger()->void:
    if _suspended or _session.metrics==_ledger:return
    _ledger=_session.metrics
    _retire("Incomplete fair queue practice restarted after checkpoint; earned receipts kept.")

func _on_mark(actor:Node,id:String)->void:
    if actor!=_actor or not is_instance_valid(_session) or _suspended:return
    _sync_ledger()
    if id=="start":
        if not _near(_start) or not _original_done():return
        if active:_retire("Practice canceled without new reward.")
        else:_begin()
        return
    if not active:return
    if not _routes_clear():_retire("The actual mall route is blocked. Practice reset safely.");return
    if id=="side":
        if phase not in [Phase.STEP_ASIDE,Phase.LEFT] or not _near(_side,1.2) or _actor.global_position.x<27.1:return
        _release_initial_place()
        _side_used=true
        _say("You left your former place. The visibly later shopper kept its place. Rejoin at the actual tail once it advances.")
        return
    if id!="position" or not _near(_mark,1.2):return
    if phase==Phase.JOIN_INITIAL:
        if not _engaged_slot(2):_say("Stand on the actual tail mark, behind both visible shoppers.");return
        if not _make_shopper("c",ENTRY):_retire("Later arrival cannot safely enter; practice reset.");return
        order.append(PLAYER);_allowed_back_z=_slot(2).z
        _initial_join=true;phase=Phase.ARRIVING
        _set_slot(2,"YOUR PLACE")
        _say("You joined behind shoppers 1 and 2. Watch the later shopper walk behind you.")
    elif phase==Phase.REJOIN:
        if not _engaged_slot(3) or order!=CUSTOMERS or not _side_used or not _witnessed_arrival:
            _say("Rejoin at the actual tail behind the later arrival, not your former spot.");return
        order.append(PLAYER);_allowed_back_z=_slot(3).z
        _rejoined=true;phase=Phase.SERVING;_service_step=0;_dwell=0
        _set_slot(3,"YOUR PLACE")
        _say("You rejoined behind all three shoppers. Wait, then move forward as they are actually served.")
    elif phase in [Phase.ARRIVING,Phase.STEP_ASIDE,Phase.SERVING,Phase.YOUR_TURN]:
        _say("Keep your actual place; follow the next position once the line advances.")
    else:_say("Step aside first, then rejoin behind every visible shopper.")

func _begin()->void:
    if not _original_done() or not _routes_clear():_say("Mall waiting/entry/exit route is not clear. Try later.");return
    _elapsed=0;_monitor=0;_initial_join=false;_witnessed_arrival=false;_side_used=false;_rejoined=false;_arrival_step=0;_service_step=0;_dwell=0
    order=[];served=[];_displayed_index=2
    if not _make_shopper("a",_slot(0)) or not _make_shopper("b",_slot(1)):
        _retire("Existing training positions are occupied. Try later.");return
    order=["a","b"]
    _mark=_make_mark("position","JOIN AT TAIL",_mark_slot(2))
    _side=_make_mark("side","STEP ASIDE",SIDE);_side.set_available(false)
    active=true;phase=Phase.JOIN_INITIAL
    _start.label.text="CANCEL FAIR QUEUE • E / USE"
    _say("Two real training shoppers are waiting. Join at the visible tail. This practice has a later arrival and an interruption.")

func _release_initial_place()->void:
    if order.has(PLAYER):order.erase(PLAYER)
    phase=Phase.LEFT
    if is_instance_valid(_mark):_mark.set_available(false)
    if is_instance_valid(_side):_side.set_available(true)

func refresh_original_labels()->void:
    if not active:return
    _join.label.text="USE FAIR-QUEUE TAIL"
    _desk.label.text="YOUR TURN: USE" if phase==Phase.YOUR_TURN else "WAIT FOR EARLIER SHOPPERS"

## The authored counter and old queue mark still dispatch through their
## actual original handlers; this only consumes interactions during practice.
func use_original_target(actor:Node,id:String)->bool:
    if not active:return false
    if actor!=_actor or not _on_foot():return true
    if id=="join":
        _say("Use the actual moving tail mark in this exercise, not the original practice mark.");return true
    if id!="desk":return false
    if not _near(_desk,2.25):return true
    if phase!=Phase.YOUR_TURN or order!=[PLAYER] or served!=CUSTOMERS or not _initial_join or not _witnessed_arrival or not _side_used or not _rejoined or not _actors.is_empty() or not _engaged_slot(0):
        _say("Not your turn. The earlier visible shoppers must complete service before you use this counter.");return true
    var already:bool=_ledger.processed_events.has(RECEIPT)
    if not already and not _ledger.apply_outcome(RECEIPT,maxi(_session.tick,_ledger.last_tick),{"trust":4,"cooperation":4},REASON):
        _retire("Receipt could not be recorded. Practice reset.");return true
    _retire("You respected the actual arrival order after stepping aside. "+("Replay: credit already recorded." if already else "+4 Trust, +4 Cooperation.")+" Fictional training complete.")
    return true

func _step_arrival(delta:float)->void:
    var targets:Array[Vector3]=[Vector3(28.05,.045,179),_slot(3)]
    if _move("c",targets[_arrival_step],delta):
        _arrival_step+=1
        if _arrival_step==targets.size():
            order.append("c");_witnessed_arrival=true;phase=Phase.STEP_ASIDE
            _side.set_available(true)
            _say("The later shopper arrived behind you. For this practice, step to the side mark; leaving relinquishes your old position.")

func _step_left(delta:float)->void:
    if not _move("c",_slot(2),delta) or not _side_used:return
    if order!=CUSTOMERS:_retire("Queue order changed; practice reset.");return
    phase=Phase.REJOIN
    _side.set_available(false);_mark.set_available(true)
    _set_slot(3,"REJOIN AT REAL TAIL")
    _say("The later shopper now holds the place ahead of you. Rejoin at the actual tail.")

func _step_serving(delta:float)->void:
    if order.is_empty() or order.back()!=PLAYER:_retire("Queue evidence was lost.");return
    var current:int=order.find(PLAYER)
    if current==0:
        if served==CUSTOMERS and _actors.is_empty():
            _set_slot(0,"YOUR TURN • AT COUNTER")
            phase=Phase.YOUR_TURN;refresh_original_labels()
            # Keep visible front mark/navigation without intercepting the actual counter ray.
            _mark.collision_layer=0
            _say("All three earlier shoppers were served and left. Walk to the front mark, then use the actual counter.")
        else:_retire("Service order could not be verified.")
        return
    if _displayed_index==current and _engaged_slot(current):_allowed_back_z=_slot(current).z
    var front:String=order[0]
    if not _actors.has(front):_retire("A visible shopper disappeared before service.");return
    # Advance each remaining shopper only after its real predecessor has
    # vacated the slot, and wait for the player's physical current location.
    if _service_step==0:
        for index in range(current):
            if not _move(order[index],_slot(index),delta):return
        # Never guide the avatar into a still-occupied former slot. Keep
        # its prior visible position until each preceding body actually
        # reaches its new location, then advance the marker.
        if _displayed_index!=current:
            _set_slot(current,"YOUR PLACE")
            _say("The earlier shoppers moved forward; your next real position is clear. Follow the mark.")
        if not _engaged_slot(current):return
        _service_step=1;_dwell=0
        (_body(front).get_node("ArrivalLabel") as Label3D).text="BEING SERVED"
    elif _service_step==1:
        if not _engaged_slot(current):return
        _dwell+=delta
        if _dwell>=SERVICE_SECONDS:
            _service_step=2
            (_body(front).get_node("ArrivalLabel") as Label3D).text="SERVED • EXITING"
    elif _service_step==2:
        if _move(front,EXIT_FRONT,delta):_service_step=3
    elif _service_step==3 and _move(front,EXIT_END,delta):
        served.append(front);order.pop_front();_retire_shopper(front);_service_step=0;_dwell=0
        _say("Shopper %d actually left after service. Wait for everyone ahead to move; follow only the new clear mark."%served.size())

func _physics_process(delta:float)->void:
    if not is_instance_valid(_session) or not is_instance_valid(_actor) or _suspended:return
    _sync_ledger()
    if is_instance_valid(_start) and _start.visible!=_original_done():_start.set_available(_original_done())
    if not active:return
    var dt:float=minf(delta,.10)
    _elapsed+=dt
    if _elapsed>=ATTEMPT_SECONDS:_retire("Fair queue practice expired; no new credit.");return
    if is_instance_valid(_actor.city_car) or is_instance_valid(_actor.ridden_bike) or _actor.global_position.distance_to(_mall.global_position)>AREA_RADIUS:
        _retire("Stay on foot in the mall. Practice reset without reward.");return
    if phase in [Phase.ARRIVING,Phase.SERVING,Phase.YOUR_TURN] and not _in_own_queue_lane():
        _retire("You left or overtook the marked line. Restart and wait in the real arrival order.");return
    if phase==Phase.STEP_ASIDE and not _in_own_queue_lane():
        _release_initial_place()
        _say("Your old position is relinquished. Use the side mark, then rejoin at the new tail.")
    if phase==Phase.ARRIVING:_step_arrival(dt)
    elif phase==Phase.LEFT:_step_left(dt)
    elif phase==Phase.SERVING:_step_serving(dt)
    _monitor+=dt
    if _monitor>=MONITOR:
        _monitor=0
        if not _routes_clear():_retire("Actual mall waiting or exit route became blocked; practice reset safely.")
    if active:refresh_original_labels()

func _owned_rids()->Array[RID]:
    var ids:Array[RID]=[]
    for key in _actors:
        var body:=_body(key)
        if is_instance_valid(body):ids.append(body.get_rid())
    return ids

func _clear_at(at:Vector3,exclude:Array[RID]=[],omit_player:bool=true)->bool:
    var omit:Array[RID]=exclude.duplicate()
    if omit_player:omit.append(_actor.get_rid())
    var floor:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.7,at+Vector3.DOWN*.7,1,omit))
    if floor.is_empty() or not (floor["collider"] is StaticBody3D) or str(floor["collider"].name)!="MallLobbyFloor" or (floor["normal"] as Vector3).y<.8 or absf((floor["position"] as Vector3).y-at.y)>.2:return false
    if at.x-.4<25.3:return false
    var box:=BoxShape3D.new();box.size=Vector3(.8,1.6,.8)
    var q:=PhysicsShapeQueryParameters3D.new();q.shape=box;q.transform.origin=(floor["position"] as Vector3)+Vector3.UP*.87;q.collision_mask=1|2|4|8|32;q.exclude=omit
    return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _routes_clear()->bool:
    if not is_inside_tree() or not is_instance_valid(_mall) or not _mall.global_position.is_equal_approx(Vector3(22,.12,176)) or not is_instance_valid(_desk) or not _desk.global_position.is_equal_approx(Vector3(25.65,.12,173.2)):return false
    var points:Array[Vector3]=[_slot(0),_slot(1),_slot(2),_slot(3),Vector3(28.05,.045,179),ENTRY,EXIT_FRONT,START,SIDE]
    var edges:Array=[[0,1],[1,2],[2,3],[3,4],[4,5],[5,6],[6,0],[7,8],[8,2]]
    var omit:Array[RID]=_owned_rids()
    for edge in edges:
        var a:Vector3=points[edge[0]];var b:Vector3=points[edge[1]]
        var steps:int=maxi(1,ceili(a.distance_to(b)/.25))
        for i in range(steps+1):
            if not _clear_at(a.lerp(b,float(i)/steps),omit,true):return false
    return true

func _retire_node(node:Node3D)->void:
    if not is_instance_valid(node):return
    if node is CollisionObject3D:node.collision_layer=0
    node.hide()
    if node.get_parent()!=null:node.get_parent().remove_child(node)
    node.queue_free()

func _retire_shopper(id:String)->void:
    _retire_node(_body(id));_actors.erase(id)

func _retire(message:String)->void:
    for id in _actors.keys():_retire_shopper(id)
    _retire_node(_mark);_retire_node(_side);_mark=null;_side=null
    active=false;phase=Phase.IDLE;_suspended=false;order.clear();served.clear();_elapsed=0;_monitor=0
    _initial_join=false;_witnessed_arrival=false;_side_used=false;_rejoined=false
    if is_instance_valid(_start):_start.label.text="FAIR QUEUE PRACTICE • E / USE"
    if is_instance_valid(_join):_join.label.text="QUEUE COMPLETE" if _original_done() else "JOIN QUEUE"
    if is_instance_valid(_desk):_desk.label.text="SERVICE COUNTER"
    _say(message)

func suspend_for_checkpoint()->Dictionary:
    if not active or _suspended:return {}
    var token:Dictionary={"ledger":JSON.stringify(_ledger.snapshot(),"",true),"bodies":{},"phase":phase}
    _suspended=true
    for id in _actors:
        var body:=_body(id)
        token["bodies"][id]=body
        body.collision_layer=0;body.hide();remove_child(body)
    return token

func finish_checkpoint(token:Dictionary,loaded:bool)->void:
    _ledger=_session.metrics
    if token.is_empty():
        if loaded and is_instance_valid(_start):_start.set_available(_original_done())
        return
    if loaded:
        _retire("Incomplete queue practice canceled on successful Continue; earned receipts retained.")
        _start.set_available(_original_done())
        return
    var safe:bool=_suspended and active and phase==int(token.get("phase",-1)) and _original_done() and JSON.stringify(_ledger.snapshot(),"",true)==str(token.get("ledger","")) and _routes_clear()
    var excludes:Array[RID]=_owned_rids()
    if safe:
        for id in _actors:
            var body:=_body(id)
            if not is_instance_valid(body) or token["bodies"].get(id)!=body or not _clear_at(body.position,excludes,false):
                safe=false;break
    if not safe:
        _retire("Rejected checkpoint left uncertain queue geometry; practice reset safely.");return
    for id in _actors:
        var body:=_body(id);add_child(body);body.collision_layer=8;body.show();body.force_update_transform()
    _suspended=false

func guidance_state()->Dictionary:
    if not active or _suspended or not _on_foot():return {}
    var mark:Node3D=_mark
    var instruction:String="Follow your actual queue mark"
    if phase in [Phase.STEP_ASIDE,Phase.LEFT] and not _side_used:
        mark=_side;instruction="Step to the side mark; relinquish old place"
    elif phase==Phase.LEFT:
        return {"title":"Civic practice | Fair queue","objective":"Wait for later shopper to advance","speaker":"Mall mentor","dialogue":_message,"has_target":false,"recovery_available":false}
    elif phase==Phase.JOIN_INITIAL:instruction="Join behind both visible shoppers"
    elif phase==Phase.ARRIVING:instruction="Watch later shopper join behind you"
    elif phase==Phase.REJOIN:instruction="Rejoin at the actual new tail"
    elif phase==Phase.YOUR_TURN:instruction="Reach front mark and use counter"
    if not is_instance_valid(mark):return {}
    return {"title":"Civic practice | Fair queue","objective":"%s | %ds"%[instruction,maxi(0,ceili(ATTEMPT_SECONDS-_elapsed))],"speaker":"Mall mentor","dialogue":_message,"has_target":true,"target":mark.global_position,"recovery_available":false}

func local_feedback()->String:
    if not _on_foot() or not _original_done() or _actor.global_position.distance_to(_mall.global_position)>8:return ""
    if active:return "FAIR QUEUE | %d/3 served • %ds. %s"%[served.size(),maxi(0,ceili(ATTEMPT_SECONDS-_elapsed)),_message]
    return "FAIR QUEUE | "+(_message if not _message.is_empty() else "Use the marked practice point after completing the original queue.")

func _say(message:String)->void:
    _message=message;feedback_changed.emit("Station Mall fair queue | "+message)
