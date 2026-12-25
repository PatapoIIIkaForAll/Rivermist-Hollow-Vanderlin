/mob/living/simple_animal/enterprise_folk/worker
	name = "tavern hand"
	desc = "One of the tavern's hired hands."
	status_flags = GODMODE | CANPUSH
	ai_controller = /datum/ai_controller/enterprise_folk/worker
	var/datum/enterprise_hand/hand
	var/datum/enterprise_chore/chore
	var/atom/walk_goal
	var/near = FALSE
	var/leaving = FALSE
	var/leave_by = 0
	var/walk_until = 0
	var/next_search = 0
	var/next_home = 0
	var/next_chat = 0
	var/floored_until = 0
	COOLDOWN_DECLARE(hurt_cooldown)

/datum/ai_controller/enterprise_folk/worker
	planning_subtrees = list(
		/datum/ai_planning_subtree/enterprise_folk_speak,
		/datum/ai_planning_subtree/enterprise_worker,
	)

/datum/ai_planning_subtree/enterprise_worker/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_folk/worker/worker = controller.pawn
	if(!istype(worker))
		return
	var/atom/goal = worker.plan()
	if(QDELETED(worker))
		return SUBTREE_RETURN_FINISH_PLANNING
	if(!goal)
		worker.halt()
		return SUBTREE_RETURN_FINISH_PLANNING
	if(goal != worker.walk_goal)
		worker.halt()
		worker.walk_goal = goal
		worker.walk_until = world.time + ENTERPRISE_HAND_WALK_TIME
		worker.moved_at = world.time
		controller.set_blackboard_key(BB_ENTERPRISE_PATRON_TARGET, goal)
	else if(world.time >= worker.walk_until || worker.is_stuck())
		worker.walk_ended(FALSE)
		return SUBTREE_RETURN_FINISH_PLANNING
	controller.queue_behavior(worker.near ? /datum/ai_behavior/enterprise_patron_walk/worker/near : /datum/ai_behavior/enterprise_patron_walk/worker, BB_ENTERPRISE_PATRON_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/enterprise_patron_walk/worker/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	var/mob/living/simple_animal/enterprise_folk/worker/worker = controller.pawn
	if(istype(worker) && !QDELETED(worker))
		worker.walk_ended(succeeded)

/datum/ai_behavior/enterprise_patron_walk/worker/near
	required_distance = 1

/mob/living/simple_animal/enterprise_folk/worker/proc/join(datum/enterprise_hand/new_hand)
	hand = new_hand
	enterprise = hand.enterprise
	name = hand.name
	real_name = hand.name
	if(length(hand.about))
		desc = hand.about
	wear_look(hand.look_type, hand.uid % ENTERPRISE_LOOK_VARIANTS + 1)
	become_hearing_sensitive()
	remark(ENTERPRISE_WORK_LINE_GREET)

/mob/living/simple_animal/enterprise_folk/worker/Destroy()
	drop_chore()
	if(hand)
		hand.body = null
		hand.on_duty = FALSE
		hand = null
	if(enterprise && !QDELETED(enterprise))
		enterprise.return_advances()
	walk_goal = null
	enterprise = null
	return ..()

/mob/living/simple_animal/enterprise_folk/worker/get_line_key()
	return hand?.temper

/mob/living/simple_animal/enterprise_folk/worker/has_key_for(obj/structure/door/door)
	return enterprise?.contains(door)

/mob/living/simple_animal/enterprise_folk/worker/proc/halt()
	if(!walk_goal)
		return
	walk_goal = null
	stop_walking()

/mob/living/simple_animal/enterprise_folk/worker/proc/walk_ended(succeeded)
	if(!walk_goal)
		return
	halt()
	if(!succeeded && !slipping)
		start_slipping()
		return
	stop_slipping()
	if(succeeded || leaving)
		return
	next_search = world.time + ENTERPRISE_HAND_RETRY_TIME
	if(chore)
		chore.give_up()
		drop_chore()
	else
		next_home = world.time + ENTERPRISE_HAND_RETRY_TIME

/mob/living/simple_animal/enterprise_folk/worker/proc/is_at(atom/goal)
	var/turf/here = get_turf(src)
	var/turf/there = get_turf(goal)
	if(near)
		return here && there && here.z == there.z && get_dist(here, there) <= 1
	return here == there

/mob/living/simple_animal/enterprise_folk/worker/proc/is_crowded(turf/goal)
	if(!isturf(goal) || goal == loc)
		return FALSE
	for(var/mob/living/other in goal)
		if(other.density)
			return TRUE
	return FALSE

/mob/living/simple_animal/enterprise_folk/worker/proc/drop_chore()
	var/datum/enterprise_chore/dropped = chore
	chore = null
	if(dropped)
		qdel(dropped)

/mob/living/simple_animal/enterprise_folk/worker/proc/take_chore(datum/enterprise_chore/new_chore)
	drop_chore()
	if(!new_chore)
		return FALSE
	chore = new_chore
	chore.worker = src
	chore.take()
	return TRUE

/mob/living/simple_animal/enterprise_folk/worker/proc/plan()
	if(hand && world.time < hand.away_until)
		return null
	if(floored_until)
		if(world.time < floored_until)
			return null
		get_back_up()
	if(leaving || !hand)
		return get_way_out()
	if(chore && !chore.is_possible())
		drop_chore()
	if(!chore && world.time >= next_search)
		next_search = world.time + ENTERPRISE_HAND_SEARCH_TIME
		take_chore(hand.find_chore())
		if(!hand || leaving || floored_until)
			return null
	var/atom/goal = chore ? chore.get_spot() : hand.get_home()
	near = chore?.near || is_crowded(goal)
	if(!goal || is_at(goal))
		if(chore)
			chore.work()
		else
			idle()
		return null
	if(!chore && world.time < next_home)
		return null
	return goal

/mob/living/simple_animal/enterprise_folk/worker/proc/idle()
	if(world.time < next_chat)
		return
	var/quiet = !next_chat
	next_chat = world.time + rand(5 MINUTES, 10 MINUTES)
	if(quiet)
		return
	for(var/mob/living/carbon/human/listener in view(ENTERPRISE_HIRE_REACH, src))
		if(enterprise.audience.is_here(listener))
			setDir(get_dir(src, listener))
			mutter(ENTERPRISE_WORK_LINE_IDLE)
			return

/mob/living/simple_animal/enterprise_folk/worker/proc/go_off()
	if(leaving)
		return
	leaving = TRUE
	leave_by = world.time + ENTERPRISE_HAND_WALK_TIME
	drop_chore()
	halt()
	remark(ENTERPRISE_WORK_LINE_BYE)

/mob/living/simple_animal/enterprise_folk/worker/proc/get_way_out()
	near = TRUE
	var/turf/out = enterprise?.get_exit_turf(src) || enterprise?.get_entrance_turf()
	if(out && !is_at(out) && world.time < leave_by)
		return out
	qdel(src)
	return null

/mob/living/simple_animal/enterprise_folk/worker/proc/fall_down(time)
	if(floored_until)
		return
	floored_until = world.time + time
	drop_chore()
	halt()
	transform = transform.Turn(90)
	playsound(src, "bodyfall", 60, TRUE)

/mob/living/simple_animal/enterprise_folk/worker/proc/get_back_up()
	floored_until = 0
	transform = transform.Turn(-90)

/mob/living/simple_animal/enterprise_folk/worker/set_last_attacker(mob/living/attacker)
	. = ..()
	if(istype(attacker) && hand && COOLDOWN_FINISHED(src, hurt_cooldown))
		COOLDOWN_START(src, hurt_cooldown, ENTERPRISE_HAND_HURT_COOLDOWN)
		hand.on_hurt(attacker)

/mob/living/simple_animal/enterprise_folk/worker/attack_hand(mob/living/user, list/modifiers)
	if(user.used_intent?.type == INTENT_HARM && !HAS_TRAIT(user, TRAIT_PACIFISM))
		set_last_attacker(user)
	else if(user.used_intent?.type == INTENT_HELP && hand?.on_duty && ishuman(user))
		if(hand.offer_menu(user))
			return TRUE
	return ..()

/mob/living/simple_animal/enterprise_folk/worker/Hear(message, atom/movable/speaker, datum/language/message_language, raw_message, radio_freq, list/spans, list/message_mods = list(), original_message)
	. = ..()
	if(!radio_freq && hand && ishuman(speaker))
		hand.on_hear(speaker, raw_message)

/mob/living/simple_animal/enterprise_folk/worker/examine(mob/user)
	. = ..()
	if(!hand)
		return
	var/russian = get_preferred_ui_language(user) == "ru"
	. += span_info(russian ? "Работает в таверне: [hand.role_ru], [hand.get_grade_text(TRUE)]." : "Works in the tavern: [hand.role], [hand.get_grade_text(FALSE)].")
	if(hand.resting)
		. += span_notice(russian ? "Отдыхает." : "Resting.")
	else if(length(hand.sells))
		. += span_notice(russian ? "Можно подойти и сделать заказ." : "You can walk up and order.")
	. += hand.get_court_text(user)

/datum/enterprise_hand
	var/role_ru

/datum/enterprise_hand/proc/get_grade_text(russian)
	var/static/list/grades = list("a novice", "a good hand", "a master")
	var/static/list/grades_ru = list("новичок", "опытный работник", "мастер")
	return russian ? grades_ru[grade] : grades[grade]

/datum/enterprise_hand/proc/on_hear(mob/living/carbon/human/speaker, text)
	return

/datum/enterprise_hand/proc/on_hurt(mob/living/attacker)
	body.remark(ENTERPRISE_WORK_LINE_MERCY)
	body.visible_message(span_warning("[body] drops to the floor and begs for mercy!"))
	body.fall_down(ENTERPRISE_HAND_FLOOR_TIME)
	change_mood(-1)
	enterprise.raise_alarm(attacker)

/datum/enterprise
	var/alist/offenders = alist()

/datum/enterprise/proc/get_offenders()
	var/list/mob/living/carbon/human/found = list()
	var/alist/current = alist()
	for(var/datum/weakref/offender_ref as anything in offenders)
		var/mob/living/carbon/human/offender = offender_ref.resolve()
		if(offender && world.time < offenders[offender_ref])
			current[offender_ref] = offenders[offender_ref]
			found += offender
	offenders = current
	return found

/datum/enterprise/proc/raise_alarm(mob/living/offender)
	. = FALSE
	if(ishuman(offender))
		offenders[WEAKREF(offender)] = world.time + ENTERPRISE_OFFENDER_TIME
	for(var/datum/enterprise_hand/bouncer/hand in hands)
		if(hand.hurry())
			. = TRUE

/datum/enterprise_chore
	var/id = "work"
	var/datum/enterprise_hand/hand
	var/mob/living/simple_animal/enterprise_folk/worker/worker
	var/atom/spot
	var/near = FALSE
	var/duration = 3 SECONDS
	var/effort = 2
	var/fixed_time = FALSE
	var/started = FALSE
	var/done_at = 0

/datum/enterprise_chore/New(datum/enterprise_hand/hand)
	src.hand = hand

/datum/enterprise_chore/Destroy()
	if(worker?.chore == src)
		worker.chore = null
	worker = null
	hand = null
	spot = null
	return ..()

/datum/enterprise_chore/proc/take()
	return

/datum/enterprise_chore/proc/give_up()
	return

/datum/enterprise_chore/proc/is_possible()
	return TRUE

/datum/enterprise_chore/proc/get_spot()
	return spot

/datum/enterprise_chore/proc/work()
	if(!started)
		started = TRUE
		done_at = world.time + (fixed_time ? duration : duration * hand.get_pace())
		if(!begin())
			qdel(src)
			return
	if(world.time < done_at)
		keep()
		return
	hand.spend_energy(effort)
	if(finish() && !QDELETED(src))
		qdel(src)

/datum/enterprise_chore/proc/begin()
	return TRUE

/datum/enterprise_chore/proc/keep()
	return

/datum/enterprise_chore/proc/finish()
	return TRUE

/datum/enterprise_chore/rest
	id = "rest"
	duration = 1 HOURS
	fixed_time = TRUE
	effort = 0
	var/obj/structure/bed/bunk

/datum/enterprise_chore/rest/take()
	worker.remark(ENTERPRISE_WORK_LINE_TIRED)

/datum/enterprise_chore/rest/is_possible()
	hand.settle_energy()
	return hand.resting

/datum/enterprise_chore/rest/get_spot()
	if(!spot)
		spot = hand.get_bed()
	return spot

/datum/enterprise_chore/rest/begin()
	bunk = locate() in get_turf(worker)
	if(bunk && !length(bunk.buckled_mobs))
		bunk.buckle_mob(worker, TRUE)
	return TRUE

/datum/enterprise_chore/rest/Destroy()
	if(bunk && worker?.buckled == bunk)
		bunk.unbuckle_mob(worker, TRUE)
	bunk = null
	return ..()

/datum/enterprise_hand/proc/find_chore()
	if(settle_energy() <= ENTERPRISE_HAND_WEARY)
		resting = TRUE
	return resting ? new /datum/enterprise_chore/rest(src) : null
