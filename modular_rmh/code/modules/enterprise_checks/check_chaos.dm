/datum/enterprise_check/chaos
	name = "A busy day: everything at once and in any order"
	name_ru = "Бурный день: всё сразу и в любом порядке"
	needs = list("guest_kinds", "shift_types")
	var/steps = 400
	var/remembered = 12
	var/list/trail = list()
	var/mob/living/carbon/human/owner
	var/list/mob/living/carbon/human/crew = list()
	var/mob/living/carbon/human/stranger
	var/list/deeds = list(
		"call_guest" = 8,
		"send_guest" = 8,
		"seat_guest" = 20,
		"serve_guest" = 20,
		"serve_wrong" = 4,
		"finish_meal" = 14,
		"forget_order" = 4,
		"start_shift" = 6,
		"stop_shift" = 2,
		"join_shift" = 4,
		"quit_shift" = 2,
		"shift_guest" = 14,
		"shift_tick" = 10,
		"make_trouble" = 10,
		"play_prank" = 12,
		"start_brawl" = 2,
		"strike_guest" = 8,
		"show_out" = 4,
		"ask_aside" = 4,
		"answer_proposal" = 6,
		"throw_cup" = 4,
		"play_music" = 2,
		"frighten" = 2,
		"kill_guest" = 1,
		"lose_guest" = 2,
		"change_level" = 3,
		"lose_thing" = 6,
		"move_thing" = 4,
		"repair_room" = 4,
		"survey_again" = 1,
		"write_menu" = 6,
		"clear_menu" = 1,
		"put_coins" = 4,
		"take_coins" = 2,
		"ask_food" = 4,
		"answer_request" = 8,
		"new_day" = 1,
		"evening" = 2,
		"night" = 2,
		"morning_orders" = 2,
		"upkeep" = 3,
		"lock_door" = 2,
		"use_keys" = 10,
		"lose_tenant" = 2,
		"sell_goods" = 3,
		"read_book" = 6,
	)

/datum/enterprise_check/chaos/Destroy()
	owner = null
	crew = null
	stranger = null
	return ..()

/datum/enterprise_check/chaos/conduct()
	fill_menu()
	owner = stage.hire_owner()
	for(var/index in 1 to 2)
		crew += stage.hire(stage.get_staff_job(), stage.get_spot_by(enterprise.ledgers[1]))
	stranger = stage.hire(null, stage.get_spot_by(enterprise.ledgers[1]))
	for(var/mob/living/carbon/human/worker as anything in crew + owner)
		worker.mind.set_cached_erp_preferences(list(/datum/erp_preference/bitflag/tavern_advances = HORNY_MOBS_TAG_MALES | HORNY_MOBS_TAG_FEMALES), 1)
		set_bank(worker, 10000)
	set_bank(stranger, 10000)
	enterprise.book_balance = 100000
	for(var/step in 1 to steps)
		var/deed = pickweight(deeds)
		trail += "[step]. [deed]"
		if(length(trail) > remembered)
			trail.Cut(1, 2)
		var/errors = GLOB.total_runtimes
		call(src, deed)()
		var/failed_before = length(failures)
		check_integrity()
		if(GLOB.total_runtimes > errors)
			note(FALSE, "A runtime error happened", __FILE__, __LINE__)
		if(length(failures) > failed_before)
			failures += "It happened after: [jointext(trail, ", ")]"
			return
		if(!(step % 5))
			stoplag(world.tick_lag * 4)

/datum/enterprise_check/chaos/proc/pick_guest(datum/callback/filter)
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	var/list/found = list()
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in enterprise.patrons)
		if(!filter || filter.Invoke(guest))
			found += guest
	return length(found) ? pick(found) : null

/datum/enterprise_check/chaos/proc/is_staying(mob/living/simple_animal/enterprise_patron/guest)
	return !guest.leaving && !guest.brawl && !guest.floored_until

/datum/enterprise_check/chaos/proc/is_waiting(mob/living/simple_animal/enterprise_patron/guest)
	return is_staying(guest) && guest.meal_order?.is_tended() && guest.meal_order.state == ENTERPRISE_ORDER_STATE_WAIT && length(guest.meal_order.watched)

/datum/enterprise_check/chaos/proc/is_eating(mob/living/simple_animal/enterprise_patron/guest)
	return is_staying(guest) && guest.meal_order?.state == ENTERPRISE_ORDER_STATE_MEAL && guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY

/datum/enterprise_check/chaos/proc/is_asked(mob/living/simple_animal/enterprise_patron/guest)
	return !!guest.proposal

/datum/enterprise_check/chaos/proc/pick_shift()
	RETURN_TYPE(/datum/enterprise_shift)
	var/list/shifts = enterprise.get_shifts()
	return shifts[pick(shifts)]

/datum/enterprise_check/chaos/proc/pick_thing()
	RETURN_TYPE(/obj)
	var/datum/enterprise_room/room = pick(enterprise.rooms)
	var/list/things = room.get_interior()
	for(var/obj/structure/door/door in things)
		things -= door
	return length(things) ? pick(things) : null

/datum/enterprise_check/chaos/proc/call_guest()
	enterprise.guest_calls_left = max(enterprise.guest_calls_left, 1)
	if(length(enterprise.patrons) < 14)
		use(enterprise, owner, "call_guest")

/datum/enterprise_check/chaos/proc/send_guest()
	if(length(enterprise.patrons) < 14 && enterprise.get_entrance_turf())
		invite(pick(enterprise.guest_kinds))

/datum/enterprise_check/chaos/proc/seat_guest()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_staying)))
	if(!guest || !guest.get_goal())
		return
	if(guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY)
		guest.tend_order()
	else if(settle(guest) && guest.meal_order)
		guest.tend_order()

/datum/enterprise_check/chaos/proc/serve_guest()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_waiting)))
	if(guest)
		serve(guest.meal_order, prob(50))

/datum/enterprise_check/chaos/proc/serve_wrong()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_waiting)))
	if(!guest)
		return
	var/mob/living/carbon/human/server = pick(crew)
	stand_by(server, guest)
	var/obj/item/reagent_containers/glass/cup/cup = make_cup(get_turf(server), /datum/reagent/water)
	server.put_in_hands(cup)
	guest.item_interaction(server, cup)
	qdel(cup)

/datum/enterprise_check/chaos/finish_meal(mob/living/simple_animal/enterprise_patron/guest)
	guest ||= pick_guest(CALLBACK(src, PROC_REF(is_eating)))
	if(guest)
		..(guest)

/datum/enterprise_check/chaos/proc/forget_order()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_waiting)))
	if(!guest)
		return
	guest.meal_order.deadline = world.time
	guest.tend_order()

/datum/enterprise_check/chaos/proc/start_shift()
	var/datum/enterprise_shift/shift = pick_shift()
	shift.worked_day = -1
	use(enterprise, pick(crew), "shift_start", list("shift" = shift.id))

/datum/enterprise_check/chaos/proc/stop_shift()
	use(enterprise, pick(crew + stranger), "shift_stop", list("shift" = pick_shift().id))

/datum/enterprise_check/chaos/proc/join_shift()
	use(enterprise, pick(crew + stranger), "shift_join", list("shift" = pick_shift().id))

/datum/enterprise_check/chaos/proc/quit_shift()
	use(enterprise, pick(crew), "shift_quit", list("shift" = pick_shift().id))

/datum/enterprise_check/chaos/proc/shift_guest()
	var/datum/enterprise_shift/shift = pick_shift()
	if(shift.active && !shift.closing)
		bring_guest(shift)

/datum/enterprise_check/chaos/proc/shift_tick()
	var/datum/enterprise_shift/shift = pick_shift()
	if(shift.active && prob(10))
		shift.ends_at = world.time
	enterprise.process_shifts()

/datum/enterprise_check/chaos/proc/make_trouble()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_staying)))
	if(!guest)
		return
	guest.drunkenness = rand(0, ENTERPRISE_DRUNK_MAX)
	guest.rowdy = prob(50)
	guest.light_fingered = prob(40)
	if(prob(30))
		guest.guest_mood = ENTERPRISE_MOOD_AGGRESSIVE

/datum/enterprise_check/chaos/proc/play_prank()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_staying)))
	if(!guest)
		return
	if(prob(70))
		stand_by(pick(crew), guest)
	guest.think_of_prank()

/datum/enterprise_check/chaos/proc/start_brawl()
	var/list/fighters = list()
	for(var/mob/living/simple_animal/enterprise_patron/guest as anything in enterprise.patrons)
		if(is_staying(guest) && guest.goal_stage == ENTERPRISE_PATRON_STAGE_STAY)
			fighters += guest
	if(length(fighters) >= ENTERPRISE_BRAWL_SIZE)
		enterprise.start_brawl(fighters)

/datum/enterprise_check/chaos/proc/strike_guest()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	if(!guest)
		return
	if(prob(50))
		guest.adjustBruteLoss(rand(1, 15))
	guest.set_last_attacker(pick(crew + stranger))

/datum/enterprise_check/chaos/proc/show_out()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	var/mob/living/carbon/human/worker = pick(crew + stranger)
	enterprise.pressed -= worker.ckey
	if(guest)
		enterprise.show_out(guest, worker)

/datum/enterprise_check/chaos/proc/ask_aside()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_staying)))
	if(!guest)
		return
	enterprise.aside_asked -= stranger.ckey
	enterprise.ask_aside(guest, stranger)

/datum/enterprise_check/chaos/proc/answer_proposal()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest(CALLBACK(src, PROC_REF(is_asked)))
	guest?.proposal.answer(guest.proposal.worker_ref?.resolve(), prob(60))

/datum/enterprise_check/chaos/proc/throw_cup()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	if(guest)
		SSenterprises.note_throw(get_turf(guest), stranger, prob(50))

/datum/enterprise_check/chaos/proc/play_music()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	if(!guest)
		return
	stand_by(stranger, guest)
	enterprise.play_to_guests(stranger)

/datum/enterprise_check/chaos/proc/frighten()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	if(guest?.can_take_fright())
		guest.take_fright(stranger)

/datum/enterprise_check/chaos/proc/kill_guest()
	var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
	if(!guest)
		return
	guest.death()
	qdel(guest)

/datum/enterprise_check/chaos/proc/lose_guest()
	qdel(pick_guest())

/datum/enterprise_check/chaos/proc/change_level()
	var/datum/enterprise_room/room = pick(enterprise.rooms)
	var/level = rand(ENTERPRISE_LEVEL_BARE, ENTERPRISE_MAX_LEVEL)
	for(var/datum/enterprise_room/member as anything in room.get_members())
		member.set_level(level)

/datum/enterprise_check/chaos/proc/lose_thing()
	qdel(pick_thing())
	enterprise.check_rooms(enterprise.rooms)

/datum/enterprise_check/chaos/proc/move_thing()
	var/obj/thing = pick_thing()
	var/turf/spot = stage.get_free_turf(pick(enterprise.rooms))
	if(thing && spot && !length(thing.buckled_mobs))
		thing.forceMove(spot)
	enterprise.check_rooms(enterprise.rooms)

/datum/enterprise_check/chaos/proc/repair_room()
	var/datum/enterprise_room/room = pick(enterprise.rooms)
	enterprise.book_balance = max(enterprise.book_balance, 100000)
	use(room, owner, "repair")

/datum/enterprise_check/chaos/proc/survey_again()
	enterprise.survey()

/datum/enterprise_check/chaos/proc/write_menu()
	var/list/item = pick(enterprise.get_menu_items())
	use(enterprise, pick(crew), "menu_set", list("id" = item["id"], "listed" = prob(70)))

/datum/enterprise_check/chaos/proc/clear_menu()
	use(enterprise, pick(crew), "menu_clear", list("department" = pick(enterprise.menu)))

/datum/enterprise_check/chaos/proc/put_coins()
	var/mob/living/carbon/human/payer = pick(crew + owner + stranger)
	give_coins(payer, rand(1, 200))
	use(enterprise, payer, "deposit", list("amount" = rand(1, 300)))
	drop_coins(payer)

/datum/enterprise_check/chaos/proc/take_coins()
	use(enterprise, owner, "withdraw", list("amount" = rand(1, 300)))
	drop_coins(owner)

/datum/enterprise_check/chaos/proc/ask_food()
	var/list/item = pick(enterprise.get_known_items())
	use(enterprise, stranger, "commission_ask", list("id" = item["id"], "count" = rand(1, 2), "reward" = 0))

/datum/enterprise_check/chaos/proc/answer_request()
	for(var/datum/enterprise_commission/commission as anything in enterprise.commissions.Copy())
		if(commission.from_town)
			continue
		if(commission.ready)
			use(enterprise, stranger, "commission_take", list("id" = commission.uid, "tip" = rand(0, commission.get_tip_max())))
			clean_hands(stranger)
			return
		var/mob/living/carbon/human/cook = pick(crew)
		clean_hands(cook)
		cook.put_in_hands(make_goods(commission, get_turf(cook)))
		use(enterprise, cook, "commission_give", list("id" = commission.uid))
		clean_hands(cook)

/datum/enterprise_check/chaos/proc/clean_hands(mob/living/carbon/human/who)
	for(var/obj/item/held in who.held_items)
		qdel(held)

/datum/enterprise_check/chaos/proc/new_day()
	enterprise.new_day()

/datum/enterprise_check/chaos/proc/evening()
	enterprise.collect_rent()

/datum/enterprise_check/chaos/proc/night()
	enterprise.pay_day()
	enterprise.clear_unpaid()

/datum/enterprise_check/chaos/proc/morning_orders()
	enterprise.call_lodgers_to_order(100)

/datum/enterprise_check/chaos/proc/upkeep()
	if(prob(20))
		var/mob/living/simple_animal/enterprise_patron/guest = pick_guest()
		guest?.leaves_at = world.time
	enterprise.check_patrons()
	enterprise.check_tenants()
	enterprise.check_commissions()
	enterprise.welcome_morning_guest()

/datum/enterprise_check/chaos/proc/lock_door()
	lock_ways(prob(30))

/datum/enterprise_check/chaos/proc/use_keys()
	var/obj/structure/fake_machine/vendor/vendor = enterprise.get_key_desk()
	if(!vendor)
		return
	stand_by(stranger, vendor)
	vendor.budget = 1000
	var/datum/enterprise_room/rented = enterprise.get_rented_room(stranger)
	var/datum/enterprise_room/room = rented || pick(get_rooms(ENTERPRISE_PURPOSE_GUEST_ROOM))
	if(room)
		enterprise.use_key_desk(stranger, room, vendor, rented ? pick("copy", "copy", "copy", "rent", "leave") : "rent")
	if(prob(40))
		clean_hands(stranger)
	else
		stranger.drop_all_held_items()
	enterprise.get_key_desk_page(stranger, vendor)

/datum/enterprise_check/chaos/proc/lose_tenant()
	stage.audience.present -= stranger
	stranger.last_client_interact = world.time - 72 HOURS
	var/datum/enterprise_room/rented = enterprise.get_rented_room(stranger)
	if(rented)
		rented.tenant_seen = stranger.last_client_interact
	enterprise.check_tenants()
	stranger.last_client_interact = world.time
	stage.audience.present += stranger
	SEND_SIGNAL(stranger, COMSIG_MOB_LOGIN)

/datum/enterprise_check/chaos/proc/sell_goods()
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_STORAGE)
	var/list/items = enterprise.get_menu_items()
	var/list/item = pick(items)
	var/goods_type = enterprise.menu_types[item["id"]]
	if(!room?.stock?.post || !ispath(goods_type, /obj/item))
		return
	var/obj/item/offered = new goods_type(get_turf(stranger))
	room.stock.post.item_interaction(stranger, offered)
	if(!QDELETED(offered))
		qdel(offered)

/datum/enterprise_check/chaos/proc/read_book()
	read_window(enterprise, pick(list(owner, stranger) + crew))
	enterprise.get_board_orders(prob(50))
	enterprise.check_orders()
