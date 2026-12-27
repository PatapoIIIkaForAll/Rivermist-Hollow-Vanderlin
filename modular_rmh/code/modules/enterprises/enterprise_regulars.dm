/datum/enterprise_regular
	var/uid = 0
	var/datum/enterprise/enterprise
	var/name
	var/mob/living/simple_animal/enterprise_patron/patron_type
	var/look_type
	var/look_variant = 1
	var/favourite
	var/visits = 0
	var/trust = ENTERPRISE_REGULAR_TRUST
	var/treats = 0
	var/visited_day = -1
	var/datum/weakref/guest_ref

/datum/enterprise_regular/New(datum/enterprise/enterprise)
	src.enterprise = enterprise
	uid = ++enterprise.regular_seq
	enterprise.regulars += src

/datum/enterprise_regular/Destroy()
	var/mob/living/simple_animal/enterprise_patron/guest = get_guest()
	if(guest)
		guest.regular = null
	if(enterprise)
		enterprise.regulars -= src
	enterprise = null
	return ..()

/datum/enterprise_regular/proc/get_guest()
	RETURN_TYPE(/mob/living/simple_animal/enterprise_patron)
	return guest_ref?.resolve()

/datum/enterprise_regular/proc/get_department()
	return ispath(favourite, /datum/reagent) ? ENTERPRISE_MENU_BAR : ENTERPRISE_MENU_KITCHEN

/datum/enterprise_regular/proc/may_come(list/departments)
	return visited_day != enterprise.day_count && !get_guest() && (!departments || (get_department() in departments))

/datum/enterprise_regular/proc/remember(mob/living/simple_animal/enterprise_patron/guest)
	name = guest.real_name
	patron_type = guest.type
	look_type = guest.look_type
	look_variant = guest.look_variant
	favourite = guest.last_meal
	visits = 1
	visited_day = enterprise.day_count
	guest_ref = WEAKREF(guest)

/datum/enterprise_regular/proc/come_as(mob/living/simple_animal/enterprise_patron/guest)
	guest.regular = src
	guest_ref = WEAKREF(guest)
	visited_day = enterprise.day_count
	visits++
	guest.wear_look(look_type, look_variant)
	guest.real_name = name
	guest.name = name

/datum/enterprise_regular/proc/note_meal(datum/enterprise_order/order)
	var/mob/living/simple_animal/enterprise_patron/guest = order.patron
	if(guest.had_usual || !order.has_served(favourite))
		return
	guest.had_usual = TRUE
	if(++treats < ENTERPRISE_REGULAR_GIFT_VISITS)
		return
	treats = 0
	give_gift(order)

/datum/enterprise_regular/proc/give_gift(datum/enterprise_order/order)
	var/mob/living/simple_animal/enterprise_patron/guest = order.patron
	enterprise.give_products(order.find_server(), initial(patron_type.guest_status) + (trust >= ENTERPRISE_REGULAR_TRUST_MAX), order.served_at || get_turf(guest))
	guest.remark(ENTERPRISE_PATRON_LINE_GIFT)
	guest.visible_message(span_notice("[guest] leaves a sack for the house."))
	enterprise.note_chronicle("regular_gift", list("who" = name))
	log_game("[enterprise.name]: the regular [name] brought a gift.")

/datum/enterprise_regular/proc/judge(mob/living/simple_animal/enterprise_patron/guest)
	if(guest.meals_missed || guest.guest_mood < ENTERPRISE_MOOD_NEUTRAL)
		trust--
	else if(guest.had_usual)
		trust = min(trust + 1, ENTERPRISE_REGULAR_TRUST_MAX)
	if(trust > 0)
		return
	enterprise.note_chronicle("regular_lost", list("who" = name))
	log_game("[enterprise.name]: the regular [name] will not come back.")
	qdel(src)

/datum/enterprise_regular/proc/get_text(mob/reader)
	var/dish = enterprise_shown_name(favourite, reader)
	return get_preferred_ui_language(reader) == "ru" ? "Постоянный гость, посещений: [visits]. Любимое: [dish]." : "A regular, visits: [visits]. Favourite: [dish]."

/datum/enterprise_regular/proc/get_data(list/offered)
	return list(
		"id" = uid,
		"name" = name,
		"kind" = initial(patron_type.guest_kind),
		"status" = initial(patron_type.guest_status),
		"favourite" = enterprise_name_of(favourite),
		"favourite_ru" = enterprise_name_of(favourite, TRUE),
		"offered" = !!offered[favourite],
		"visits" = visits,
		"trust" = trust,
		"state" = get_guest() ? "here" : (visited_day == enterprise.day_count ? "gone" : "due"),
	)

/datum/enterprise_regular/proc/get_save()
	return list(
		"name" = name,
		"type" = "[patron_type]",
		"look" = "[look_type]",
		"variant" = look_variant,
		"favourite" = "[favourite]",
		"visits" = visits,
		"trust" = trust,
		"treats" = treats,
	)

/datum/enterprise
	var/list/datum/enterprise_regular/regulars = list()
	var/regular_seq = 0

/datum/enterprise/proc/get_regulars_cap()
	return ENTERPRISE_REGULARS_BASE + ENTERPRISE_REGULARS_PER_LEVEL * owner_level

/datum/enterprise/proc/pick_regular(list/departments)
	RETURN_TYPE(/datum/enterprise_regular)
	var/list/datum/enterprise_regular/due = list()
	for(var/datum/enterprise_regular/regular as anything in regulars)
		if(regular.may_come(departments))
			due += regular
	return length(due) ? pick(due) : null

/datum/enterprise/proc/welcome_guest(turf/entrance, quiet = FALSE, list/departments)
	var/datum/enterprise_regular/regular = prob(ENTERPRISE_REGULAR_SHARE) ? pick_regular(departments) : null
	return regular ? welcome_regular(regular, entrance, quiet) : summon_patron(pick_guest_type(), entrance, quiet)

/datum/enterprise/proc/welcome_regular(datum/enterprise_regular/regular, turf/entrance, quiet = FALSE)
	var/mob/living/simple_animal/enterprise_patron/guest = summon_patron(regular.patron_type, entrance, TRUE)
	if(!guest)
		return null
	regular.come_as(guest)
	if(!quiet)
		note_chronicle("regular_came", list("who" = regular.name))
	return guest

/datum/enterprise/proc/win_regular(mob/living/simple_animal/enterprise_patron/guest)
	if(length(regulars) >= get_regulars_cap() || !guest.last_meal || !guest.look_type || !guest.is_pleased())
		return FALSE
	var/chance = length(regulars) ? ENTERPRISE_REGULAR_CHANCE : 100
	if(guest.guest_mood >= ENTERPRISE_MOOD_GREAT)
		chance *= 2
	if(!prob(chance))
		return FALSE
	var/datum/enterprise_regular/regular = new(src)
	regular.remember(guest)
	guest.regular = regular
	guest.remark(ENTERPRISE_PATRON_LINE_REGULAR)
	note_chronicle("regular_new", list("who" = regular.name))
	log_game("[name]: [regular.name] has become a regular, favourite [regular.favourite].")
	return TRUE

/datum/enterprise/proc/get_regulars_data()
	var/list/rows = list()
	if(!length(regulars))
		return rows
	var/list/offered = list()
	for(var/department in menu)
		for(var/list/item as anything in get_offer(department))
			offered[menu_types[item["id"]]] = TRUE
	for(var/datum/enterprise_regular/regular as anything in regulars)
		rows += list(regular.get_data(offered))
	return rows

/datum/enterprise/proc/save_regulars()
	if(!owner_ckey || (!length(regulars) && !length(read_saved(owner_ckey, "regulars"))))
		return FALSE
	var/list/saved = list()
	for(var/datum/enterprise_regular/regular as anything in regulars)
		saved += list(regular.get_save())
	return write_saved(owner_ckey, "regulars", saved)

/datum/enterprise/proc/change_regulars(ckey)
	if(owner_ckey == ckey)
		return
	release_regulars()
	get_menu_items()
	for(var/list/entry in read_saved(ckey, "regulars"))
		restore_regular(entry)

/datum/enterprise/proc/release_regulars()
	if(!owner_ckey)
		return
	save_regulars()
	for(var/datum/enterprise_regular/regular as anything in regulars.Copy())
		qdel(regular)

/datum/enterprise/proc/restore_regular(list/entry)
	var/patron_type = text2path("[entry["type"]]")
	var/look_type = text2path("[entry["look"]]")
	var/favourite = text2path("[entry["favourite"]]")
	if(!(patron_type in guest_kinds) || !ispath(look_type, /obj/effect/mob_spawn/enterprise_guest) || !(favourite in menu_types) || !istext(entry["name"]))
		return null
	var/datum/enterprise_regular/regular = new(src)
	regular.name = entry["name"]
	regular.patron_type = patron_type
	regular.look_type = look_type
	regular.look_variant = clamp(round(text2num("[entry["variant"]]") || 1), 1, ENTERPRISE_LOOK_VARIANTS)
	regular.favourite = favourite
	regular.visits = max(round(text2num("[entry["visits"]]") || 1), 1)
	regular.trust = clamp(round(text2num("[entry["trust"]]") || 1), 1, ENTERPRISE_REGULAR_TRUST_MAX)
	regular.treats = clamp(round(text2num("[entry["treats"]]") || 0), 0, ENTERPRISE_REGULAR_GIFT_VISITS - 1)
	return regular

/datum/enterprise_order/proc/has_served(wanted)
	return wanted && (dish_type == wanted || (drunk && drink_type == wanted))

/datum/enterprise_order/proc/asks_for(wanted)
	return wanted && (dish_type == wanted || drink_type == wanted)

/datum/enterprise_order/proc/find_server()
	RETURN_TYPE(/mob/living)
	var/mob/living/receiver = server?.resolve()
	return (iscarbon(receiver) && receiver.stat == CONSCIOUS && receiver.z == patron.z && get_dist(receiver, patron) <= ENTERPRISE_TIP_REACH) ? receiver : null

/mob/living/simple_animal/enterprise_patron
	var/datum/enterprise_regular/regular
	var/last_meal
	var/meals_had = 0
	var/meals_missed = 0
	var/had_usual = FALSE
	var/visit_judged = FALSE

/mob/living/simple_animal/enterprise_patron/proc/note_meal(datum/enterprise_order/order)
	meals_had++
	last_meal = order.dish_type || order.drink_type
	regular?.note_meal(order)

/mob/living/simple_animal/enterprise_patron/proc/is_pleased()
	return meals_had && !meals_missed && !robbed && !light_fingered && !is_unruly() && guest_mood >= (has_mood() ? ENTERPRISE_MOOD_NEUTRAL + 1 : ENTERPRISE_MOOD_NEUTRAL)

/mob/living/simple_animal/enterprise_patron/proc/judge_visit()
	if(visit_judged || !enterprise)
		return FALSE
	visit_judged = TRUE
	leave_review()
	if(!regular)
		return enterprise.win_regular(src)
	regular.judge(src)
	return FALSE
