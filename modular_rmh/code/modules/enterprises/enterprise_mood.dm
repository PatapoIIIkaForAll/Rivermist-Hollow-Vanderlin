/datum/enterprise
	var/list/purses = list(
		list(10, 40),
		list(60, 150),
		list(150, 350),
		list(400, 900),
	)
	var/list/status_shares = list(
		list(200, 150, 100, 60, 30),
		list(100, 100, 100, 100, 100),
		list(25, 60, 100, 150, 200),
		list(0, 30, 100, 200, 300),
	)
	var/list/mood_payments = list(50, 75, 100, 110, 125)
	var/list/another_chances = list(0, 0, 0, 30, 60)
	var/list/tip_chances = list(0, 0, 10, 40, 80)
	var/list/tip_sizes = list(0, 0, 10, 20, 35)
	var/list/tip_shares = list(50, 100, 125, 150)

/datum/enterprise/proc/get_mood_entry(list/table, mood)
	return table[mood - ENTERPRISE_MOOD_AGGRESSIVE + 1]

/datum/enterprise/proc/get_renown()
	var/hall = ENTERPRISE_LEVEL_BARE
	var/bedroom = ENTERPRISE_LEVEL_BARE
	for(var/datum/enterprise_room/room as anything in rooms)
		if(room.template?.seats_patrons)
			hall = max(hall, room.level)
		if(room.template?.lodges_patrons)
			bedroom = max(bedroom, room.level)
	return clamp(round((owner_level + hall + bedroom) / 3, 1), 0, ENTERPRISE_RENOWN_MAX)

/datum/enterprise/proc/get_guest_weight(mob/living/simple_animal/enterprise_patron/patron_type, renown)
	var/list/shares = status_shares[initial(patron_type.guest_status) + 1]
	return round(guest_kinds[patron_type] * shares[renown + 1] / 100, 1)

/datum/enterprise/proc/roll_tip(mob/living/simple_animal/enterprise_patron/patron, paid)
	var/chance = get_mood_entry(tip_chances, patron.guest_mood) * tip_shares[patron.guest_status + 1] / 100
	if(paid <= 0 || !prob(chance))
		return 0
	return CEILING(paid * get_mood_entry(tip_sizes, patron.guest_mood) / 100, 1)

/datum/enterprise/proc/upset_guests(turf/landing, spilled)
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.z == landing.z && get_dist(patron, landing) <= ENTERPRISE_MOOD_THROW_REACH && patron.stat == CONSCIOUS && !patron.leaving)
			patron.mind_throw(spilled)

/datum/enterprise/proc/play_to_guests(mob/living/musician)
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		if(patron.heard_music || patron.leaving || patron.stat != CONSCIOUS || patron.z != musician.z || !can_see(patron, musician, ENTERPRISE_PATRON_SIGHT_RANGE))
			continue
		patron.heard_music = TRUE
		patron.change_mood(1, ENTERPRISE_MOOD_CAUSE_MUSIC)

/datum/controller/subsystem/enterprises/proc/note_throw(turf/landing, mob/thrower, spilled)
	if(!landing || !ismob(thrower) || !thrower.ckey)
		return
	var/datum/enterprise/enterprise = get_enterprise_at(landing)
	if(enterprise)
		enterprise.upset_guests(landing, spilled)

/datum/controller/subsystem/enterprises/proc/note_music(mob/living/musician)
	var/datum/enterprise/enterprise = get_enterprise_at(musician)
	if(enterprise)
		enterprise.play_to_guests(musician)

/obj/item/reagent_containers/throw_impact(atom/hit_atom, datum/thrownthing/throwingdatum, do_splash = TRUE)
	var/turf/landing = get_turf(hit_atom)
	var/full = spillable && reagents?.total_volume > 0
	. = ..()
	var/spilled = full && (QDELETED(src) || !reagents || reagents.total_volume <= 0)
	if(spilled || !full)
		SSenterprises.note_throw(landing, throwingdatum?.get_thrower(), spilled)

/datum/status_effect/buff/playing_music/tick()
	. = ..()
	if(owner)
		SSenterprises.note_music(owner)

/proc/enterprise_make_coins(amount, turf/spot)
	var/static/list/worth = list(
		/obj/item/coin/gold = 100,
		/obj/item/coin/silver = 10,
		/obj/item/coin/copper = 1,
	)
	var/list/obj/item/coin/coins = list()
	for(var/coin_type in worth)
		var/count = round(amount / worth[coin_type])
		if(count <= 0)
			continue
		amount -= count * worth[coin_type]
		coins += new coin_type(spot, count)
	return coins

/mob/living/simple_animal/enterprise_patron
	var/guest_status = ENTERPRISE_STATUS_COMMON
	var/guest_mood = ENTERPRISE_MOOD_NEUTRAL
	var/mood_cause
	var/purse = 0
	var/rounds_had = 0
	var/heard_music = FALSE
	var/list/judged_places = list()
	var/static/list/mood_lines = list(
		ENTERPRISE_PATRON_LINE_FAREWELL_PLAIN = list(
			"Time to be off. Good day.",
			"That will do. Farewell.",
		),
		ENTERPRISE_PATRON_LINE_FAREWELL_BITTER = list(
			"I have sat in better barns.",
			"Do not expect me back soon.",
		),
		ENTERPRISE_PATRON_LINE_THROWN = list(
			"Mind where you throw that!",
			"Is that how you serve people here?",
		),
		ENTERPRISE_PATRON_LINE_SPILLED = list(
			"I am soaked! Look at this!",
			"All over the place! What a way to pour a drink!",
		),
		ENTERPRISE_PATRON_LINE_TOO_DEAR = list(
			"Too dear for my purse, keeper.",
			"There is nothing here I can afford.",
		),
		ENTERPRISE_PATRON_LINE_SHORT_PAY = list(
			"That is all it was worth. Take it.",
			"I am not paying full price for this.",
		),
		ENTERPRISE_PATRON_LINE_TIP = list(
			"And something for your trouble.",
			"This is for you, not for the house.",
		),
	)
	COOLDOWN_DECLARE(throw_cooldown)

/mob/living/simple_animal/enterprise_patron/proc/remark_mood(kind)
	var/list/choices = mood_lines[kind]
	if(length(choices))
		remarks += pick(choices)

/mob/living/simple_animal/enterprise_patron/proc/change_mood(amount, cause)
	if(!amount || leaving || stat == DEAD)
		return FALSE
	var/wanted = guest_mood + amount
	var/reached = clamp(wanted, ENTERPRISE_MOOD_AGGRESSIVE, ENTERPRISE_MOOD_GREAT)
	if(amount > 0 && reached == guest_mood)
		return FALSE
	guest_mood = reached
	mood_cause = cause
	show_mood_change(amount > 0)
	if(wanted < ENTERPRISE_MOOD_AGGRESSIVE)
		remark(ENTERPRISE_PATRON_LINE_FED_UP)
		enterprise?.note_chronicle("guest_fed_up", list("guest" = guest_kind))
		start_leaving()
	enterprise?.guests_changed()
	return TRUE

/mob/living/simple_animal/enterprise_patron/proc/show_mood_change(better)
	var/mutable_appearance/look = mutable_appearance('icons/mob/overhead_effects.dmi', "", ABOVE_ALL_MOB_LAYER)
	look.pixel_y = 12
	var/atom/movable/flick_visual/sign = flick_overlay_view(look, 2 SECONDS)
	sign.vis_flags = VIS_INHERIT_ID | VIS_INHERIT_PLANE
	flick(better ? "relief" : "stress", sign)

/mob/living/simple_animal/enterprise_patron/proc/get_taste(level)
	if(level > guest_status)
		return 1
	return level < guest_status - 1 ? -1 : 0

/mob/living/simple_animal/enterprise_patron/proc/get_appetite(list/item)
	. = get_taste(item["tier"]) < 0 ? 1 : ENTERPRISE_TASTE_WEIGHT
	if(guest_status >= ENTERPRISE_STATUS_RESPECTED)
		. *= item["price"]
	else if(guest_status == ENTERPRISE_STATUS_RABBLE)
		. *= ENTERPRISE_THRIFT_WEIGHT / item["price"]
	return max(round(.), 1)

/mob/living/simple_animal/enterprise_patron/proc/judge_place(datum/enterprise_room/place)
	if(!place || (place.kind in judged_places))
		return
	judged_places += place.kind
	var/taste = get_taste(place.level)
	if(taste > 0 && !place.is_in_order())
		return
	change_mood(taste, taste > 0 ? ENTERPRISE_MOOD_CAUSE_PLACE_GOOD : ENTERPRISE_MOOD_CAUSE_PLACE_BAD)

/mob/living/simple_animal/enterprise_patron/proc/mind_throw(spilled)
	if(!COOLDOWN_FINISHED(src, throw_cooldown) || (!spilled && meal_order?.forgives_throws))
		return
	COOLDOWN_START(src, throw_cooldown, ENTERPRISE_MOOD_THROW_COOLDOWN)
	remark_mood(spilled ? ENTERPRISE_PATRON_LINE_SPILLED : ENTERPRISE_PATRON_LINE_THROWN)
	enterprise?.note_chronicle("guest_upset", list("guest" = guest_kind, "spilled" = !!spilled))
	change_mood(spilled ? -2 : -1, spilled ? ENTERPRISE_MOOD_CAUSE_SPILLED : ENTERPRISE_MOOD_CAUSE_THROWN)

/mob/living/simple_animal/enterprise_patron/proc/fill_purse()
	if(!enterprise)
		return
	var/list/limits = enterprise.purses[guest_status + 1]
	purse = max(purse, rand(limits[1], limits[2]))

/mob/living/simple_animal/enterprise_patron/proc/spend(amount)
	. = clamp(amount, 0, purse)
	purse -= .

/mob/living/simple_animal/enterprise_patron/proc/start_day()
	fill_purse()
	rounds_had = 0
	drunkenness = 0
	heard_music = FALSE
	guest_mood -= SIGN(guest_mood)
	mood_cause = null

/mob/living/simple_animal/enterprise_patron/proc/get_standing_text(russian)
	var/static/list/statuses = list("rabble", "commoners", "respected folk", "nobility")
	var/static/list/statuses_ru = list("чернь", "простолюдины", "уважаемый люд", "благородные")
	var/static/list/moods = list("aggressive", "lousy", "neutral", "good", "great")
	var/static/list/moods_ru = list("агрессивное", "паршивое", "нейтральное", "хорошее", "отличное")
	var/rank = guest_status + 1
	var/index = guest_mood - ENTERPRISE_MOOD_AGGRESSIVE + 1
	return russian ? "Сословие: [statuses_ru[rank]]. Настроение: [moods_ru[index]]." : "Standing: [statuses[rank]]. Mood: [moods[index]]."

/datum/enterprise_order
	var/datum/weakref/server
	var/turf/served_at

/datum/enterprise_order/proc/wants_another()
	return FALSE

/datum/enterprise_order/proc/order_again()
	return null

/datum/enterprise_order/proc/has_cutlery()
	for(var/turf/spot as anything in watched)
		for(var/obj/item/kitchen/thing in spot)
			if(is_cutlery(thing))
				return TRUE
	return FALSE

/datum/enterprise_order/proc/judge_dish(obj/item/reagent_containers/food/snacks/dish)
	. = 0
	var/tier = enterprise.get_order_dish_tier(dish_type)
	var/obj/item/plate/plate = dish.loc
	if(istype(plate))
		if(plate.dirty)
			.--
		else if(has_cutlery())
			tier++
	. += patron.get_taste(tier)
	if(ispath(dish.eat_effect, /datum/status_effect/buff/foodbuff))
		.++

/datum/enterprise_order/proc/judge_drink(obj/item/reagent_containers/cup)
	var/tier = 0
	for(var/drink in drink_types)
		if(cup.reagents.get_reagent_amount(drink) > 0)
			tier = max(tier, enterprise.get_order_drink_tier(drink))
	return patron.get_taste(tier)

/datum/enterprise_order/proc/judge_service(obj/item/reagent_containers/food/snacks/dish, obj/item/reagent_containers/cup)
	var/points = 0
	if(deadline - world.time >= get_wait() * ENTERPRISE_MOOD_QUICK_SHARE)
		points++
	if(dish)
		points += judge_dish(dish)
	if(cup)
		points += judge_drink(cup)
	patron.change_mood(SIGN(points) * CEILING(abs(points) / 2, 1), points > 0 ? ENTERPRISE_MOOD_CAUSE_ORDER_GOOD : ENTERPRISE_MOOD_CAUSE_ORDER_BAD)

/datum/enterprise_order/proc/give_tip(amount)
	var/mob/living/receiver = server?.resolve()
	if(receiver && (receiver.stat != CONSCIOUS || receiver.z != patron.z || get_dist(receiver, patron) > ENTERPRISE_TIP_REACH))
		receiver = null
	var/list/coins = enterprise_make_coins(amount, served_at || get_turf(patron))
	var/handed = receiver && prob(ENTERPRISE_TUCK_CHANCE) && patron.may_court(receiver) && patron.tuck_coins(receiver, coins)
	for(var/obj/item/coin/coin as anything in coins)
		if(receiver && (receiver.put_in_active_hand(coin) || receiver.put_in_inactive_hand(coin)))
			handed = TRUE
			continue
		coin.pixel_x = coin.base_pixel_x + rand(-8, 8)
		coin.pixel_y = coin.base_pixel_y + rand(-5, 5)
	patron.remark_mood(ENTERPRISE_PATRON_LINE_TIP)
	playsound(patron, 'sound/foley/coins1.ogg', 50, TRUE, -2)
	if(!handed)
		patron.visible_message(span_notice("[patron] leaves a tip on the table."))
		return
	patron.visible_message(span_notice("[patron] tips [receiver]."), ignored_mobs = list(receiver))
	to_chat(receiver, span_notice(get_preferred_ui_language(receiver) == "ru" ? "Гость даёт мне чаевые: [amount]." : "The guest gives me a tip: [amount]."))
