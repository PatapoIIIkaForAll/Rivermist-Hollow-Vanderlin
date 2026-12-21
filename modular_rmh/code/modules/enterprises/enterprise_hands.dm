/datum/outfit/enterprise_waitress
	name = "Enterprise Waitress"
	shirt = /obj/item/clothing/shirt/dress/skyrim_taven
	shoes = /obj/item/clothing/shoes/simpleshoes

/datum/outfit/enterprise_waitress/pre_equip(mob/living/carbon/human/equipped_human, visuals_only)
	. = ..()
	if(equipped_human.gender == MALE)
		shirt = /obj/item/clothing/shirt/undershirt/colored/uncolored
		pants = /obj/item/clothing/pants/tights/colored/black
		cloak = /obj/item/clothing/cloak/apron/waist

/datum/outfit/enterprise_bard
	parent_type = /datum/outfit/towner/bard
	name = "Enterprise Bard"
	r_hand = /obj/item/instrument/lute

/datum/outfit/enterprise_bouncer
	parent_type = /datum/outfit/caravanguard
	name = "Enterprise Bouncer"
	head = null
	pants = /obj/item/clothing/pants/trou/leather

/obj/effect/mob_spawn/enterprise_guest/hand
	abstract_type = /obj/effect/mob_spawn/enterprise_guest/hand

#define ENTERPRISE_HAND_LOOK(role, look, sex, kind, dress) \
/obj/effect/mob_spawn/enterprise_guest/hand/##role { abstract_type = /obj/effect/mob_spawn/enterprise_guest/hand/##role; } \
/obj/effect/mob_spawn/enterprise_guest/hand/##role/##look { name = #look; gender = sex; mob_species = kind; outfit = dress; }

ENTERPRISE_HAND_LOOK(barman, human, MALE, /datum/species/human/northern, /datum/outfit/innkeep)
ENTERPRISE_HAND_LOOK(barman, dwarf, MALE, /datum/species/dwarf/mountain, /datum/outfit/innkeep)
ENTERPRISE_HAND_LOOK(barman, half_orc, MALE, /datum/species/halforc, /datum/outfit/innkeep)
ENTERPRISE_HAND_LOOK(barman, human_female, FEMALE, /datum/species/human/northern, /datum/outfit/innkeep)
ENTERPRISE_HAND_LOOK(barman, half_elf_female, FEMALE, /datum/species/human/halfelf, /datum/outfit/innkeep)
ENTERPRISE_HAND_LOOK(cook, human, MALE, /datum/species/human/northern, /datum/outfit/cook)
ENTERPRISE_HAND_LOOK(cook, dwarf, MALE, /datum/species/dwarf/mountain, /datum/outfit/cook)
ENTERPRISE_HAND_LOOK(cook, half_orc, MALE, /datum/species/halforc, /datum/outfit/cook)
ENTERPRISE_HAND_LOOK(cook, human_female, FEMALE, /datum/species/human/northern, /datum/outfit/cook)
ENTERPRISE_HAND_LOOK(cook, beastkin_female, FEMALE, /datum/species/demihuman, /datum/outfit/cook)
ENTERPRISE_HAND_LOOK(waitress, human_female, FEMALE, /datum/species/human/northern, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(waitress, half_elf_female, FEMALE, /datum/species/human/halfelf, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(waitress, tiefling_female, FEMALE, /datum/species/tieberian, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(waitress, beastkin_female, FEMALE, /datum/species/demihuman, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(waitress, human, MALE, /datum/species/human/northern, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(waitress, half_elf, MALE, /datum/species/human/halfelf, /datum/outfit/enterprise_waitress)
ENTERPRISE_HAND_LOOK(bard, half_elf, MALE, /datum/species/human/halfelf, /datum/outfit/enterprise_bard)
ENTERPRISE_HAND_LOOK(bard, human, MALE, /datum/species/human/northern, /datum/outfit/enterprise_bard)
ENTERPRISE_HAND_LOOK(bard, rakshari, MALE, /datum/species/rakshari, /datum/outfit/enterprise_bard)
ENTERPRISE_HAND_LOOK(bard, tiefling_female, FEMALE, /datum/species/tieberian, /datum/outfit/enterprise_bard)
ENTERPRISE_HAND_LOOK(bard, elf_female, FEMALE, /datum/species/elf/snow, /datum/outfit/enterprise_bard)
ENTERPRISE_HAND_LOOK(bouncer, half_orc, MALE, /datum/species/halforc, /datum/outfit/enterprise_bouncer)
ENTERPRISE_HAND_LOOK(bouncer, human, MALE, /datum/species/human/northern, /datum/outfit/enterprise_bouncer)
ENTERPRISE_HAND_LOOK(bouncer, dwarf, MALE, /datum/species/dwarf/mountain, /datum/outfit/enterprise_bouncer)
ENTERPRISE_HAND_LOOK(bouncer, half_orc_female, FEMALE, /datum/species/halforc, /datum/outfit/enterprise_bouncer)
ENTERPRISE_HAND_LOOK(bouncer, human_female, FEMALE, /datum/species/human/northern, /datum/outfit/enterprise_bouncer)

#undef ENTERPRISE_HAND_LOOK

/datum/enterprise_hand
	abstract_type = /datum/enterprise_hand
	var/feature
	var/role
	var/datum/enterprise/enterprise
	var/uid
	var/name
	var/gender = MALE
	var/temper = "calm"
	var/grade = 1
	var/look_type
	var/looks_root
	var/about = ""
	var/portrait = ""
	var/applicant = FALSE
	var/on_duty = FALSE
	var/resting = FALSE
	var/energy = ENTERPRISE_HAND_ENERGY
	var/energy_at = 0
	var/mood = ENTERPRISE_MOOD_NEUTRAL
	var/purse = 0
	var/debt_days = 0
	var/paid_day = -1
	var/tipped_day = -1
	var/wage = 20
	var/limit = 1
	var/list/sells = list()
	var/turf/post
	var/turf/bed
	var/turf/usual_post
	var/mob/living/simple_animal/enterprise_folk/worker/body

/datum/enterprise_hand/New(datum/enterprise/enterprise)
	src.enterprise = enterprise
	uid = ++enterprise.hand_seq

/datum/enterprise_hand/Destroy()
	SStgui.close_uis(src)
	QDEL_NULL(tryst)
	if(body)
		body.hand = null
		body.go_off()
		body = null
	if(enterprise)
		enterprise.hands -= src
		enterprise.return_advances()
	enterprise = null
	post = null
	bed = null
	usual_post = null
	return ..()

/datum/enterprise_hand/proc/get_looks(wanted_gender)
	var/list/found = list()
	for(var/obj/effect/mob_spawn/enterprise_guest/hand/look as anything in subtypesof(looks_root))
		if(!wanted_gender || initial(look.gender) == wanted_gender)
			found += look
	return found

/datum/enterprise_hand/proc/get_wage()
	return round(wage * enterprise.grade_wages[grade] / 100, 1)

/datum/enterprise_hand/proc/get_pace()
	. = enterprise.grade_paces[grade] / 100 * (1 - mood * 0.1)
	if(settle_energy() < ENTERPRISE_HAND_WEARY * 2)
		. *= 1.4

/datum/enterprise_hand/proc/change_mood(amount)
	var/reached = clamp(mood + amount, ENTERPRISE_MOOD_AGGRESSIVE, ENTERPRISE_MOOD_GREAT)
	if(reached == mood)
		return FALSE
	mood = reached
	enterprise.guests_changed()
	return TRUE

/datum/enterprise_hand/proc/take_tip(amount)
	purse += amount
	if(tipped_day != enterprise.day_count)
		tipped_day = enterprise.day_count
		change_mood(1)

/datum/enterprise_hand/proc/settle_wage()
	if(paid_day == enterprise.day_count)
		return TRUE
	if(!enterprise.spend_from_book(get_wage()))
		return FALSE
	paid_day = enterprise.day_count
	return TRUE

/datum/enterprise_hand/proc/start_work(mob/user)
	if(applicant || on_duty || body)
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	if(enterprise.count_on_duty(role) >= limit)
		to_chat(user, span_warning(russian ? "На этом месте уже есть кому работать." : "That place is already taken."))
		return FALSE
	var/turf/entrance = enterprise.get_entrance_turf()
	if(!entrance)
		to_chat(user, span_warning(russian ? "Работнику не войти: у таверны нет входа." : "The hand cannot come in: the tavern has no way in."))
		return FALSE
	if(!settle_wage())
		to_chat(user, span_warning(russian ? "Платят вперёд, за день: нужно [get_wage()], а в кассе [enterprise.book_balance]." : "The day is paid for in advance: it takes [get_wage()], and the till holds [enterprise.book_balance]."))
		return FALSE
	settle_energy()
	on_duty = TRUE
	energy_at = world.time
	body = new(entrance)
	body.join(src)
	log_game("[key_name(user)] put [name], the [role], to work in the [enterprise.name].")
	enterprise.note_chronicle("hand_on", list("who" = name, "role" = role, "paid" = get_wage()))
	enterprise.funds_changed()
	return TRUE

/datum/enterprise_hand/proc/stop_work()
	if(!on_duty)
		return FALSE
	settle_energy()
	on_duty = FALSE
	resting = FALSE
	body?.go_off()
	enterprise.return_advances()
	enterprise.note_chronicle("hand_off", list("who" = name, "role" = role))
	enterprise.guests_changed()
	return TRUE

/datum/enterprise_hand/proc/get_home()
	if(post && enterprise.contains(post))
		return post
	if(!usual_post || !enterprise.contains(usual_post) || usual_post.is_blocked_turf(TRUE))
		usual_post = find_post()
	return usual_post

/datum/enterprise_hand/proc/find_post()
	return null

/datum/enterprise_hand/proc/get_bed()
	if(bed && enterprise.contains(bed))
		return bed
	for(var/datum/enterprise_room/room as anything in enterprise.rooms)
		if(room.get_purpose() != ENTERPRISE_PURPOSE_STAFF_QUARTERS)
			continue
		for(var/obj/structure/bed/free_bed as anything in room.get_interior(/obj/structure/bed))
			if(!length(free_bed.buckled_mobs))
				return get_turf(free_bed)
	return get_home()

/datum/enterprise_hand/proc/spend_energy(amount)
	settle_energy()
	energy = max(energy - amount, 0)

/datum/enterprise_hand/proc/settle_energy()
	var/minutes = round((world.time - energy_at) / (1 MINUTES))
	if(minutes <= 0)
		return energy
	energy_at += minutes * (1 MINUTES)
	if(!on_duty)
		energy = min(energy + minutes * ENTERPRISE_HAND_REST, ENTERPRISE_HAND_ENERGY)
		return energy
	if(!resting)
		energy = max(energy - minutes, 0)
		return energy
	var/datum/enterprise_room/room = enterprise.get_room(body)
	energy = min(energy + minutes * (ENTERPRISE_HAND_REST + (room ? room.level * 2 : 0)), ENTERPRISE_HAND_ENERGY)
	if(energy >= ENTERPRISE_HAND_ENERGY)
		resting = FALSE
		if(mood < ENTERPRISE_MOOD_NEUTRAL)
			change_mood(1)
	return energy

/datum/enterprise
	var/list/hand_types = list()
	var/list/datum/enterprise_hand/hands = list()
	var/hand_seq = 0
	var/applicants_day = -1
	var/list/grade_wages = list(100, 175, 300)
	var/list/grade_paces = list(130, 100, 75)
	var/list/hand_tempers = list("cheerful", "calm", "gruff", "flirty")

/datum/enterprise/proc/get_hand(uid)
	RETURN_TYPE(/datum/enterprise_hand)
	for(var/datum/enterprise_hand/hand as anything in hands)
		if(hand.uid == uid)
			return hand
	return null

/datum/enterprise/proc/get_hand_type(role)
	for(var/datum/enterprise_hand/hand_type as anything in hand_types)
		if(initial(hand_type.role) == role && has_feature(initial(hand_type.feature)))
			return hand_type
	return null

/datum/enterprise/proc/count_on_duty(role)
	. = 0
	for(var/datum/enterprise_hand/hand as anything in hands)
		if(hand.on_duty && hand.role == role)
			.++

/datum/enterprise/proc/count_hired()
	. = 0
	for(var/datum/enterprise_hand/hand as anything in hands)
		if(!hand.applicant)
			.++

/datum/enterprise/proc/make_hand(hand_type, grade, gender)
	RETURN_TYPE(/datum/enterprise_hand)
	var/datum/enterprise_hand/hand = new hand_type(src)
	hand.grade = clamp(round(grade), 1, length(grade_wages))
	hand.look_type = pick(hand.get_looks(gender) || hand.get_looks())
	var/obj/effect/mob_spawn/enterprise_guest/hand/look = hand.look_type
	hand.gender = initial(look.gender)
	hand.name = enterprise_person_name(look)
	hand.temper = pick(hand_tempers)
	hands += hand
	return hand

/datum/enterprise/proc/refresh_applicants()
	if(applicants_day == day_count)
		return
	applicants_day = day_count
	for(var/datum/enterprise_hand/hand as anything in hands.Copy())
		if(hand.applicant)
			qdel(hand)
	var/static/list/chances = list("1" = 60, "2" = 30, "3" = 10)
	for(var/datum/enterprise_hand/hand_type as anything in hand_types)
		if(!has_feature(initial(hand_type.feature)))
			continue
		var/datum/enterprise_hand/hand = make_hand(hand_type, text2num(pickweight(chances)), null)
		hand.applicant = TRUE

/datum/enterprise/proc/pay_hands()
	var/total = 0
	var/paid = 0
	for(var/datum/enterprise_hand/hand as anything in hands.Copy())
		if(!hand.on_duty)
			continue
		if(hand.settle_wage())
			hand.debt_days = 0
			hand.change_mood(1)
			total += hand.get_wage()
			paid++
			continue
		hand.debt_days++
		hand.change_mood(-1)
		if(hand.debt_days >= ENTERPRISE_HAND_PATIENCE)
			note_chronicle("hand_quit", list("who" = hand.name, "role" = hand.role))
			qdel(hand)
	if(paid)
		note_chronicle("hand_wages", list("paid" = total, "count" = paid))

/proc/enterprise_clean_text(text, limit)
	var/static/regex/marks = regex("\[<>&\"\n\]", "g")
	return trim(marks.Replace("[text]", " "), limit)

/datum/enterprise/proc/write_hand(datum/enterprise_hand/hand, mob/user, list/params)
	var/name = enterprise_clean_text(params["name"], ENTERPRISE_HAND_NAME_MAX)
	if(length(name) > 1)
		hand.name = name
	if(params["temper"] in hand_tempers)
		hand.temper = params["temper"]
	for(var/obj/effect/mob_spawn/enterprise_guest/hand/look as anything in hand.get_looks())
		if(initial(look.name) == params["look"])
			hand.look_type = look
			hand.gender = initial(look.gender)
	hand.about = enterprise_clean_text(params["about"], ENTERPRISE_HAND_ABOUT_MAX)
	var/portrait = trim("[params["portrait"]]")
	hand.portrait = (length(portrait) && user.client?.prefs?.is_valid_headshot_link(null, portrait, TRUE)) ? portrait : ""

/datum/enterprise/proc/create_hand(mob/user, list/params)
	var/hand_type = get_hand_type(params["role"])
	var/grade = params["grade"]
	if(!hand_type || !isnum(grade) || count_hired() >= ENTERPRISE_HANDS_MAX)
		return FALSE
	var/datum/enterprise_hand/hand = make_hand(hand_type, grade, null)
	write_hand(hand, user, params)
	log_game("[key_name(user)] wrote [hand.name], the [hand.role], into the [name] ledger.")
	return TRUE

/datum/enterprise/proc/place_hand(mob/user, datum/enterprise_hand/hand, place, clear)
	var/turf/here = get_turf(user)
	if(!clear && !contains(here))
		to_chat(user, span_warning(get_preferred_ui_language(user) == "ru" ? "Это место не в таверне." : "This spot is not in the tavern."))
		return FALSE
	return hand.set_place(place, clear ? null : here)

/datum/enterprise_hand/proc/set_place(place, turf/spot)
	switch(place)
		if("post")
			post = spot
		if("bed")
			bed = spot
		else
			return FALSE
	return TRUE

/datum/enterprise/proc/hand_act(action, list/params, mob/user)
	var/static/list/actions = list("hand_create", "hand_take", "hand_edit", "hand_work", "hand_leave", "hand_fire", "hand_place", "hand_song")
	if(!(action in actions))
		return null
	if(!is_owner(user))
		return FALSE
	if(action == "hand_create")
		return press(user, action) && create_hand(user, params)
	var/static/list/places = list("post", "bed", "route")
	var/place = (params["place"] in places) ? params["place"] : null
	var/datum/enterprise_hand/hand = get_hand(params["id"])
	if(!hand || !has_feature(hand.feature) || !press(user, "[action] [hand.uid] [place]"))
		return FALSE
	switch(action)
		if("hand_take")
			if(!hand.applicant || count_hired() >= ENTERPRISE_HANDS_MAX)
				return FALSE
			hand.applicant = FALSE
			return TRUE
		if("hand_edit")
			if(hand.applicant || hand.on_duty)
				return FALSE
			write_hand(hand, user, params)
			return TRUE
		if("hand_work")
			return hand.start_work(user)
		if("hand_leave")
			return hand.stop_work()
		if("hand_fire")
			if(!hand.applicant)
				note_chronicle("fired", list("who" = hand.name))
			log_game("[key_name(user)] dismissed [hand.name], the [hand.role], from the [name].")
			qdel(hand)
			return TRUE
		if("hand_place")
			return place ? place_hand(user, hand, place, params["clear"]) : FALSE
	return hand.act(action, params, user)

/datum/enterprise_hand/proc/act(action, list/params, mob/user)
	return FALSE

/datum/enterprise_hand/proc/get_state()
	if(!on_duty)
		return "away"
	if(resting)
		return "rest"
	return body?.chore ? body.chore.id : "post"

/datum/enterprise_hand/proc/get_data()
	var/obj/effect/mob_spawn/enterprise_guest/hand/look = look_type
	return list(
		"id" = uid,
		"role" = role,
		"name" = name,
		"gender" = gender,
		"temper" = temper,
		"grade" = grade,
		"look" = initial(look.name),
		"about" = about,
		"portrait" = portrait,
		"applicant" = applicant,
		"on_duty" = on_duty,
		"state" = get_state(),
		"energy" = settle_energy(),
		"mood" = mood,
		"wage" = get_wage(),
		"debt" = debt_days,
		"posted" = !!post,
		"bedded" = !!bed,
	)

/datum/enterprise/proc/get_hands_data(mob/user)
	if(!is_owner(user))
		return null
	refresh_applicants()
	var/list/list_data = list()
	for(var/datum/enterprise_hand/hand as anything in hands)
		if(has_feature(hand.feature))
			list_data += list(hand.get_data())
	return list_data

/datum/enterprise/proc/get_hand_rules()
	var/list/rules = list()
	for(var/datum/enterprise_hand/hand_type as anything in hand_types)
		if(!has_feature(initial(hand_type.feature)))
			continue
		var/datum/enterprise_hand/sample = new hand_type(src)
		var/list/looks = list()
		for(var/obj/effect/mob_spawn/enterprise_guest/hand/look as anything in sample.get_looks())
			looks += initial(look.name)
		var/list/wages = list()
		for(var/grade in 1 to length(grade_wages))
			sample.grade = grade
			wages += sample.get_wage()
		rules += list(list("id" = sample.role, "looks" = looks, "wages" = wages, "limit" = sample.limit))
		qdel(sample)
	return rules
