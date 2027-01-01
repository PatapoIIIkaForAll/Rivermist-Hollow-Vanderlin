/datum/enterprise_check/arrivals
	name = "Who comes and when"
	name_ru = "Кто и когда приходит"
	needs = list("guest_kinds")
	var/searching = FALSE
	var/turf/place_found

/datum/enterprise_check/arrivals/conduct()
	var/mob/living/carbon/human/owner = stage.hire_owner()
	for(var/index in 1 to ENTERPRISE_GUEST_CALLS)
		CHECK_THAT(use(enterprise, owner, "call_guest"), "The call [index] of the day did not work")
	CHECK_SAME(length(enterprise.patrons), ENTERPRISE_GUEST_CALLS, "The guests who were called")
	use(enterprise, owner, "call_guest")
	CHECK_SAME(length(enterprise.patrons), ENTERPRISE_GUEST_CALLS, "The guests after a call too many")
	clear_guests()
	enterprise.start_guest_day()
	clear_guests()
	CHECK_SAME(enterprise.guest_calls_left, ENTERPRISE_GUEST_CALLS, "The calls of a new day")
	enterprise.morning_guest_due = TRUE
	enterprise.morning_guest_kind = null
	var/mob/living/simple_animal/enterprise_patron/early = enterprise.admit_morning_guest()
	CHECK_THAT(early && !early.leaving, "The morning guest has not come")
	CHECK_SAME(enterprise.morning_guest_kind, early?.guest_kind, "The kind of the morning guest")
	CHECK_THAT(!enterprise.morning_guest_due && !enterprise.morning_guest_locked, "The morning guest is still awaited")
	clear_guests()
	lock_ways(TRUE)
	CHECK_THAT(isnull(enterprise.get_entrance_turf(TRUE)), "A locked house is open")
	use(enterprise, owner, "call_guest")
	CHECK_SAME(length(enterprise.patrons), 0, "The guests called to a locked house")
	CHECK_SAME(enterprise.guest_calls_left, ENTERPRISE_GUEST_CALLS, "The calls after calling to a locked house")
	var/mob/living/simple_animal/enterprise_patron/turned = enterprise.admit_morning_guest()
	CHECK_THAT(turned?.leaving && enterprise.morning_guest_locked, "The morning guest was not turned away by a locked door")
	clear_guests()
	lock_ways(FALSE)
	var/list/seen = list()
	for(var/attempt in 1 to 300)
		seen |= enterprise.pick_guest_type()
	for(var/patron_type in seen)
		CHECK_THAT(enterprise.get_guest_weight(patron_type, enterprise.get_renown()) > 0, "[patron_type] comes to a house it should avoid")
	for(var/patron_type in enterprise.guest_kinds)
		var/mob/living/simple_animal/enterprise_patron/guest = invite(patron_type)
		CHECK_THAT(guest && guest.type == patron_type && length(guest.overlays), "[patron_type] comes undressed")
		check_lines(guest)
		guest?.leave()
	check_crowded_door()
	for(var/goal in list(ENTERPRISE_PATRON_GOAL_TABLE, ENTERPRISE_PATRON_GOAL_BAR))
		check_survey_on_the_way(goal)
	check_leaving_on_the_way()
	check_seated_on_the_way()

/datum/enterprise_check/arrivals/proc/check_crowded_door()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_BAR))
	CHECK_NEEDED(guest, "Nobody has come to the crowded door")
	var/list/mob/living/carbon/human/crowd = list()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(guest, direction)
		if(beside && !beside.density)
			crowd += stage.hire(null, beside)
	CHECK_THAT(length(crowd), "There is nobody around the guest")
	CHECK_THAT(enterprise.find_seating(TRUE, enterprise.get_claimed_seats(guest), guest), "A guest sees no place at the bar because of the people around")
	CHECK_THAT(!(guest.pass_flags & PASSMOB), "A guest goes through people after looking for a place")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_settled), guest), 45 SECONDS), "A guest is still on the way through the people: [guest.goal_stage] at [AREACOORD(guest)]")
	CHECK_THAT(!QDELETED(guest) && !guest.leaving && guest.get_goal() == ENTERPRISE_PATRON_GOAL_BAR, "A guest has given up the bar because of the people around")
	for(var/mob/living/carbon/human/bystander as anything in crowd)
		stage.dismiss(bystander)
	if(!QDELETED(guest))
		guest.leave()

/datum/enterprise_check/arrivals/proc/check_survey_on_the_way(goal)
	var/mob/living/simple_animal/enterprise_patron/guest = start_search(goal)
	CHECK_NEEDED(guest, "Nobody has come to look for a place")
	enterprise.survey()
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_looked))), "A guest is still looking for the [goal]")
	CHECK_THAT(place_found, "A guest found no [goal] because the rooms were looked over again on the way")
	CHECK_SAME(!!guest.table_set, goal == ENTERPRISE_PATRON_GOAL_TABLE, "Whether the guest who looked for the [goal] holds a table")
	check_integrity()
	guest.leave()

/datum/enterprise_check/arrivals/proc/check_leaving_on_the_way()
	var/mob/living/simple_animal/enterprise_patron/guest = start_search(ENTERPRISE_PATRON_GOAL_TABLE)
	CHECK_NEEDED(guest, "Nobody has come to change their mind")
	guest.start_leaving()
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_looked))), "A guest who is leaving is still looking for a table")
	CHECK_THAT(!place_found && !guest.table_set, "A guest who is leaving has taken a table")
	check_integrity()
	guest.leave()

/datum/enterprise_check/arrivals/proc/check_seated_on_the_way()
	var/mob/living/simple_animal/enterprise_patron/guest = start_search(ENTERPRISE_PATRON_GOAL_BAR, TRUE)
	CHECK_NEEDED(guest, "Nobody has come to be seated by hand")
	CHECK_THAT(settle(guest), "A guest who is still looking for a place cannot be seated")
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(has_looked))), "A guest who has sat down is still looking for a place")
	CHECK_SAME(guest.goal_stage, ENTERPRISE_PATRON_STAGE_STAY, "What a guest does who sat down before the search was over")
	guest.leave()

/datum/enterprise_check/arrivals/proc/start_search(goal, whole = FALSE)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(goal))
	if(!guest)
		return null
	guest.ai_controller.set_ai_status(AI_STATUS_OFF)
	place_found = null
	start_slowly(CALLBACK(src, PROC_REF(look_for_place), guest, whole))
	CHECK_THAT(searching, "The way to the [goal] is found at once, nothing can happen meanwhile")
	return guest

/datum/enterprise_check/arrivals/proc/look_for_place(mob/living/simple_animal/enterprise_patron/guest, whole)
	var/datum/ai_planning_subtree/enterprise_patron/plan = get_plan(guest)
	searching = TRUE
	if(whole)
		plan.SelectBehaviors(guest.ai_controller, 1)
	else
		place_found = plan.find_target(guest)
	searching = FALSE

/datum/enterprise_check/arrivals/proc/has_looked()
	return !searching

/datum/enterprise_check/arrivals/proc/has_settled(mob/living/simple_animal/enterprise_patron/guest)
	return QDELETED(guest) || guest.leaving || guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY

/datum/enterprise_check/arrivals/proc/check_lines(mob/living/simple_animal/enterprise_patron/guest)
	if(!guest)
		return
	for(var/kind in list(ENTERPRISE_FRIGHT_FIGHT, ENTERPRISE_FRIGHT_THEFT, ENTERPRISE_FRIGHT_KILL, ENTERPRISE_FRIGHT_DEATH))
		CHECK_THAT(length(guest.get_alarm_lines(kind)), "[guest.type] has nothing to shout for [kind]")
	for(var/datum/enterprise_order/order_type as anything in subtypesof(/datum/enterprise_order))
		CHECK_THAT(length(guest.get_lines(initial(order_type.thanks_line))), "[order_type] has no words of thanks")
		CHECK_THAT(length(guest.get_lines(initial(order_type.late_line))), "[order_type] has no words for a late order")

/datum/enterprise_check/proc/clear_guests()
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in enterprise.patrons.Copy())
		guest.leave()

/datum/enterprise_check/proc/lock_ways(locked)
	enterprise.get_entrance_turf()
	for(var/datum/weakref/door_ref as anything in enterprise.exit_doors)
		var/obj/structure/door/door = door_ref.resolve()
		if(!door)
			continue
		if(locked)
			door.lock()
		else
			door.unlock()

/datum/enterprise_check/routes
	name = "The whole way of every kind of guest"
	name_ru = "Весь путь гостя каждого вида"
	needs = list("guest_kinds")
	place = CHECK_ON_POLYGON | CHECK_ON_PREMISES
	slow = TRUE
	var/group_size = 3
	var/step_limit = 45 SECONDS

/datum/enterprise_check/routes/conduct()
	lock_ways(FALSE)
	var/list/waiting = enterprise.guest_kinds.Copy()
	while(length(waiting))
		var/list/group = waiting.Copy(1, min(length(waiting), group_size) + 1)
		waiting -= group
		walk_group(group)

/datum/enterprise_check/routes/proc/walk_group(list/group)
	var/list/mob/living/simple_animal/enterprise_patron/guests = list()
	var/list/wanted = list()
	var/list/reached = list()
	var/list/said = list()
	var/steps = 0
	for(var/patron_type in group)
		var/mob/living/simple_animal/enterprise_patron/guest = invite(patron_type)
		if(!CHECK_THAT(guest, "[patron_type] could not come"))
			continue
		guest.guest_mood = ENTERPRISE_MOOD_GREAT
		guests += guest
		wanted["[patron_type]"] = length(guest.goals)
		steps = max(steps, length(guest.goals))
	for(var/step in 1 to steps)
		CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(have_arrived), guests), step_limit), "Somebody is still on the way: [describe_late(guests)]")
		for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
			if(QDELETED(guest) || guest.leaving)
				continue
			said["[guest.type]"] += " [guest.get_goal()]:[guest.goal_stage]@[AREACOORD(guest)] [json_encode(guest.remarks)]"
			if(check_arrival(guest))
				reached["[guest.type]"]++
			guest.abandon_order()
			guest.next_goal()
	CHECK_THAT(wait_until(CALLBACK(src, PROC_REF(have_left), guests), step_limit), "Somebody has not left: [describe_late(guests)]")
	for(var/patron_type in wanted)
		CHECK_SAME(reached[patron_type] || 0, wanted[patron_type], "The places [patron_type] has been to ([said[patron_type]])")
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(!QDELETED(guest))
			guest.leave()

/datum/enterprise_check/routes/proc/have_arrived(list/guests)
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(!QDELETED(guest) && !guest.leaving && length(guest.goals) && guest.goal_stage != ENTERPRISE_PATRON_STAGE_STAY)
			return FALSE
	return TRUE

/datum/enterprise_check/routes/proc/have_left(list/guests)
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(!QDELETED(guest))
			return FALSE
	return TRUE

/datum/enterprise_check/routes/proc/describe_late(list/guests)
	var/list/parts = list()
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(!QDELETED(guest))
			parts += "[guest.name] ([guest.get_goal() || "nothing"], [guest.goal_stage]) at [AREACOORD(guest)]"
	return jointext(parts, "; ")

/datum/enterprise_check/routes/proc/check_arrival(mob/living/simple_animal/enterprise_patron/guest)
	var/goal = guest.get_goal()
	if(!goal || guest.goal_stage != ENTERPRISE_PATRON_STAGE_STAY)
		return FALSE
	CHECK_THAT(enterprise.contains(guest), "[guest.name] has settled outside the house")
	switch(goal)
		if(ENTERPRISE_PATRON_GOAL_BAR)
			CHECK_THAT(istype(guest.buckled, /obj/structure/chair), "[guest.name] stands at the bar")
			CHECK_THAT(guest.meal_order?.drink_type, "[guest.name] came to the bar and wants nothing")
		if(ENTERPRISE_PATRON_GOAL_TABLE, ENTERPRISE_PATRON_GOAL_ORDER)
			CHECK_THAT(istype(guest.buckled, /obj/structure/chair) && guest.table_set, "[guest.name] has no seat at a table")
		if(ENTERPRISE_PATRON_GOAL_ROOM)
			CHECK_THAT(istype(guest.buckled, /obj/structure/bed) && guest.lodging, "[guest.name] has no bed")
	if(goal == ENTERPRISE_PATRON_GOAL_ORDER)
		CHECK_THAT(guest.meal_order?.state == ENTERPRISE_ORDER_STATE_WAIT, "[guest.name] sits at the table without an order")
	var/list/shown = guest.get_guest_data()
	CHECK_THAT(shown["place"], "The book does not know where [guest.name] is")
	return TRUE

/datum/enterprise_check/moods
	name = "Moods, purses and tips"
	name_ru = "Настроение, кошельки и чаевые"
	needs = list("guest_kinds")

/datum/enterprise_check/moods/conduct()
	for(var/patron_type in enterprise.guest_kinds)
		var/mob/living/simple_animal/enterprise_patron/guest = enterprise.summon_patron(patron_type, enterprise.get_entrance_turf())
		var/list/limits = enterprise.purses[guest.guest_status + 1]
		CHECK_THAT(guest.purse >= limits[1] && guest.purse <= limits[2], "The purse of [patron_type] holds [guest.purse]")
		check_ladder(guest)
		guest.leave()
	check_day_and_music()
	check_throws()
	check_tips()

/datum/enterprise_check/moods/proc/check_ladder(mob/living/simple_animal/enterprise_patron/guest)
	guest.guest_mood = ENTERPRISE_MOOD_NEUTRAL
	CHECK_THAT(guest.change_mood(1, ENTERPRISE_MOOD_CAUSE_MUSIC) && guest.guest_mood == 1 && guest.mood_cause == ENTERPRISE_MOOD_CAUSE_MUSIC, "The mood does not rise")
	guest.change_mood(5)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_GREAT, "The best mood")
	CHECK_THAT(!guest.change_mood(1), "The mood rises above the best")
	for(var/mood in ENTERPRISE_MOOD_AGGRESSIVE to ENTERPRISE_MOOD_GREAT)
		guest.guest_mood = mood
		check_texts(guest.get_standing_text(FALSE), guest.get_standing_text(TRUE), "The mood [mood]")
	guest.guest_mood = ENTERPRISE_MOOD_AGGRESSIVE
	CHECK_THAT(guest.change_mood(-1) && guest.leaving, "A guest at the end of patience stays")
	CHECK_THAT(!guest.change_mood(1), "The mood of a leaving guest changes")

/datum/enterprise_check/moods/proc/check_day_and_music()
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	guest.guest_mood = ENTERPRISE_MOOD_AGGRESSIVE
	guest.drunkenness = ENTERPRISE_DRUNK
	guest.purse = 0
	guest.start_day()
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_AGGRESSIVE + 1, "The mood after a night")
	CHECK_SAME(guest.drunkenness, 0, "The drunkenness after a night")
	CHECK_THAT(guest.purse > 0, "The purse is not filled again in the morning")
	var/mob/living/carbon/human/musician = stage.hire(null, guest)
	enterprise.play_to_guests(musician)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_AGGRESSIVE + 2, "The mood after music")
	enterprise.play_to_guests(musician)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_AGGRESSIVE + 2, "The mood after more music")
	guest.leave()

/datum/enterprise_check/moods/proc/check_throws()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	var/mob/living/carbon/human/thrower = stage.hire(null, stage.get_spot_by(guest))
	guest.guest_mood = ENTERPRISE_MOOD_GREAT
	SSenterprises.note_throw(get_turf(guest), thrower, FALSE)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_GREAT - 1, "The mood after crockery was thrown nearby")
	SSenterprises.note_throw(get_turf(guest), thrower, FALSE)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_GREAT - 1, "The mood after a second throw at once")
	COOLDOWN_RESET(guest, throw_cooldown)
	SSenterprises.note_throw(get_turf(guest), thrower, TRUE)
	CHECK_SAME(guest.guest_mood, ENTERPRISE_MOOD_GREAT - 3, "The mood after a drink was spilled nearby")
	CHECK_THAT(has_chronicle("guest_upset"), "The throw is not in the chronicle")
	guest.leave()

/datum/enterprise_check/moods/proc/check_tips()
	var/mob/living/simple_animal/enterprise_patron/guest = invite()
	for(var/mood in ENTERPRISE_MOOD_AGGRESSIVE to ENTERPRISE_MOOD_GREAT)
		guest.guest_mood = mood
		var/tips = 0
		for(var/attempt in 1 to 200)
			var/tip = enterprise.roll_tip(guest, 100)
			CHECK_THAT(tip == 0 || tip == enterprise.get_mood_entry(enterprise.tip_sizes, mood), "A tip of [tip] from a hundred in the mood [mood]")
			tips += tip
		CHECK_THAT((tips > 0) == (enterprise.get_mood_entry(enterprise.tip_chances, mood) > 0), "The tips in the mood [mood] come to [tips]")
	CHECK_SAME(enterprise.roll_tip(guest, 0), 0, "The tip of a guest who paid nothing")
	guest.purse = 30
	CHECK_SAME(guest.spend(50), 30, "The payment above the purse")
	CHECK_SAME(guest.purse, 0, "The purse after the payment")
	guest.leave()

/datum/enterprise_check/manners
	name = "Asking aside, fright and other manners"
	name_ru = "Просьба отойти, испуг и прочие манеры"
	needs = list("guest_kinds")

/datum/enterprise_check/manners/conduct()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	var/mob/living/carbon/human/asker = stage.hire(null, stage.get_spot_by(guest))
	var/list/lines = guest.examine(asker)
	CHECK_THAT(length(lines), "There is nothing to see in a guest")
	var/datum/enterprise_seating/former = guest.table_set
	CHECK_THAT(enterprise.ask_aside(guest, asker), "The guest does not step aside")
	CHECK_THAT(guest.slipping && !guest.buckled && guest.get_goal() == ENTERPRISE_PATRON_GOAL_TABLE, "The guest who was asked aside stays")
	CHECK_THAT(settle(guest) && guest.table_set != former, "The guest came back to the same table")
	CHECK_THAT(!enterprise.ask_aside(guest, asker), "A guest can be asked aside again at once")
	guest.leave()
	check_fright()

/datum/enterprise_check/manners/proc/check_fright()
	var/mob/living/simple_animal/enterprise_patron/guest = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(guest), "The guest has not sat down")
	var/mob/living/carbon/human/sneaker = stage.hire(null, stage.get_spot_by(guest))
	GLOB.player_list |= sneaker
	sneaker.m_intent = MOVE_INTENT_WALK
	CHECK_THAT(!guest.find_sneaker(), "The guest is afraid of someone who walks")
	sneaker.m_intent = MOVE_INTENT_SNEAK
	CHECK_SAME(guest.find_sneaker(), sneaker, "The sneaker the guest sees")
	sneaker.m_intent = MOVE_INTENT_WALK
	var/mob/living/carbon/human/worker = stage.hire(stage.get_staff_job(), stage.get_spot_by(guest))
	GLOB.player_list |= worker
	worker.m_intent = MOVE_INTENT_SNEAK
	CHECK_THAT(!guest.find_sneaker(), "The guest is afraid of a worker of the house")
	stage.dismiss(worker)
	enterprise.sneak_warnings = alist()
	sneaker.m_intent = MOVE_INTENT_SNEAK
	for(var/number in 1 to ENTERPRISE_SNEAK_WARNINGS)
		enterprise.sneak_calm_until = 0
		guest.remarks.Cut()
		CHECK_THAT(!guest.notice_sneaker(sneaker) && !guest.leaving, "The guest runs away after [number - 1] warnings")
		CHECK_THAT(length(guest.remarks), "The guest does not ask the sneaker to stop, warning [number]")
		CHECK_THAT(enterprise.sneak_calm_until > world.time, "The sneaker has no time to stop after the warning [number]")
	enterprise.sneak_calm_until = 0
	CHECK_THAT(guest.notice_sneaker(sneaker) && guest.leaving, "A frightened guest stays")
	CHECK_THAT(enterprise.sneak_calm_until > world.time, "One sneaker empties the whole hall")
	CHECK_THAT(has_chronicle("guest_scared"), "The fright is not in the chronicle")
	GLOB.player_list -= sneaker
	guest.leave()

/datum/enterprise_check/murder
	name = "Murder of a guest"
	name_ru = "Убийство гостя"
	needs = list("guest_kinds")

/datum/enterprise_check/murder/conduct()
	var/mob/living/simple_animal/enterprise_patron/victim = invite(goals = list(ENTERPRISE_PATRON_GOAL_ROOM))
	CHECK_NEEDED(settle(victim), "The guest has not settled in")
	var/datum/enterprise_room/room = victim.lodging
	victim.death()
	CHECK_THAT(victim.stat == DEAD && !(victim in enterprise.patrons), "A dead guest is still listed")
	CHECK_THAT(!room.get_patron(), "A dead guest still holds the room")
	CHECK_THAT(has_chronicle("guest_killed"), "The death is not in the chronicle")
	qdel(victim)
	var/mob/living/simple_animal/enterprise_patron/second = invite(goals = list(ENTERPRISE_PATRON_GOAL_TABLE))
	CHECK_NEEDED(settle(second), "The second guest has not sat down")
	var/turf/spot = stage.get_spot_by(second)
	var/mob/living/carbon/human/killer = stage.hire(null, spot)
	var/mob/living/carbon/human/witness = stage.hire(null, spot)
	witness.setDir(get_dir(witness, second) || SOUTH)
	var/was_outlawed = (killer.real_name in GLOB.outlawed_players)
	second.set_last_attacker(killer)
	CHECK_SAME(second.get_killer(), killer, "The one blamed for the death")
	var/seen = enterprise.find_witness(second, killer)
	CHECK_THAT(seen, "Someone right next to the killer has seen nothing")
	second.death()
	if(seen && enterprise.can_identify(killer))
		CHECK_THAT(killer.real_name in GLOB.outlawed_players, "A murderer who was seen is not wanted")
		CHECK_SAME(GLOB.enterprise_wanted[killer.real_name], ENTERPRISE_MURDER_REASON, "The reason a murderer is wanted for")
	if(!was_outlawed)
		GLOB.outlawed_players -= killer.real_name
		GLOB.enterprise_wanted -= killer.real_name
	qdel(second)
