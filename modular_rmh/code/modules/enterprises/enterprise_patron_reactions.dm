/mob/living/simple_animal/enterprise_patron
	var/attacked_at = 0
	var/next_look = 0
	var/slipping = FALSE
	var/slip_stay = 0
	var/datum/weakref/avoided_seating
	var/static/list/reaction_lines = list(
		ENTERPRISE_PATRON_LINE_SCARED = list(
			"Stop sneaking around! You are scaring me! / Хватит тут красться! Ты меня пугаешь!",
		),
		ENTERPRISE_PATRON_LINE_BUSY = list(
			"Not now, I am busy.",
			"Later, friend. I am in the middle of something.",
		),
		ENTERPRISE_PATRON_LINE_ASIDE = list(
			"Pardon me. I shall find another seat.",
			"Am I in the way? I will move along.",
		),
	)

/mob/living/simple_animal/enterprise_patron/proc/remark_reaction(kind)
	var/list/choices = reaction_lines[kind]
	if(length(choices))
		remarks += pick(choices)

/mob/living/simple_animal/enterprise_patron/proc/restart_goal()
	goal_stage = ENTERPRISE_PATRON_STAGE_SEEK
	stay_until = 0
	walk_until = 0
	stop_walking()
	leave_seat()
	free_table()
	enterprise?.guests_changed()

/mob/living/simple_animal/enterprise_patron/set_last_attacker(mob/living/attacker)
	. = ..()
	if(attacker)
		attacked_at = world.time
		get_manhandled(attacker)

/mob/living/simple_animal/enterprise_patron/attack_hand(mob/living/user, list/modifiers)
	if(user.used_intent?.type == INTENT_HARM && !HAS_TRAIT(user, TRAIT_PACIFISM))
		set_last_attacker(user)
	else if(user.used_intent?.type == INTENT_DISARM || user.used_intent?.type == INTENT_GRAB)
		get_manhandled(user, FALSE)
	return ..()

/mob/living/simple_animal/enterprise_patron/proc/get_killer()
	if(!attacked_at || world.time > attacked_at + ENTERPRISE_MURDER_BLAME_TIME)
		return null
	var/mob/living/carbon/human/killer = lastattacker_weakref?.resolve()
	if(!istype(killer) || QDELETED(killer) || !killer.mind?.key)
		return null
	return killer

/datum/enterprise/proc/report_death(mob/living/simple_animal/enterprise_patron/victim)
	if(!contains(victim))
		return FALSE
	var/mob/living/carbon/human/killer = victim.get_killer()
	if(killer && !can_identify(killer))
		killer = null
	var/mob/living/witness = killer ? find_witness(victim, killer) : null
	if(!witness)
		note_chronicle("guest_killed", list("guest" = victim.guest_kind))
		return FALSE
	brand_murderer(killer)
	note_chronicle("guest_killed", list("guest" = victim.guest_kind, "killer" = killer.real_name))
	log_game("[name]: [key_name(killer)] killed [victim.name] in sight of [key_name(witness)] and is now wanted as a murderer.")
	var/russian = get_preferred_ui_language(killer) == "ru"
	to_chat(killer, span_boldwarning(russian ? "Убийство видели. Теперь моё лицо висит на доске розыска с припиской «убийца»." : "Someone saw the killing. My face is on the wanted posters now, marked as a murderer."))
	return TRUE

/datum/enterprise/proc/can_identify(mob/living/carbon/human/killer)
	if(HAS_TRAIT(killer, TRAIT_FACELESS) || is_exempt_from_outlaw_decree(killer))
		return FALSE
	if(killer.rogue_sneaking || killer.alpha <= ENTERPRISE_PATRON_VISIBLE_ALPHA)
		return FALSE
	return killer.get_face_name(null, null, FALSE) == killer.real_name

/datum/enterprise/proc/find_witness(mob/living/victim, mob/living/killer)
	var/turf/scene = get_turf(killer)
	if(!scene)
		return null
	var/lit = scene.get_lumcount() >= ENTERPRISE_PATRON_SEE_LIGHT
	for(var/mob/living/watcher in viewers(ENTERPRISE_PATRON_SIGHT_RANGE, scene))
		if(watcher == killer || watcher == victim || watcher.stat != CONSCIOUS || watcher.is_blind())
			continue
		if(!watcher.client && !ishuman(watcher) && !istype(watcher, /mob/living/simple_animal/enterprise_patron))
			continue
		if((lit || get_dist(watcher, scene) <= 1) && watcher.can_see_cone(killer))
			return watcher
	return null

GLOBAL_LIST_EMPTY(enterprise_murderers)

/datum/enterprise/proc/brand_murderer(mob/living/carbon/human/killer)
	GLOB.outlawed_players |= killer.real_name
	GLOB.enterprise_murderers |= killer.real_name

/obj/structure/fluff/walldeco/wantedposter/collect_outlaws()
	. = ..()
	GLOB.enterprise_murderers &= GLOB.outlawed_players
	for(var/list/card as anything in .)
		if(card["name"] in GLOB.enterprise_murderers)
			card["reason"] = card["reason"] ? "[ENTERPRISE_MURDER_REASON]. [card["reason"]]" : ENTERPRISE_MURDER_REASON

/mob/living/simple_animal/enterprise_patron/proc/can_take_fright()
	return !leaving && stat == CONSCIOUS && get_goal() != ENTERPRISE_PATRON_GOAL_ROOM

/mob/living/simple_animal/enterprise_patron/proc/find_sneaker()
	var/turf/here = get_turf(src)
	if(!here)
		return null
	for(var/mob/living/sneaker in GLOB.player_list)
		if(sneaker.z != here.z || sneaker.stat != CONSCIOUS || sneaker.m_intent != MOVE_INTENT_SNEAK)
			continue
		if(sneaker.rogue_sneaking || sneaker.alpha <= ENTERPRISE_PATRON_VISIBLE_ALPHA || get_dist(here, sneaker) > ENTERPRISE_PATRON_SIGHT_RANGE)
			continue
		var/datum/enterprise_room/place = enterprise.get_room(sneaker)
		if(place?.template?.seats_patrons && (src in viewers(ENTERPRISE_PATRON_SIGHT_RANGE, sneaker)))
			return sneaker
	return null

/mob/living/simple_animal/enterprise_patron/proc/take_fright(mob/living/sneaker)
	remark_reaction(ENTERPRISE_PATRON_LINE_SCARED)
	enterprise.note_chronicle("guest_scared", list("guest" = guest_kind))
	end_order()
	stop_slipping()
	if(lodging || (ENTERPRISE_PATRON_GOAL_ROOM in goals))
		goals = list(ENTERPRISE_PATRON_GOAL_ROOM)
		restart_goal()
	else
		start_leaving()
	setDir(get_dir(src, sneaker))

/datum/ai_planning_subtree/enterprise_patron_watch/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/simple_animal/enterprise_patron/patron = controller.pawn
	if(!istype(patron) || !patron.enterprise || world.time < patron.next_look || !patron.can_take_fright())
		return
	patron.next_look = world.time + ENTERPRISE_PATRON_LOOK_TIME
	var/mob/living/sneaker = patron.find_sneaker()
	if(!sneaker)
		return
	patron.take_fright(sneaker)
	return SUBTREE_RETURN_FINISH_PLANNING

/mob/living/simple_animal/enterprise_patron/examine(mob/user)
	. = ..()
	if(enterprise && stat == CONSCIOUS && isliving(user) && user != src)
		var/russian = get_preferred_ui_language(user) == "ru"
		. += span_info(get_standing_text(russian))
		var/temper = get_temper_text(russian)
		if(temper)
			. += span_warning(temper)
		var/wish = meal_order?.get_wish_text(russian)
		if(wish)
			. += span_notice(wish)
		. += "<a href='byond://?src=[REF(src)];enterprise_aside=1'>[russian ? "Попросить отойти" : "Ask to step aside"]</a>"
		if(enterprise.is_staff(user))
			. += "<a href='byond://?src=[REF(src)];enterprise_out=1'>[russian ? "Выставить за дверь" : "Show the door"]</a>"

/mob/living/simple_animal/enterprise_patron/Topic(href, href_list)
	. = ..()
	if(!enterprise || stat != CONSCIOUS)
		return
	var/mob/living/asker = usr
	if(!istype(asker) || asker == src || asker.stat != CONSCIOUS || asker.z != z)
		return
	if(get_dist(asker, src) > ENTERPRISE_PATRON_ASIDE_REACH || !can_see(asker, src, ENTERPRISE_PATRON_ASIDE_REACH))
		if(href_list["enterprise_answer"])
			to_chat(asker, span_warning(get_preferred_ui_language(asker) == "ru" ? "До гостя слишком далеко." : "The guest is too far away."))
		return
	if(href_list["enterprise_aside"])
		enterprise.ask_aside(src, asker)
	else if(href_list["enterprise_out"])
		enterprise.show_out(src, asker)
	else if(href_list["enterprise_answer"])
		proposal?.answer(asker, href_list["enterprise_answer"] == "yes")

/datum/enterprise
	var/alist/aside_asked = alist()

/datum/enterprise/proc/ask_aside(mob/living/simple_animal/enterprise_patron/patron, mob/living/asker)
	var/key = asker.ckey
	if(!key)
		return FALSE
	var/russian = get_preferred_ui_language(asker) == "ru"
	var/ready_at = aside_asked[key]
	if(ready_at && world.time < ready_at)
		var/seconds = CEILING((ready_at - world.time) / (1 SECONDS), 1)
		to_chat(asker, span_warning(russian ? "Просить отойти можно раз в минуту. Подождать ещё [seconds] с." : "I can only ask someone to step aside once a minute. [seconds] s to wait."))
		return FALSE
	aside_asked[key] = world.time + ENTERPRISE_PATRON_ASIDE_COOLDOWN
	asker.visible_message(span_notice("[asker] asks [patron] to step aside."), span_notice(russian ? "Я прошу посетителя отойти." : "I ask [patron] to step aside."))
	return patron.step_aside()

/mob/living/simple_animal/enterprise_patron/proc/step_aside()
	if(leaving || meal_order)
		remark_reaction(ENTERPRISE_PATRON_LINE_BUSY)
		return FALSE
	remark_reaction(ENTERPRISE_PATRON_LINE_ASIDE)
	var/wants_room = lodging || (ENTERPRISE_PATRON_GOAL_ROOM in goals)
	avoided_seating = table_set ? WEAKREF(table_set) : null
	end_order()
	goals = wants_room ? list(ENTERPRISE_PATRON_GOAL_TABLE, ENTERPRISE_PATRON_GOAL_ROOM) : list(ENTERPRISE_PATRON_GOAL_TABLE)
	slip_stay = rand(ENTERPRISE_PATRON_ASIDE_STAY_MIN, ENTERPRISE_PATRON_ASIDE_STAY_MAX)
	restart_goal()
	start_slipping()
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/start_slipping()
	slipping = TRUE
	pass_flags |= PASSMOB

/mob/living/simple_animal/enterprise_patron/proc/stop_slipping()
	if(!slipping)
		return
	slipping = FALSE
	if(!(initial(pass_flags) & PASSMOB))
		pass_flags &= ~PASSMOB
