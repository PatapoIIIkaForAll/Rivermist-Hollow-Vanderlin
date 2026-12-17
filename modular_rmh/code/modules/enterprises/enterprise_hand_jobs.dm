/datum/enterprise_hand
	var/next_cleaning = 0

/datum/enterprise_hand/proc/pick_order(goal)
	var/list/datum/enterprise_order/ready = list()
	for(var/datum/enterprise_order/order as anything in enterprise.get_waiting_orders(goal))
		if(!order.is_free_for(src))
			continue
		if(order.can_be_filled())
			ready += order
		else if(!order.dish_type)
			order.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME
			body.remark(ENTERPRISE_WORK_LINE_EMPTY, order.drink_name)
	return enterprise.get_most_urgent(ready)

/datum/enterprise_hand/proc/find_cleaning(list/purposes, list/turf/only)
	if(world.time < next_cleaning)
		return null
	next_cleaning = world.time + ENTERPRISE_HAND_CLEAN_TIME
	if(!only)
		var/atom/movable/mess = enterprise.find_mess(purposes)
		return mess ? new /datum/enterprise_chore/clean(src, mess) : null
	for(var/turf/member as anything in only)
		for(var/obj/item/thing in member)
			if(enterprise.is_spent(thing))
				return new /datum/enterprise_chore/clean(src, thing)
	return null

/datum/enterprise_chore/clean
	id = "clean"
	near = TRUE
	duration = 4 SECONDS
	effort = 1
	var/atom/movable/mess

/datum/enterprise_chore/clean/New(datum/enterprise_hand/hand, atom/movable/mess)
	..()
	src.mess = mess
	spot = get_turf(mess)

/datum/enterprise_chore/clean/Destroy()
	mess = null
	return ..()

/datum/enterprise_chore/clean/is_possible()
	return !QDELETED(mess) && get_turf(mess) == spot

/datum/enterprise_chore/clean/give_up()
	hand.enterprise.hopeless_spots[spot] = world.time + ENTERPRISE_HOPELESS_TIME

/datum/enterprise_chore/clean/begin()
	worker.setDir(get_dir(worker, spot))
	worker.manual_emote("starts tidying up.")
	return TRUE

/datum/enterprise_chore/clean/finish()
	qdel(mess)
	return TRUE

/datum/enterprise_hand/barman
	role = "barman"
	role_ru = "бармен"
	looks_root = /obj/effect/mob_spawn/enterprise_guest/hand/barman
	wage = 20
	sells = list(ENTERPRISE_MENU_BAR, ENTERPRISE_MENU_KITCHEN)

/datum/enterprise_hand/barman/find_post()
	var/obj/structure/fake_machine/enterprise_ledger/ledger = length(enterprise.ledgers) ? enterprise.ledgers[1] : null
	var/turf/best
	var/best_rank = INFINITY
	for(var/turf/piece as anything in enterprise.get_bar_turfs())
		for(var/direction in GLOB.cardinals)
			var/turf/spot = get_step(piece, direction)
			if(!enterprise.is_free_floor(spot))
				continue
			var/rank = ledger ? get_dist(spot, ledger) : 0
			if(rank < best_rank)
				best = spot
				best_rank = rank
	return best

/datum/enterprise_hand/barman/find_chore()
	. = ..()
	if(.)
		return
	var/datum/enterprise_order/order = pick_order(ENTERPRISE_PATRON_GOAL_BAR)
	if(order)
		return new /datum/enterprise_chore/bar_order(src, order)
	return find_cleaning(null, enterprise.get_bar_turfs())

/datum/enterprise_chore/bar_order
	id = "serve"
	duration = 6 SECONDS
	var/datum/enterprise_order/order

/datum/enterprise_chore/bar_order/New(datum/enterprise_hand/hand, datum/enterprise_order/order)
	..()
	src.order = order
	order.hand_ref = WEAKREF(hand)
	spot = hand.get_home()

/datum/enterprise_chore/bar_order/Destroy()
	if(order)
		order.hand_ref = null
	order = null
	return ..()

/datum/enterprise_chore/bar_order/is_possible()
	return !QDELETED(order) && order.state == ENTERPRISE_ORDER_STATE_WAIT && order.is_tended()

/datum/enterprise_chore/bar_order/begin()
	worker.setDir(get_dir(worker, order.patron))
	worker.manual_emote("reaches for a clean mug.")
	return TRUE

/datum/enterprise_chore/bar_order/finish()
	var/list/obj/item/gathered = order.gather(worker)
	if(!length(gathered))
		order.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME
		return TRUE
	order.receive(worker, gathered)
	worker.visible_message(span_notice("[worker] slides the order along the counter to [order.patron]."))
	worker.remark(ENTERPRISE_WORK_LINE_SERVED)
	return TRUE

/datum/enterprise_hand/cook
	feature = ENTERPRISE_FEATURE_KITCHEN
	role = "cook"
	role_ru = "повар"
	looks_root = /obj/effect/mob_spawn/enterprise_guest/hand/cook
	wage = 25
	sells = list(ENTERPRISE_MENU_KITCHEN)

/datum/enterprise_hand/cook/find_post()
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.get_purpose() != ENTERPRISE_PURPOSE_KITCHEN)
			continue
		for(var/obj/stove as anything in room.get_interior(/obj/machinery/light/fueled/oven) + room.get_interior(/obj/machinery/light/fueled/hearth))
			for(var/direction in GLOB.cardinals)
				var/turf/spot = get_step(stove, direction)
				if(enterprise.is_free_floor(spot))
					return spot
	return null

/datum/enterprise_hand/cook/find_chore()
	. = ..()
	if(.)
		return
	var/datum/enterprise_cooking/cooking = enterprise.get_next_cooking(src)
	if(cooking)
		return new /datum/enterprise_chore/cook(src, cooking)
	return find_cleaning(list(ENTERPRISE_PURPOSE_KITCHEN))

/datum/enterprise_chore/cook
	id = "cook"
	duration = 45 SECONDS
	effort = 4
	var/datum/enterprise_cooking/cooking

/datum/enterprise_chore/cook/New(datum/enterprise_hand/hand, datum/enterprise_cooking/cooking)
	..()
	src.cooking = cooking
	cooking.cook_ref = WEAKREF(hand)
	spot = hand.get_home()

/datum/enterprise_chore/cook/Destroy()
	if(cooking)
		cooking.cook_ref = null
	cooking = null
	return ..()

/datum/enterprise_chore/cook/begin()
	var/datum/enterprise/enterprise = hand.enterprise
	if(!cooking.stocked && !enterprise.spend_from_book(enterprise.get_order_dish_price(cooking.dish_type)))
		var/datum/enterprise_order/order = cooking.order_ref?.resolve()
		if(order)
			order.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME
		if(!cooking.paid)
			enterprise.cook_queue -= cooking
		worker.next_search = world.time + ENTERPRISE_HAND_CLEAN_TIME
		worker.remark(ENTERPRISE_WORK_LINE_EMPTY, enterprise_name_of(cooking.dish_type))
		return FALSE
	cooking.stocked = TRUE
	enterprise.funds_changed()
	worker.manual_emote("starts cooking.")
	return TRUE

/datum/enterprise_chore/cook/finish()
	var/datum/enterprise/enterprise = hand.enterprise
	var/mob/customer = cooking.customer_ref?.resolve()
	var/obj/item/dish = new cooking.dish_type(enterprise.get_pass_turf() || get_turf(worker))
	enterprise.mark_houseware(dish)
	enterprise.cook_queue -= cooking
	cooking = null
	worker.remark(ENTERPRISE_WORK_LINE_COOKED, dish.name)
	if(customer)
		ADD_TRAIT(dish, TRAIT_ENTERPRISE_RESERVED, "house")
		to_chat(customer, span_notice("[get_preferred_ui_language(customer) == "ru" ? "Моё блюдо готово и ждёт на столе в кухне:" : "My dish is ready and waits on the kitchen table:"] [enterprise_shown_name(dish.type, customer)]."))
	enterprise.guests_changed()
	return TRUE

/datum/enterprise_hand/waitress
	role = "waitress"
	role_ru = "официантка"
	looks_root = /obj/effect/mob_spawn/enterprise_guest/hand/waitress
	wage = 15
	limit = 2
	sells = list(ENTERPRISE_MENU_KITCHEN, ENTERPRISE_MENU_BAR)
	var/list/datum/weakref/calls = list()
	var/list/call_words = list("waitress", "waiter", "официант")

/datum/enterprise_hand/waitress/find_post()
	return enterprise.find_hall_spot(enterprise.find_note_table(), 2, body)

/datum/enterprise_hand/waitress/find_chore()
	. = ..()
	if(.)
		return
	while(length(calls))
		var/datum/weakref/summoner_ref = calls[1]
		var/mob/living/carbon/human/summoner = summoner_ref.resolve()
		calls.Cut(1, 2)
		if(summoner && enterprise.contains(summoner))
			return new /datum/enterprise_chore/answer(src, summoner)
	var/datum/enterprise_order/order = pick_order(ENTERPRISE_PATRON_GOAL_ORDER)
	if(!order && !enterprise.count_on_duty("barman"))
		order = pick_order(ENTERPRISE_PATRON_GOAL_BAR)
	if(order)
		return new /datum/enterprise_chore/carry(src, order)
	return find_cleaning(list(ENTERPRISE_PURPOSE_SERVICE_HALL, ENTERPRISE_PURPOSE_TERRACE))

/datum/enterprise_hand/waitress/on_hear(mob/living/carbon/human/speaker, text)
	var/static/regex/gaps = regex(@"[\s.,!?;:()\x22]+", "g")
	var/lowered = LOWER_TEXT(text)
	var/own_name = splittext(LOWER_TEXT(name), " ")[1]
	var/called = (own_name in splittext(lowered, gaps))
	for(var/word in call_words)
		if(findtext(lowered, word))
			called = TRUE
	if(called)
		come_to(speaker)

/datum/enterprise_hand/waitress/proc/come_to(mob/living/carbon/human/summoner)
	if(!on_duty || resting || !body || !enterprise.contains(summoner) || get_dist(body, summoner) > ENTERPRISE_HAND_HEARING)
		return FALSE
	var/datum/weakref/summoner_ref = WEAKREF(summoner)
	if(summoner_ref in calls)
		return FALSE
	calls += summoner_ref
	body.next_search = 0
	return TRUE

/datum/enterprise/proc/call_waitress(mob/living/carbon/human/summoner)
	var/datum/enterprise_hand/waitress/nearest
	for(var/datum/enterprise_hand/waitress/hand in hands)
		if(!hand.on_duty || hand.resting || !hand.body || hand.body.z != summoner.z)
			continue
		if(!nearest || get_dist(hand.body, summoner) < get_dist(nearest.body, summoner))
			nearest = hand
	return nearest ? nearest.come_to(summoner) : FALSE

/datum/emote/living/snap/run_emote(mob/user, params, type_override, intentional, targetted)
	. = ..()
	if(. && intentional && ishuman(user))
		var/datum/enterprise/enterprise = SSenterprises.get_enterprise_at(user)
		enterprise?.call_waitress(user)

/datum/enterprise_chore/answer
	id = "answer"
	near = TRUE
	duration = 1 SECONDS
	effort = 1

/datum/enterprise_chore/answer/New(datum/enterprise_hand/hand, mob/living/carbon/human/summoner)
	..()
	spot = summoner

/datum/enterprise_chore/answer/is_possible()
	return !QDELETED(spot) && hand.enterprise.contains(spot)

/datum/enterprise_chore/answer/begin()
	worker.setDir(get_dir(worker, spot))
	worker.remark(ENTERPRISE_WORK_LINE_LISTEN)
	return TRUE

/datum/enterprise_chore/answer/finish()
	hand.offer_menu(spot)
	return TRUE

/datum/enterprise_chore/carry
	id = "serve"
	duration = 3 SECONDS
	var/datum/enterprise_order/order
	var/list/obj/item/gathered
	var/turf/table_stand

/datum/enterprise_chore/carry/New(datum/enterprise_hand/hand, datum/enterprise_order/order)
	..()
	src.order = order
	order.hand_ref = WEAKREF(hand)

/datum/enterprise_chore/carry/take()
	var/datum/enterprise/enterprise = hand.enterprise
	var/obj/item/dish = (order.dish_type && !order.find_served(FALSE)) ? enterprise.find_ready_dish(order.dish_type) : null
	spot = dish ? enterprise.get_note_stand(get_turf(dish), worker) : enterprise.find_bar_stand(worker)
	var/turf/table = order.get_nearest_spot()
	table_stand = table ? enterprise.get_note_stand(table, worker) : null
	if(!spot || !table_stand)
		order.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME

/datum/enterprise_chore/carry/Destroy()
	for(var/obj/item/thing as anything in gathered)
		if(!QDELETED(thing) && thing.loc == worker)
			thing.forceMove(get_turf(worker))
	gathered = null
	if(order)
		order.hand_ref = null
	order = null
	table_stand = null
	return ..()

/datum/enterprise_chore/carry/is_possible()
	return spot && table_stand && !QDELETED(order) && order.state == ENTERPRISE_ORDER_STATE_WAIT && order.is_tended()

/datum/enterprise_chore/carry/finish()
	if(gathered)
		worker.setDir(get_dir(worker, order.patron))
		order.receive(worker, gathered)
		worker.visible_message(span_notice("[worker] serves [order.patron]."))
		worker.remark(ENTERPRISE_WORK_LINE_SERVED)
		return TRUE
	gathered = order.gather(worker)
	if(!length(gathered))
		order.retry_at = world.time + ENTERPRISE_HAND_CLEAN_TIME
		return TRUE
	spot = table_stand
	started = FALSE
	return FALSE

/datum/enterprise_hand/bard
	role = "bard"
	role_ru = "бард"
	looks_root = /obj/effect/mob_spawn/enterprise_guest/hand/bard
	wage = 15
	var/instrument_type = /obj/item/instrument/lute
	var/song
	var/next_song = 0

/proc/enterprise_songs_of(instrument_type)
	var/static/list/known = list()
	if(!known[instrument_type])
		var/obj/item/instrument/sample = new instrument_type
		known[instrument_type] = sample.song_list.Copy()
		qdel(sample)
	return known[instrument_type]

/datum/enterprise_hand/bard/find_post()
	return enterprise.find_hall_spot(enterprise.find_note_table(), 5, body)

/datum/enterprise_hand/bard/find_chore()
	. = ..()
	if(.)
		return
	return world.time >= next_song ? new /datum/enterprise_chore/perform(src) : null

/datum/enterprise_hand/bard/act(action, list/params, mob/user)
	if(action != "hand_song")
		return FALSE
	var/wanted = params["song"]
	song = (istext(wanted) && (wanted in enterprise_songs_of(instrument_type))) ? wanted : null
	if(istype(body?.chore, /datum/enterprise_chore/perform))
		body.drop_chore()
	next_song = 0
	return TRUE

/datum/enterprise_hand/bard/get_data()
	. = ..()
	var/list/titles = list()
	for(var/title in enterprise_songs_of(instrument_type))
		titles += title
	.["song"] = song
	.["songs"] = titles

/datum/enterprise_chore/perform
	id = "perform"
	duration = ENTERPRISE_SONG_TIME
	fixed_time = TRUE
	effort = 6
	var/datum/looping_sound/instrument/tune
	var/next_beat = 0

/datum/enterprise_chore/perform/New(datum/enterprise_hand/hand)
	..()
	spot = hand.get_home()

/datum/enterprise_chore/perform/Destroy()
	if(tune)
		tune.stop(TRUE)
		QDEL_NULL(tune)
	var/datum/enterprise_hand/bard/bard = hand
	if(istype(bard))
		bard.next_song = world.time + ENTERPRISE_SONG_REST
	return ..()

/datum/enterprise_chore/perform/begin()
	var/datum/enterprise_hand/bard/bard = hand
	var/list/songs = enterprise_songs_of(bard.instrument_type)
	tune = new(worker, FALSE)
	tune.mid_sounds = list(songs[bard.song || pick(songs)])
	tune.start()
	worker.manual_emote("strikes up a tune.")
	return TRUE

/datum/enterprise_chore/perform/keep()
	if(world.time < next_beat)
		return
	next_beat = world.time + ENTERPRISE_SONG_BEAT
	var/static/list/pleasures = list(/datum/stress_event/music/two, /datum/stress_event/music/four, /datum/stress_event/music/six)
	new /obj/effect/temp_visual/music_rogue(get_turf(worker))
	hand.enterprise.play_to_guests(worker)
	for(var/mob/living/carbon/human/listener in hearers(ENTERPRISE_PATRON_SIGHT_RANGE, worker))
		if(listener.client && listener.can_hear())
			listener.add_stress(pleasures[hand.grade])

/datum/enterprise_hand/bouncer
	feature = ENTERPRISE_FEATURE_TROUBLE
	role = "bouncer"
	role_ru = "вышибала"
	looks_root = /obj/effect/mob_spawn/enterprise_guest/hand/bouncer
	wage = 25
	var/list/turf/route = list()
	var/route_step = 0

/datum/enterprise_hand/bouncer/find_post()
	return enterprise.find_hall_spot(enterprise.get_entrance_turf(), 2, body)

/datum/enterprise_hand/bouncer/proc/hurry()
	if(!on_duty || resting || !body || istype(body.chore, /datum/enterprise_chore/chase))
		return
	body.drop_chore()
	body.next_search = 0

/datum/enterprise_hand/bouncer/proc/find_troublemaker()
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in enterprise.patrons)
		if(patron.flight_until && patron.z == body.z && enterprise.contains(patron))
			return patron
	for(var/mob/living/simple_animal/enterprise_patron/fighter as anything in enterprise.brawl?.members)
		if(fighter.z == body.z && !fighter.floored_until)
			return fighter
	for(var/mob/living/carbon/human/offender as anything in enterprise.get_offenders())
		if(offender.z == body.z && offender.stat == CONSCIOUS && enterprise.contains(offender) && can_see(body, offender, ENTERPRISE_PATRON_SIGHT_RANGE))
			return offender
	return null

/datum/enterprise_hand/bouncer/find_chore()
	var/mob/living/troublemaker = find_troublemaker()
	if(troublemaker)
		return new /datum/enterprise_chore/chase(src, troublemaker)
	. = ..()
	if(.)
		return
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in enterprise.patrons)
		if(patron.get_trouble() == "rowdy" && !patron.leaving && world.time >= patron.warned_until)
			return new /datum/enterprise_chore/show_out(src, patron)
	if(length(route))
		route_step = route_step % length(route) + 1
		return new /datum/enterprise_chore/patrol(src, route[route_step])
	return null

/datum/enterprise_hand/bouncer/on_hurt(mob/living/attacker)
	body.remark(ENTERPRISE_WORK_LINE_FIGHT)
	enterprise.raise_alarm(attacker)

/datum/enterprise_hand/bouncer/set_place(place, turf/spot)
	if(place != "route")
		return ..()
	if(!spot)
		route = list()
	else if(length(route) < ENTERPRISE_ROUTE_MAX)
		route += spot
	return TRUE

/datum/enterprise_hand/bouncer/get_data()
	. = ..()
	.["route"] = length(route)
	.["route_max"] = ENTERPRISE_ROUTE_MAX

/mob/living/simple_animal/enterprise_patron
	var/warned_until = 0

/datum/enterprise_chore/patrol
	id = "patrol"
	duration = 20 SECONDS
	fixed_time = TRUE
	effort = 1

/datum/enterprise_chore/patrol/New(datum/enterprise_hand/hand, turf/point)
	..()
	spot = point

/datum/enterprise_chore/show_out
	id = "show_out"
	near = TRUE
	duration = 2 SECONDS
	effort = 3

/datum/enterprise_chore/show_out/New(datum/enterprise_hand/hand, mob/living/simple_animal/enterprise_patron/patron)
	..()
	spot = patron

/datum/enterprise_chore/show_out/is_possible()
	var/mob/living/simple_animal/enterprise_patron/patron = spot
	return !QDELETED(patron) && !patron.leaving && !patron.brawl && !patron.floored_until

/datum/enterprise_chore/show_out/begin()
	worker.setDir(get_dir(worker, spot))
	worker.remark(ENTERPRISE_WORK_LINE_OUT)
	return TRUE

/datum/enterprise_chore/show_out/finish()
	var/static/list/chances = list(50, 75, 95)
	var/mob/living/simple_animal/enterprise_patron/patron = spot
	if(!prob(chances[hand.grade]))
		patron.warned_until = world.time + ENTERPRISE_HAND_WARN_TIME
		patron.remark(ENTERPRISE_PATRON_LINE_REFUSE)
		return TRUE
	patron.remark(ENTERPRISE_PATRON_LINE_YIELD)
	patron.abandon_order()
	patron.start_leaving()
	return TRUE

/datum/enterprise_chore/chase
	id = "chase"
	near = TRUE
	duration = 0
	fixed_time = TRUE
	effort = 5

/datum/enterprise_chore/chase/New(datum/enterprise_hand/hand, mob/living/troublemaker)
	..()
	spot = troublemaker

/datum/enterprise_chore/chase/take()
	worker.set_pace(ENTERPRISE_HAND_CHASE_DELAY)
	worker.remark(istype(spot, /mob/living/simple_animal/enterprise_patron) ? ENTERPRISE_WORK_LINE_THIEF : ENTERPRISE_WORK_LINE_FIGHT)

/datum/enterprise_chore/chase/Destroy()
	worker?.set_pace(ENTERPRISE_PATRON_DELAY)
	return ..()

/datum/enterprise_chore/chase/is_possible()
	var/mob/living/target = spot
	if(QDELETED(target) || target.stat != CONSCIOUS || target.z != worker.z || !hand.enterprise.contains(target))
		return FALSE
	var/mob/living/simple_animal/enterprise_patron/patron = target
	return istype(patron) ? (patron.flight_until || patron.brawl) && !patron.floored_until : TRUE

/datum/enterprise_chore/chase/finish()
	var/mob/living/target = spot
	worker.do_attack_animation(target)
	playsound(target, 'sound/combat/hits/punch/punch (1).ogg', 60, TRUE)
	var/mob/living/simple_animal/enterprise_patron/patron = target
	if(istype(patron))
		if(patron.brawl)
			patron.get_knocked_out()
		else
			patron.fall_down()
		return TRUE
	hand.enterprise.offenders -= WEAKREF(target)
	target.visible_message(span_danger("[worker] knocks [target] down!"), span_userdanger(get_preferred_ui_language(target) == "ru" ? "Вышибала сбивает меня с ног!" : "[worker] knocks me down!"))
	target.Knockdown(ENTERPRISE_HOLD_TIME)
	return TRUE
