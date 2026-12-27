class_name CivicRiverfrontSpeedPractice
extends Node
## EDU-P06 bounded motorcycle transfer. Observe only real in-game
## telemetry and original authored lane/road data. No controller, traffic,
## route or scoring-rule changes to the original left-lane lesson.
signal feedback_changed(message:String)

const South=preload("res://scripts/world/world_005_south_riverfront.gd")
const PREVIOUS_LANE_RECEIPT: String="riverfront_driving:kept_left"
const EAST_RECEIPT: String="riverfront_speed:controlled_eastbound"
const WEST_RECEIPT: String="riverfront_speed:controlled_westbound"
const EAST_REASON: String="riverfront_controlled_speed_eastbound"
const WEST_REASON: String="riverfront_controlled_speed_westbound"
const START_X:float=2.0
const END_X:float=24.0
const DISTANCE:float=END_X-START_X
const QUALIFIED_DISTANCE:float=18.5
const MIN_MOVING_SPEED:float=1.25
const SPEED_EPSILON:float=.12
const ATTEMPT_SECONDS:float=75
const WORLD_MONITOR_SECONDS:float=.75
const REWARD:int=4
const ROAD_Z:float=205.0
enum Phase {IDLE,ACTIVE,FAILED,COMPLETE}
var phase:Phase=Phase.IDLE
var direction:int=0
var measured_speed_mps:float=0
var qualified_m:float=0
var progress_m:float=0
var _driver:CivicPlayerController
var _session:CivicGameplaySession
var _ledger:CivicCityMetrics
var _graph:CivicRoadGraph
var _priority:CivicRiverfrontRightOfWay
var _bike:CivicRideableBike
var _lanes:Dictionary={}
var _prev:Vector3=Vector3.ZERO
var _timer:float=0
var _monitor:float=0
var _message:String=""
var _waiting_clear:bool=false

func configure(driver:CivicPlayerController,session:CivicGameplaySession,graph:CivicRoadGraph,priority:CivicRiverfrontRightOfWay)->bool:
    if driver==null or session==null or graph==null or _driver!=null:return false
    _driver=driver;_session=session;_ledger=session.metrics;_graph=graph;_priority=priority
    process_mode=Node.PROCESS_MODE_PAUSABLE
    process_physics_priority=12
    _lanes=_resolve_lanes()
    return _lanes.size()==2

## Validate the precise directed lane segment and actual authored road
## speed limit; never silently invent a speed limit or a new route.
func _resolve_lanes()->Dictionary:
    var result:Dictionary={}
    var authored:Dictionary={}
    for road in South.roads():
        if int(road["lane_forward"])==South.LANE_BASE+2 and int(road["lane_reverse"])==South.LANE_BASE+3:
            authored=road;break
    if authored.is_empty():return {}
    for sign_dir in [1,-1]:
        var id:int=int(authored["lane_forward"]) if sign_dir==1 else int(authored["lane_reverse"])
        var lane:CivicLaneData=_graph.get_lane(id)
        if lane==null or lane.is_wrong_way_connector or not lane.is_vehicle_allowed(4) or not is_equal_approx(lane.speed_limit_mps,float(authored["speed_limit_mps"])) or lane.width_m<2.4:return {}
        var found:bool=false
        for i in range(1,lane.centerline.size()):
            var a:Vector3=lane.centerline[i-1];var b:Vector3=lane.centerline[i]
            if minf(a.x,b.x)>START_X-3 or maxf(a.x,b.x)<END_X+3 or signf(b.x-a.x)!=float(sign_dir) or absf(a.z-b.z)>.01 or absf(a.y-b.y)>.01:continue
            if (a.z-ROAD_Z)*float(sign_dir)>=-.50:return {}
            result[sign_dir]={"id":id,"z":a.z,"width":lane.width_m,"limit":lane.speed_limit_mps}
            found=true;break
        if not found:return {}
    return result

func _unlocked()->bool:
    return _ledger!=null and _ledger.processed_events.has(PREVIOUS_LANE_RECEIPT)

func _receipt(sign_dir:int)->String:return EAST_RECEIPT if sign_dir==1 else WEST_RECEIPT
func _reason(sign_dir:int)->String:return EAST_REASON if sign_dir==1 else WEST_REASON
func _entry(sign_dir:int)->float:return START_X if sign_dir==1 else END_X
func _exit(sign_dir:int)->float:return END_X if sign_dir==1 else START_X
func _progress(at:Vector3,sign_dir:int)->float:return clampf((at.x-_entry(sign_dir))*float(sign_dir),0,DISTANCE)
func _limit(sign_dir:int)->float:return float(_lanes.get(sign_dir,{}).get("limit",0))
func _priority_busy()->bool:return is_instance_valid(_priority) and _priority._van_active

func _in_footprint_lane(at:Vector3,sign_dir:int)->bool:
    if not _lanes.has(sign_dir) or not is_instance_valid(_bike) or absf(at.y)>.65:return false
    var basis:Basis=_bike.global_basis
    var forward:Vector3=-basis.z.normalized()
    if forward.x*float(sign_dir)<.87:return false
    var center:Vector3=at+basis*CivicRideableBike.FOOTPRINT_CENTER
    var extent_z:float=(absf(basis.x.z)*CivicRideableBike.FOOTPRINT_SIZE.x+absf(basis.z.z)*CivicRideableBike.FOOTPRINT_SIZE.z)*.5+CivicRideableBike.FOOTPRINT_MARGIN
    var lateral:float=absf(center.z-float(_lanes[sign_dir]["z"]))
    var half_road:float=absf(center.z-ROAD_Z)
    return lateral+extent_z<=float(_lanes[sign_dir]["width"])*.5 and (center.z-ROAD_Z)*float(sign_dir)<0 and half_road-extent_z>=.15 and half_road+extent_z<=South.ROAD_WIDTH*.5-.2

func _route_supported(sign_dir:int)->bool:
    if not is_instance_valid(_driver) or not _driver.is_inside_tree() or _resolve_lanes()!=_lanes or not _lanes.has(sign_dir):return false
    var road_z:float=float(_lanes[sign_dir]["z"])
    var space:PhysicsDirectSpaceState3D=_driver.get_world_3d().direct_space_state
    var shape:=BoxShape3D.new();shape.size=Vector3(CivicRideableBike.FOOTPRINT_SIZE.z, CivicRideableBike.FOOTPRINT_SIZE.y, CivicRideableBike.FOOTPRINT_SIZE.x)
    for n in range(57):
        var x:float=START_X-3.0+float(n)*.5
        for side in [-.70,0,.70]:
            var at:=Vector3(x,.05,road_z+float(side))
            var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.6,at+Vector3.DOWN*.6,1))
            if hit.is_empty() or not (hit["collider"] is StaticBody3D) or str(hit["collider"].name)!="SouthRoad_1102" or (hit["normal"] as Vector3).y<.8 or absf((hit["position"] as Vector3).y-at.y)>.15:return false
        var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform.origin=Vector3(x,CivicRideableBike.FOOTPRINT_CENTER.y,road_z);q.collision_mask=1
        if not space.intersect_shape(q,1).is_empty():return false
    return true

## Fictional training buffer, measured from the actual front of the full
## bike envelope. This teaches leaving space; not real-world road advice.
static func training_buffer_m(speed:float)->float:
    return maxf(2.0,1.0+maxf(0.0,speed)*1.20)

func _headway_clear(at:Vector3,sign_dir:int,speed:float)->bool:
    if not is_instance_valid(_driver) or not is_instance_valid(_bike) or not _lanes.has(sign_dir):return false
    var length:float=training_buffer_m(speed)
    var front:float=CivicRideableBike.FOOTPRINT_SIZE.z*.5+.08
    var q:=PhysicsShapeQueryParameters3D.new()
    var box:=BoxShape3D.new();box.size=Vector3(length,1.68,1.55);q.shape=box
    q.transform.origin=at+Vector3(float(sign_dir)*(front+length*.5),.97,0)
    q.collision_mask=1|2|4|8|32
    var exclude:Array[RID]=[_driver.get_rid(),_bike.get_rid(),_bike.parked_obstacle_rid()]
    var sensing:=_bike.get_node_or_null("MountedBikeTrafficSensor") as CollisionObject3D
    if is_instance_valid(sensing):exclude.append(sensing.get_rid())
    q.exclude=exclude
    return _driver.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _crossed_entry(before:Vector3,after:Vector3,sign_dir:int)->bool:
    return (before.x-_entry(sign_dir))*float(sign_dir)<0 and (after.x-_entry(sign_dir))*float(sign_dir)>=0 and absf(after.x-before.x)>.0001

func _reset(message:String="",failed:bool=false)->void:
    phase=Phase.FAILED if failed else Phase.IDLE
    qualified_m=0;progress_m=0;_timer=0;_monitor=0;_waiting_clear=false
    if not failed:direction=0
    if not message.is_empty():_say(message)

func _start(sign_dir:int,at:Vector3,speed:float,delta:float)->void:
    direction=sign_dir
    if not _route_supported(sign_dir):
        _reset("The actual authored speed route is unavailable or obstructed. Retry when clear.",true);return
    if speed>_limit(sign_dir)+SPEED_EPSILON:
        _reset("Above the authored in-game limit. Slow safely, return to the entry and retry.",true);return
    if not _headway_clear(at,sign_dir,speed):
        _reset("Actual traffic or an obstacle is too close ahead. Leave space and retry from the entry.",true);return
    phase=Phase.ACTIVE;_timer=delta;_monitor=0;_waiting_clear=false
    progress_m=_progress(at,sign_dir);qualified_m=progress_m if speed>=MIN_MOVING_SPEED else 0
    _say("Controlled-speed practice started. Keep left, within the authored limit, and leave room ahead. Stop whenever needed.")

func _physics_process(delta:float)->void:
    if not is_instance_valid(_session) or not is_instance_valid(_driver) or delta<=0:return
    var here:Vector3=_driver.global_position
    var mounted:CivicRideableBike=_driver.ridden_bike
    if _ledger!=_session.metrics:
        _ledger=_session.metrics;_bike=mounted;_prev=here;measured_speed_mps=0
        _reset();return
    if _bike!=mounted:
        var was_active:bool=phase==Phase.ACTIVE
        _bike=mounted;_prev=here;measured_speed_mps=0
        _reset("Practice interrupted by a dismount or vehicle change. No new credit." if was_active else "",was_active)
        return
    if not _unlocked() or not is_instance_valid(_bike) or is_instance_valid(_driver.city_car):
        _prev=here;measured_speed_mps=0
        if phase==Phase.ACTIVE:_reset("This optional lesson requires the original motorcycle practice.",true)
        return
    var before:Vector3=_prev
    var travel:Vector3=here-before;_prev=here
    var planar:float=Vector2(travel.x,travel.z).length()
    var actual_speed:float=planar/delta
    measured_speed_mps=maxf(actual_speed,Vector2(_driver.velocity.x,_driver.velocity.z).length())
    if not here.is_finite() or not before.is_finite() or not travel.is_finite() or not is_finite(measured_speed_mps) or delta>.15 or planar>14.0*delta+.12 or absf(travel.y)>.32:
        if phase==Phase.ACTIVE:_reset("Movement continuity lost. Return to the same entry for a fresh practice.",true)
        return
    if _priority_busy():
        if phase==Phase.ACTIVE:_reset("Give the actual priority vehicle space first. Speed practice paused until a fresh entry.",true)
        return
    if phase!=Phase.ACTIVE:
        for sign_dir in [1,-1]:
            if _crossed_entry(before,here,sign_dir) and travel.x*float(sign_dir)>0 and _in_footprint_lane(here,sign_dir):
                _start(sign_dir,here,measured_speed_mps,delta)
                return
        return
    _timer+=delta;_monitor+=delta
    if _timer>=ATTEMPT_SECONDS:
        _reset("Controlled-speed practice expired. No new credit; retry on a clear entry.",true);return
    if not _in_footprint_lane(here,direction) or travel.x*float(direction)<-.006 or _driver.velocity.x*float(direction)<-.35 or not _driver.is_on_floor():
        _reset("Left the measured lane, reversed, or lost grounded travel. Return to the entry and retry.",true);return
    if measured_speed_mps>_limit(direction)+SPEED_EPSILON:
        _reset("Above the authored in-game speed limit. No credit for overspeed; return and retry.",true);return
    if _monitor>=WORLD_MONITOR_SECONDS:
        _monitor=0
        if not _route_supported(direction):
            _reset("Actual road support or clearance changed. Retry when clear.",true);return
    var clear:bool=_headway_clear(here,direction,measured_speed_mps)
    if not clear:
        if measured_speed_mps>.30 or planar>.005:
            _reset("Actual obstacle or traffic too close while moving. No credit; leave room and retry.",true);return
        if not _waiting_clear:_say("Stopped safely; actual traffic is within the teaching buffer. Wait here until clear.")
        _waiting_clear=true;return
    if _waiting_clear:
        _waiting_clear=false
        _say("Actual path ahead is clear again. Resume controlled speed gently.")
    var progress:float=_progress(here,direction)
    # A short jitter backward is never counted a second time; real reverse
    # motion rejects above. Count only newly achieved segment progress.
    var advanced:float=maxf(0.0,progress-progress_m)
    if measured_speed_mps>=MIN_MOVING_SPEED:qualified_m+=advanced
    progress_m=maxf(progress_m,progress)
    if (here.x-_exit(direction))*float(direction)>=0:
        if qualified_m<QUALIFIED_DISTANCE:
            _reset("Not enough real measured gentle travel in this segment. Retry; always stop when needed.",true);return
        var event:String=_receipt(direction)
        var already:bool=_ledger.processed_events.has(event)
        if not already and not _ledger.apply_outcome(event,maxi(_session.tick,_ledger.last_tick),{"safety":REWARD},_reason(direction)):
            _reset("Verified speed receipt could not be recorded. Retry.",true);return
        phase=Phase.COMPLETE
        _say("Controlled-speed segment verified. "+("Replay: safety credit already earned." if already else "+%d Safety."%REWARD)+" No bonus for faster travel.")

func local_feedback()->String:
    if not _unlocked() or not is_instance_valid(_driver) or not is_instance_valid(_driver.ridden_bike) or _priority_busy():return ""
    var at:Vector3=_driver.global_position
    if at.x<START_X-4 or at.x>END_X+4 or absf(at.z-ROAD_Z)>3.7:return ""
    if phase in [Phase.ACTIVE,Phase.FAILED,Phase.COMPLETE] and direction in [1,-1]:
        var limit:float=_limit(direction)*3.6
        if phase==Phase.ACTIVE:
            return "Controlled speed | %.1f / %.1f km/h • %.0f m left. %s"%[measured_speed_mps*3.6,limit,DISTANCE-progress_m,"Wait for actual clear space." if _waiting_clear else "Leave room and stop when needed."]
        return "Controlled speed | "+_message
    var heading:float=-_driver.ridden_bike.global_basis.z.x
    var sign_dir:int=1 if heading>=0 else -1
    if not _in_footprint_lane(at,sign_dir):return ""
    if absf(at.x-_entry(sign_dir))>3.0:return ""
    return "Controlled speed | Optional practice, authored limit %.1f km/h. Cross the guided entry at a gentle speed."%(_limit(sign_dir)*3.6)

func guidance_state()->Dictionary:
    if not _unlocked() or not is_instance_valid(_driver.ridden_bike) or _priority_busy():return {}
    var at:Vector3=_driver.global_position
    if phase==Phase.ACTIVE and direction in [1,-1]:
        return {"title":"Civic practice | Controlled speed","objective":"%.1f / %.1f km/h • %.0fm remaining"%[measured_speed_mps*3.6,_limit(direction)*3.6,DISTANCE-progress_m],"speaker":"Riverfront mentor","dialogue":"Wait for real clear space; no extra credit for going faster.","has_target":true,"target":Vector3(_exit(direction),.05,float(_lanes[direction]["z"])),"recovery_available":false}
    var sign_dir:int=1 if -_driver.ridden_bike.global_basis.z.x>=0 else -1
    if _lanes.has(sign_dir) and _in_footprint_lane(at,sign_dir) and absf(at.x-_entry(sign_dir))<=3 and (at.x-_entry(sign_dir))*float(sign_dir)<0:
        return {"title":"Civic practice | Controlled speed","objective":"Optional approach • limit %.1f km/h"%(_limit(sign_dir)*3.6),"speaker":"Riverfront mentor","dialogue":"Enter the actual lane segment gently; leave enough physical space.","has_target":true,"target":Vector3(_entry(sign_dir),.05,float(_lanes[sign_dir]["z"])),"recovery_available":false}
    return {}

func _say(copy:String)->void:
    _message=copy;feedback_changed.emit("Controlled speed | "+copy)
