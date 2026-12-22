/datum/enterprise
	var/list/shift_types = list()
	var/list/datum/enterprise_shift/shifts = list()

/datum/enterprise/proc/get_shifts()
	if(!length(shifts))
		for(var/shift_type in shift_types)
			var/datum/enterprise_shift/shift = new shift_type(src)
			shifts[shift.id] = shift
	return shifts

/datum/enterprise/proc/get_shift(id)
	return istext(id) ? get_shifts()[id] : null

/datum/enterprise/proc/process_shifts()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active)
			shift.tick()

/datum/enterprise/proc/has_active_shift()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active)
			return TRUE
	return FALSE

/datum/enterprise/proc/count_shift_hands()
	. = 0
	var/list/datum/weakref/people = list()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(!shift.active || shift.closing)
			continue
		for(var/datum/weakref/worker_ref as anything in shift.workers)
			if(shift.is_present(worker_ref.resolve()))
				people |= worker_ref
		. += count_on_duty(shift.helper_role)
	. = max(. + length(people), 1)

/datum/enterprise/proc/get_shift_load()
	var/running = 0
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		if(shift.active && !shift.closing)
			running++
	return clamp(running / count_shift_hands(), ENTERPRISE_SHIFT_LOAD_MIN, ENTERPRISE_SHIFT_LOAD_MAX)

/datum/enterprise/proc/is_swamped()
	var/waiting = 0
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.shift && !patron.leaving && patron.meal_order?.state == ENTERPRISE_ORDER_STATE_WAIT)
			waiting++
	return waiting >= count_shift_hands() * ENTERPRISE_SHIFT_HANDFUL

/datum/enterprise/proc/has_free_place(bar)
	var/list/obj/structure/claimed = get_claimed_seats()
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.leaving || patron.seat || patron.table_set || patron.goal_stage == ENTERPRISE_PATRON_STAGE_STAY || (patron.get_goal() == ENTERPRISE_PATRON_GOAL_BAR) != bar)
			continue
		var/datum/enterprise_seating/taken = find_seating(bar, claimed)
		if(!taken)
			return FALSE
		if(bar)
			claimed += taken.get_free_chair(claimed)
			continue
		for(var/datum/enterprise_fixture/fixture as anything in taken.chairs)
			claimed += fixture.get_thing()
	return !isnull(find_seating(bar, claimed))

/datum/enterprise/proc/get_shift_rules()
	var/list/rules = list()
	var/list/known = get_shifts()
	for(var/id in known)
		var/datum/enterprise_shift/shift = known[id]
		if(has_feature(shift.feature))
			rules += list(shift.get_rules())
	return rules

/datum/enterprise/proc/get_shifts_data(mob/user)
	var/list/data = list()
	var/list/known = get_shifts()
	for(var/id in known)
		var/datum/enterprise_shift/shift = known[id]
		if(has_feature(shift.feature))
			data += list(shift.get_data(user))
	return data

/datum/enterprise_shift
	abstract_type = /datum/enterprise_shift
	var/id
	var/datum/enterprise/enterprise
	var/feature
	var/goal = ENTERPRISE_PATRON_GOAL_BAR
	var/list/departments = list()
	var/helper_role
	var/interval = 80 SECONDS
	var/crowd = 4
	var/wait = 4 MINUTES
	var/urgent_wait = 75 SECONDS
	var/urgent_chance = 30
	var/trick_chance = 0
	var/active = FALSE
	var/closing = FALSE
	var/started_at = 0
	var/ends_at = 0
	var/worked_day = -1
	var/next_guest = 0
	var/last_seen = 0
	var/door_warned = FALSE
	var/list/datum/weakref/workers = list()
	var/list/joined_at = list()
	var/list/mob/living/simple_animal/enterprise_patron/guests = list()
	var/served = 0
	var/missed = 0
	var/earned = 0
	var/tips = 0
	var/strain = 0
	var/next_ring = 0
	var/list/results

/datum/enterprise_shift/New(datum/enterprise/enterprise)
	src.enterprise = enterprise

/datum/enterprise_shift/Destroy()
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		guest.shift = null
	guests = null
	workers = null
	enterprise = null
	return ..()

/datum/enterprise_shift/proc/get_rules()
	return list(
		"id" = id,
		"departments" = enterprise.get_departments(departments),
		"length" = ENTERPRISE_SHIFT_LENGTH,
		"interval" = interval,
		"crowd" = crowd,
		"wait" = wait,
		"urgent_wait" = urgent_wait,
		"urgent_chance" = urgent_chance,
		"trick_chance" = trick_chance,
	)

/datum/enterprise_shift/proc/get_block()
	if(!enterprise.open)
		return "closed"
	if(!enterprise.is_goal_open(goal))
		return "zone"
	if(worked_day == enterprise.day_count)
		return "rest"
	for(var/department in enterprise.get_departments(departments))
		if(!enterprise.is_menu_set(department))
			return "menu"
	if(!enterprise.get_entrance_turf(TRUE))
		return "locked"
	if(!enterprise.has_free_place(goal == ENTERPRISE_PATRON_GOAL_BAR))
		return "seats"
	return null

/datum/enterprise_shift/proc/get_data(mob/user)
	var/list/names = list()
	for(var/worker_ref in workers)
		names += workers[worker_ref]
	var/block = active ? null : get_block()
	return list(
		"id" = id,
		"active" = active,
		"closing" = closing,
		"left" = active ? max(ends_at - world.time, 0) : null,
		"rest_left" = block == "rest" ? enterprise.get_time_to_dawn() : null,
		"block" = block,
		"workers" = names,
		"mine" = is_worker(user),
		"guests" = count_guests(),
		"served" = served,
		"missed" = missed,
		"earned" = earned,
		"tips" = tips,
		"results" = results,
		"best" = enterprise.shift_records[id] || 0,
	)

/datum/enterprise_shift/proc/is_worker(mob/user)
	return user ? (WEAKREF(user) in workers) : FALSE

/datum/enterprise_shift/proc/count_guests()
	. = 0
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		if(!guest.leaving)
			.++

/datum/enterprise_shift/proc/tell(russian, english)
	for(var/datum/weakref/worker_ref as anything in workers)
		var/mob/worker = worker_ref.resolve()
		if(enterprise.audience.is_here(worker))
			to_chat(worker, span_notice(get_preferred_ui_language(worker) == "ru" ? russian : english))

/datum/enterprise_shift/proc/can_miss_guest(mob/worker)
	if(!enterprise.audience.is_here(worker))
		return FALSE
	var/datum/enterprise_room/place = enterprise.get_room(worker)
	return !place?.template?.seats_patrons

/datum/enterprise_shift/proc/ring()
	if(world.time < next_ring)
		return
	for(var/datum/weakref/worker_ref as anything in workers)
		var/mob/worker = worker_ref.resolve()
		if(!can_miss_guest(worker))
			continue
		next_ring = world.time + ENTERPRISE_RING_TIME
		worker.playsound_local(worker, 'sound/items/servant_bell.ogg', 30, FALSE)

/datum/enterprise_shift/proc/start(mob/living/user)
	if(active || !enterprise.has_feature(feature) || !enterprise.is_staff(user) || get_block())
		return FALSE
	active = TRUE
	SSenterprises.can_fire = TRUE
	closing = FALSE
	door_warned = FALSE
	worked_day = enterprise.day_count
	enterprise.calm_down()
	started_at = world.time
	ends_at = world.time + ENTERPRISE_SHIFT_LENGTH
	next_guest = world.time + ENTERPRISE_SHIFT_LEAD
	last_seen = world.time
	served = 0
	missed = 0
	earned = 0
	tips = 0
	strain = 0
	next_ring = 0
	results = null
	workers = list()
	joined_at = list()
	add_worker(user)
	log_game("[key_name(user)] started the [id] shift in the [enterprise.name].")
	tell("Смена началась. Первый гость скоро подойдёт.", "The shift has begun. The first guest is on the way.")
	enterprise.guests_changed()
	return TRUE

/datum/enterprise_shift/proc/add_worker(mob/living/user)
	var/datum/weakref/worker_ref = WEAKREF(user)
	workers[worker_ref] = user.real_name
	joined_at[worker_ref] = world.time

/datum/enterprise_shift/proc/pay_worker(datum/weakref/worker_ref)
	return enterprise.pay_wage(worker_ref.resolve(), (world.time - joined_at[worker_ref]) / ENTERPRISE_SHIFT_LENGTH)

/datum/enterprise_shift/proc/join(mob/living/user)
	if(!active || closing || is_worker(user) || !enterprise.is_staff(user))
		return FALSE
	tell("На смену вышел помощник: [user.real_name].", "[user.real_name] has joined the shift.")
	add_worker(user)
	return TRUE

/datum/enterprise_shift/proc/quit(mob/living/user)
	if(!active || !is_worker(user))
		return FALSE
	pay_worker(WEAKREF(user))
	workers -= WEAKREF(user)
	tell("Со смены ушёл помощник: [user.real_name].", "[user.real_name] has left the shift.")
	if(!length(workers))
		close()
	return TRUE

/datum/enterprise_shift/proc/stop(mob/living/user)
	if(!active || closing || !(is_worker(user) || enterprise.is_manager(user)))
		return FALSE
	log_game("[key_name(user)] ended the [id] shift in the [enterprise.name].")
	close()
	return TRUE

/datum/enterprise_shift/proc/act(action, mob/living/user)
	switch(action)
		if("shift_start")
			return start(user)
		if("shift_stop")
			return stop(user)
		if("shift_join")
			return join(user)
		if("shift_quit")
			return quit(user)
	return FALSE

/datum/enterprise_shift/proc/is_present(mob/living/worker)
	return enterprise.audience.is_here(worker) && worker.stat == CONSCIOUS && enterprise.contains(worker)

/datum/enterprise_shift/proc/is_attended()
	for(var/datum/weakref/worker_ref as anything in workers)
		if(is_present(worker_ref.resolve()))
			return TRUE
	return FALSE

/datum/enterprise_shift/proc/tick()
	if(closing)
		if(world.time >= ends_at || !count_guests())
			finish()
		return
	if(is_attended())
		last_seen = world.time
	if(world.time >= ends_at || world.time > last_seen + ENTERPRISE_SHIFT_ABSENCE)
		close()
		return
	if(world.time < next_guest || count_guests() >= crowd || enterprise.is_swamped())
		return
	if(!enterprise.has_free_place(goal == ENTERPRISE_PATRON_GOAL_BAR) || !let_guest_in())
		next_guest = world.time + ENTERPRISE_SHIFT_RETRY
		return
	next_guest = world.time + get_interval()

/datum/enterprise_shift/proc/get_interval()
	var/progress = clamp((world.time - started_at) / ENTERPRISE_SHIFT_LENGTH, 0, 1)
	return interval * (ENTERPRISE_SHIFT_SLOW_START - ENTERPRISE_SHIFT_RUSH * progress) * (1 - ENTERPRISE_SHIFT_RENOWN_RUSH * enterprise.get_renown()) * enterprise.get_shift_load() * (1 + strain)

/datum/enterprise_shift/proc/let_guest_in()
	var/turf/entrance = enterprise.get_entrance_turf(TRUE)
	if(!entrance)
		if(!door_warned)
			tell("Все входы заперты: гости смены не могут войти.", "Every way in is locked: the guests of the shift cannot come in.")
		door_warned = TRUE
		return FALSE
	door_warned = FALSE
	var/mob/living/simple_animal/enterprise_patron/guest = enterprise.welcome_guest(entrance, TRUE, departments)
	if(!guest)
		return FALSE
	guest.join_shift(src)
	ring()
	return TRUE

/datum/enterprise_shift/proc/get_least_purse()
	. = 0
	for(var/department in departments)
		. += enterprise.get_cheapest_price(enterprise.get_offer(department))

/datum/enterprise_shift/proc/make_order(mob/living/simple_animal/enterprise_patron/patron)
	return null

/datum/enterprise_shift/proc/hand_order(datum/enterprise_order/order, mob/living/simple_animal/enterprise_patron/patron)
	order.urgent = prob(urgent_chance)
	order.wait_time = order.urgent ? urgent_wait : wait
	patron.rounds_had++
	patron.meal_order = order
	return order

/datum/enterprise_shift/proc/note_result(done, paid, tip)
	if(done)
		served++
		earned += paid
		tips += tip
		strain = max(strain - ENTERPRISE_SHIFT_STRAIN_STEP / 2, 0)
	else
		missed++
		strain = min(strain + ENTERPRISE_SHIFT_STRAIN_STEP, ENTERPRISE_SHIFT_STRAIN_MAX)

/datum/enterprise_shift/proc/close()
	if(closing)
		return
	closing = TRUE
	var/last_call = world.time + ENTERPRISE_SHIFT_CLOSING
	ends_at = last_call + ENTERPRISE_SHIFT_LEAD
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		var/datum/enterprise_order/order = guest.meal_order
		if(!order)
			guest.depart()
		else if(order.deadline)
			order.deadline = min(order.deadline, last_call)
		else
			order.wait_time = min(order.get_wait(), ENTERPRISE_SHIFT_CLOSING)
	tell("Новых гостей больше не будет. Осталось обслужить тех, кто в зале.", "No more guests will come. Only those inside are left to serve.")
	enterprise.guests_changed()

/datum/enterprise
	var/list/shift_records = list()

/datum/enterprise/proc/change_records(ckey)
	if(owner_ckey == ckey)
		return
	var/list/saved = read_saved(ckey, "records")
	shift_records = islist(saved) ? saved.Copy() : list()

/datum/enterprise/proc/note_record(id, takings)
	var/best = shift_records[id] || 0
	if(takings <= best)
		return FALSE
	shift_records[id] = takings
	if(owner_ckey)
		write_saved(owner_ckey, "records", shift_records.Copy())
	return best > 0

/datum/enterprise_shift/proc/finish()
	var/total = served + missed
	var/share = total ? served * 100 / total : 0
	var/stars = 0
	for(var/mark in list(50, 70, 90))
		if(total && share >= mark)
			stars++
	var/record = enterprise.note_record(id, earned + tips)
	results = list(
		"served" = served,
		"missed" = missed,
		"earned" = earned,
		"tips" = tips,
		"stars" = stars,
		"record" = record,
	)
	active = FALSE
	closing = FALSE
	if(!total)
		worked_day = -1
	tell("Смена окончена. Подано заказов: [served], упущено: [missed]. Выручка [earned][tips ? ", чаевые [tips]" : ""].[record ? " Лучшая смена за всё время!" : ""]", "The shift is over. Orders served: [served], missed: [missed]. Takings [earned][tips ? ", tips [tips]" : ""].[record ? " The best shift so far!" : ""]")
	log_game("The [id] shift in the [enterprise.name] is over: [served] served, [missed] missed, [earned] earned, [tips] in tips.")
	enterprise.note_chronicle("shift_done", list("shift" = id, "count" = served, "missed" = missed, "paid" = earned, "tip" = tips))
	var/wages = 0
	for(var/datum/weakref/worker_ref as anything in workers)
		wages += pay_worker(worker_ref)
	if(wages)
		enterprise.note_chronicle("wages", list("paid" = wages, "count" = length(workers)))
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in guests)
		guest.shift = null
		if(!guest.meal_order)
			guest.depart()
	guests = list()
	workers = list()
	enterprise.guests_changed()

/datum/enterprise_shift/bar
	id = "bar"
	helper_role = "barman"
	departments = list(ENTERPRISE_MENU_BAR)

/datum/enterprise_shift/bar/make_order(mob/living/simple_animal/enterprise_patron/patron)
	var/drink = enterprise.pick_from_offer(enterprise.get_offer(ENTERPRISE_MENU_BAR), patron, patron.purse)
	if(!drink)
		return null
	var/datum/enterprise_order/bar_drink/order = new(patron, enterprise)
	order.set_drink(drink)
	return hand_order(order, patron)

/datum/enterprise_shift/waitress
	id = "waitress"
	helper_role = "waitress"
	goal = ENTERPRISE_PATRON_GOAL_ORDER
	departments = list(ENTERPRISE_MENU_KITCHEN, ENTERPRISE_MENU_BAR)
	interval = 100 SECONDS
	crowd = 5
	wait = 6 MINUTES
	urgent_wait = 150 SECONDS

/datum/enterprise_shift/waitress/make_order(mob/living/simple_animal/enterprise_patron/patron)
	var/list/kitchen = enterprise.get_offer(ENTERPRISE_MENU_KITCHEN)
	var/list/bar = enterprise.get_offer(ENTERPRISE_MENU_BAR)
	var/wants_drink = !length(kitchen) || prob(ENTERPRISE_SHIFT_PART_CHANCE)
	var/wants_dish = length(kitchen) && (!wants_drink || prob(ENTERPRISE_SHIFT_PART_CHANCE))
	var/dish = wants_dish ? enterprise.pick_from_offer(kitchen, patron, patron.purse - (wants_drink ? enterprise.get_cheapest_price(bar) : 0)) : null
	var/drink = (wants_drink || !dish) ? enterprise.pick_from_offer(bar, patron, patron.purse - (dish ? enterprise.get_serving_price(dish) : 0)) : null
	if(!dish && !drink)
		return null
	var/datum/enterprise_order/table_service/order = new(patron, enterprise)
	if(dish)
		order.set_dish(dish)
		order.needs_cutlery = TRUE
	if(drink)
		order.set_drink(drink)
	return hand_order(order, patron)

/datum/enterprise_shift/cook
	id = "cook"
	feature = ENTERPRISE_FEATURE_KITCHEN
	helper_role = "cook"
	departments = list(ENTERPRISE_MENU_KITCHEN)
	interval = 120 SECONDS
	crowd = 3
	urgent_wait = 4 MINUTES
	urgent_chance = 100
	trick_chance = 15

/datum/enterprise_shift/cook/make_order(mob/living/simple_animal/enterprise_patron/patron)
	var/list/listed = enterprise.get_offer(ENTERPRISE_MENU_KITCHEN)
	var/trick = prob(trick_chance) ? enterprise.pick_from_offer(enterprise.get_department_items(ENTERPRISE_MENU_KITCHEN) - listed, patron, patron.purse) : null
	var/dish = trick || enterprise.pick_from_offer(listed, patron, patron.purse)
	if(!dish)
		return null
	var/datum/enterprise_order/hot_meal/order = new(patron, enterprise)
	order.set_dish(dish)
	hand_order(order, patron)
	if(trick)
		order.wait_time *= ENTERPRISE_SHIFT_TRICK_TIME
		order.request_line = ENTERPRISE_PATRON_LINE_ASK_TRICK
	return order

/datum/enterprise_order/table_service
	state = ENTERPRISE_ORDER_STATE_WAIT
	meal_time = ENTERPRISE_SHIFT_MEAL_TIME
	thanks_line = ENTERPRISE_PATRON_LINE_BAR_THANKS
	request_line = ENTERPRISE_PATRON_LINE_ASK_TABLE

/datum/enterprise_order/table_service/get_stay_chance()
	return 100

/datum/enterprise_order/table_service/wants_another()
	return patron.wants_round()

/datum/enterprise_order/table_service/order_again()
	return patron.shift?.make_next_order(patron)

/datum/enterprise_order/table_service/can_repeat()
	return patron.shift && !patron.shift.closing

/datum/enterprise_order/hot_meal
	goal = ENTERPRISE_PATRON_GOAL_BAR
	state = ENTERPRISE_ORDER_STATE_WAIT
	meal_time = 0
	meal_emote = "wolfs it down."
	thanks_line = ENTERPRISE_PATRON_LINE_HOT_THANKS
	late_line = ENTERPRISE_PATRON_LINE_HOT_LATE
	forgives_throws = TRUE
	request_line = ENTERPRISE_PATRON_LINE_ASK_HOT

/datum/enterprise_order/hot_meal/get_stay_chance()
	return 100

/mob/living/simple_animal/enterprise_patron
	var/datum/enterprise_shift/shift

/mob/living/simple_animal/enterprise_patron/proc/join_shift(datum/enterprise_shift/joined)
	shift = joined
	joined.guests += src
	goals = list(joined.goal)
	purse = max(purse, joined.get_least_purse())
	roll_temper()

/mob/living/simple_animal/enterprise_patron/proc/leave_shift()
	if(!shift)
		return
	shift.guests -= src
	shift = null

/mob/living/simple_animal/enterprise_patron/proc/wants_round()
	if(special_wish)
		return TRUE
	if(shift?.closing || rounds_had >= ENTERPRISE_BAR_ROUNDS)
		return FALSE
	return prob(enterprise.get_mood_entry(enterprise.another_chances, guest_mood))
