/mob/living/simple_animal/enterprise_folk
	maxHealth = 100
	health = 100
	mob_biotypes = MOB_ORGANIC|MOB_HUMANOID
	faction = list(FACTION_TOWN)
	wander = FALSE
	cmode = FALSE
	var/datum/enterprise/enterprise
	var/list/looks = list()
	var/look_type
	var/look_variant = 1
	var/list/remarks = list()
	var/slipping = FALSE
	var/moved_at = 0

/mob/living/simple_animal/enterprise_folk/Initialize(mapload)
	. = ..()
	dress()

/mob/living/simple_animal/enterprise_folk/proc/dress()
	if(!length(looks))
		return null
	var/obj/effect/mob_spawn/enterprise_guest/look = pick(looks)
	wear_look(look, rand(1, ENTERPRISE_LOOK_VARIANTS))
	real_name = enterprise_person_name(look)
	name = real_name
	return look

/mob/living/simple_animal/enterprise_folk/proc/wear_look(obj/effect/mob_spawn/enterprise_guest/look, variant = 1)
	look_type = look
	look_variant = variant
	gender = initial(look.gender)
	INVOKE_ASYNC(src, PROC_REF(put_on), look, variant)

/mob/living/simple_animal/enterprise_folk/proc/put_on(worn_type, variant)
	var/dressed = enterprise_dressed_look(worn_type, variant)
	if(QDELETED(src) || !dressed || look_type != worn_type || look_variant != variant)
		return
	icon_state = ""
	appearance_flags |= KEEP_TOGETHER
	copy_overlays(dressed, cut_old = TRUE)

/mob/living/carbon/human/dummy/enterprise
	defer_body_parts_update = TRUE

/proc/enterprise_dressed_look(look_type, variant)
	var/static/list/dressed = list()
	var/key = "[look_type] [variant]"
	if(dressed[key])
		return dressed[key]
	var/mob/living/carbon/human/dummy/enterprise/dummy = new
	dummy.stat = DEAD
	dummy.cmode = TRUE
	var/obj/effect/mob_spawn/enterprise_guest/spawner = new look_type(null, TRUE)
	spawner.special(dummy, dummy, preview_only = TRUE)
	spawner.equip(dummy)
	qdel(spawner)
	for(var/obj/item/held in dummy.held_items)
		var/datum/component/two_handed/grip = held.GetComponent(/datum/component/two_handed)
		grip?.wield(dummy)
	dummy.defer_body_parts_update = FALSE
	dummy.regenerate_icons()
	dummy.update_inv_hands()
	dressed[key] = dummy.appearance
	dummy.defer_body_parts_update = TRUE
	qdel(dummy)
	return dressed[key]

/mob/living/simple_animal/enterprise_folk/proc/get_line_key()
	return null

/mob/living/simple_animal/enterprise_folk/proc/get_lines(kind)
	var/list/own = GLOB.enterprise_folk_lines["[kind]/[get_line_key()]"]
	var/list/common = GLOB.enterprise_folk_lines[kind]
	return (length(own) && (!length(common) || prob(ENTERPRISE_OWN_LINE_CHANCE))) ? own : common

/mob/living/simple_animal/enterprise_folk/proc/pick_line(kind, what)
	var/list/choices = get_lines(kind)
	return length(choices) ? replacetext(pick(choices), "%WHAT", what) : null

/mob/living/simple_animal/enterprise_folk/proc/remark(kind, what, tail)
	var/line = pick_line(kind, what)
	if(!line)
		return FALSE
	var/more = tail ? pick_line(tail) : null
	remarks += more ? "[line] [more]" : line
	return TRUE

/mob/living/simple_animal/enterprise_folk/proc/mutter(kind, what)
	return enterprise?.allow_chatter() ? remark(kind, what) : FALSE

/datum/enterprise
	var/next_chatter = 0

/datum/enterprise/proc/allow_chatter()
	if(world.time < next_chatter)
		return FALSE
	next_chatter = world.time + ENTERPRISE_CHATTER_TIME
	return TRUE

/mob/living/simple_animal/enterprise_folk/proc/pronounce(line)
	return line

/mob/living/simple_animal/enterprise_folk/proc/set_pace(delay)
	if(istype(ai_controller))
		ai_controller.movement_delay = delay

/mob/living/simple_animal/enterprise_folk/Moved(atom/old_loc, movement_dir, forced)
	. = ..()
	moved_at = world.time
	var/turf/here = loc
	if(!isturf(here))
		return
	open_door(locate(/obj/structure/door) in here)
	var/turf/ahead = movement_dir ? get_step(here, movement_dir) : null
	if(ahead && is_on_way(ahead))
		open_door(locate(/obj/structure/door) in ahead)

/mob/living/simple_animal/enterprise_folk/proc/is_on_way(turf/spot)
	var/list/turf/path = istype(ai_controller) ? ai_controller.movement_path : null
	return !length(path) || (spot in path)

/mob/living/simple_animal/enterprise_folk/proc/open_door(obj/structure/door/door)
	if(QDELETED(door) || door.door_opened || door.switching_states || !door.anchored || (door.locked() && !has_key_for(door)))
		return FALSE
	INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/door, SwitchState), FALSE, src)
	door.bump_close_later(src)
	return TRUE

/mob/living/simple_animal/enterprise_folk/proc/has_key_for(obj/structure/door/door)
	return FALSE

/mob/living/simple_animal/enterprise_folk/proc/step_through(datum/ai_controller/controller)
	var/turf/here = loc
	var/list/turf/path = controller.movement_path
	var/turf/next_step = length(path) ? path[1] : null
	if(!isturf(here) || !next_step || next_step.z != here.z || get_dist(here, next_step) != 1)
		return FALSE
	var/minimum_distance = controller.max_target_distance
	for(var/datum/ai_behavior/behavior as anything in controller.current_behaviors)
		minimum_distance = min(minimum_distance, behavior.required_distance)
	if(get_dist(src, controller.current_movement_target) <= minimum_distance)
		return FALSE
	open_door(locate(/obj/structure/door) in next_step)
	if(!Move(next_step, get_dir(here, next_step)) || loc != next_step)
		return FALSE
	path.Cut(1, 2)
	return TRUE

/mob/living/simple_animal/enterprise_folk/proc/can_walk_to(atom/target)
	var/turf/start = get_turf(src)
	var/turf/end = get_turf(target)
	if(!start || !end)
		return FALSE
	if(start == end)
		return TRUE
	pass_flags |= PASSMOB
	var/list/turf/path = AStar(src, end, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), ENTERPRISE_PATRON_PATH_REACH, ENTERPRISE_PATRON_PATH_REACH, 0)
	if(!slipping && !(initial(pass_flags) & PASSMOB))
		pass_flags &= ~PASSMOB
	return length(path) > 0

/mob/living/simple_animal/enterprise_folk/proc/stop_walking()
	var/datum/ai_controller/controller = ai_controller
	if(!istype(controller))
		return
	for(var/datum/ai_behavior/enterprise_patron_walk/walk in controller.current_behaviors)
		walk.finish_action(controller, FALSE, BB_ENTERPRISE_PATRON_TARGET)
	controller.movement_path = null
	controller.clear_blackboard_key(BB_FUTURE_MOVEMENT_PATH)

/mob/living/simple_animal/enterprise_folk/proc/is_stuck()
	return world.time >= moved_at + ENTERPRISE_STUCK_TIME

/mob/living/simple_animal/enterprise_folk/proc/start_slipping()
	slipping = TRUE
	pass_flags |= PASSMOB

/mob/living/simple_animal/enterprise_folk/proc/stop_slipping()
	if(!slipping)
		return
	slipping = FALSE
	if(!(initial(pass_flags) & PASSMOB))
		pass_flags &= ~PASSMOB

/mob/living/simple_animal/enterprise_folk/proc/close_in(atom/foe)
	var/turf/step_to_take = get_step_towards(src, foe)
	if(!step_to_take || step_to_take.is_blocked_turf(TRUE, src))
		return FALSE
	return Move(step_to_take, get_dir(src, step_to_take))

/obj/structure/door/CanAStarPass(ID, to_dir, datum/requester)
	. = ..()
	if(!. && istype(requester, /mob/living/simple_animal/enterprise_folk) && anchored)
		var/mob/living/simple_animal/enterprise_folk/walker = requester
		if(!locked() || walker.has_key_for(src))
			return TRUE

/obj/structure/door/CanAllowThrough(atom/movable/mover, turf/target)
	. = ..()
	if(!. && istype(mover, /mob/living/simple_animal/enterprise_folk) && anchored)
		var/mob/living/simple_animal/enterprise_folk/walker = mover
		if(!locked() || walker.has_key_for(src))
			return TRUE

/datum/ai_movement/hybrid_pathing/enterprise_folk
	max_path_distance = ENTERPRISE_PATRON_PATH_REACH
	max_pathing_attempts = 3
	always_advanced = TRUE

/datum/ai_movement/hybrid_pathing/enterprise_folk/process(delta_time)
	var/list/datum/ai_controller/ready = list()
	for(var/datum/ai_controller/controller as anything in moving_controllers)
		if(COOLDOWN_FINISHED(controller, movement_cooldown))
			ready[controller] = get_turf(controller.pawn)
	. = ..()
	for(var/datum/ai_controller/controller as anything in ready)
		var/mob/living/simple_animal/enterprise_folk/walker = controller.pawn
		if(istype(walker) && (controller in moving_controllers) && get_turf(walker) == ready[controller] && controller.can_move())
			walker.step_through(controller)

/datum/ai_controller/enterprise_folk
	movement_delay = ENTERPRISE_PATRON_DELAY
	max_target_distance = 300
	can_idle = FALSE
	ai_movement = /datum/ai_movement/hybrid_pathing/enterprise_folk
	idle_behavior = /datum/idle_behavior/nothing

/datum/ai_controller/enterprise_folk/get_expected_ai_status()
	. = ..()
	if(. != AI_STATUS_OFF || !able_to_run || QDELETED(pawn))
		return
	var/mob/living/walker = pawn
	if(!walker.client && walker.stat < UNCONSCIOUS)
		return AI_STATUS_ON

/datum/ai_planning_subtree/enterprise_folk_speak/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_folk/speaker = controller.pawn
	if(!istype(speaker) || !length(speaker.remarks))
		return
	var/line = speaker.remarks[1]
	speaker.remarks.Cut(1, 2)
	controller.queue_behavior(/datum/ai_behavior/perform_speech, speaker.pronounce(line))
