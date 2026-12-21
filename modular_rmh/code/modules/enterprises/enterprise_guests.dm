/obj/effect/mob_spawn/enterprise_guest
	name = "tavern guest look"
	abstract_type = /obj/effect/mob_spawn/enterprise_guest
	density = FALSE
	mob_type = /mob/living/carbon/human
	mob_species = /datum/species/human/northern
	randomise_dna = TRUE
	gender = MALE
	var/greying = FALSE

/obj/effect/mob_spawn/enterprise_guest/special(mob/living/spawned_mob, mob/mob_possessor, apply_prefs, preview_only = FALSE)
	if(ishuman(spawned_mob))
		spawned_mob.gender = gender
	. = ..()
	tint_hair(spawned_mob)

/obj/effect/mob_spawn/enterprise_guest/proc/tint_hair(mob/living/carbon/human/guest)
	var/datum/species/species = guest.dna?.species
	var/list/tones = (greying || prob(ENTERPRISE_LOOK_GREY_CHANCE)) ? species?.get_oldhc_list() : species?.get_hairc_list()
	if(!length(tones))
		return
	var/tone = sanitize_hexcolor(tones[pick(tones)], 6, TRUE)
	for(var/slot in list(BODYPART_FEATURE_HAIR, BODYPART_FEATURE_FACIAL_HAIR))
		var/datum/bodypart_feature/hair/hair = guest.get_bodypart_feature_of_slot(slot)
		if(istype(hair))
			hair.hair_color = tone
			hair.accessory_colors = tone

/obj/effect/mob_spawn/enterprise_guest/equip(mob/living/spawned_mob)
	var/mob/living/carbon/human/guest = spawned_mob
	if(!istype(guest))
		return
	if(outfit)
		guest.equipOutfit(outfit, TRUE)
	if(!is_covered(guest, CHEST))
		cover(guest, /obj/item/clothing/shirt/undershirt/colored/random, ITEM_SLOT_SHIRT)
	if(!is_covered(guest, GROIN))
		cover(guest, /obj/item/clothing/pants/tights/colored/random, ITEM_SLOT_PANTS)
	guest.update_body()

/obj/effect/mob_spawn/enterprise_guest/proc/is_covered(mob/living/carbon/human/guest, part)
	for(var/obj/item/clothing/worn in list(guest.wear_shirt, guest.wear_armor, guest.wear_pants))
		if((worn.body_parts_covered & part) || istype(worn, /obj/item/clothing/shirt/dress) || istype(worn, /obj/item/clothing/shirt/robe))
			return TRUE
	return FALSE

/obj/effect/mob_spawn/enterprise_guest/proc/cover(mob/living/carbon/human/guest, clothing_type, slot)
	var/obj/item/clothing/worn = new clothing_type(guest)
	if(!guest.equip_to_slot_if_possible(worn, slot, FALSE, TRUE, FALSE, TRUE, TRUE))
		guest.equip_to_slot(worn, slot, TRUE)

/obj/effect/mob_spawn/enterprise_guest/commoner
	outfit = /datum/outfit/towner/commoner

/obj/effect/mob_spawn/enterprise_guest/commoner/female
	gender = FEMALE

/obj/effect/mob_spawn/enterprise_guest/commoner/half_orc
	mob_species = /datum/species/halforc

/obj/effect/mob_spawn/enterprise_guest/burgess
	outfit = /datum/outfit/towner/burgess

/obj/effect/mob_spawn/enterprise_guest/burgess/female
	gender = FEMALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/passenger
	outfit = /datum/outfit/towner/passenger
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/passenger/female
	gender = FEMALE
	mob_species = /datum/species/elf/snow

/obj/effect/mob_spawn/enterprise_guest/patrician
	outfit = /datum/outfit/towner/patrician

/obj/effect/mob_spawn/enterprise_guest/patrician/female
	gender = FEMALE
	mob_species = /datum/species/elf/snow

/obj/effect/mob_spawn/enterprise_guest/miner
	outfit = /datum/outfit/towner/miner
	mob_species = /datum/species/dwarf/mountain

/obj/effect/mob_spawn/enterprise_guest/lumberjack
	outfit = /datum/outfit/towner/lumberjack
	mob_species = /datum/species/halforc

/obj/effect/mob_spawn/enterprise_guest/farmhand
	outfit = /datum/outfit/towner/farmhand

/obj/effect/mob_spawn/enterprise_guest/farmhand/female
	gender = FEMALE
	mob_species = /datum/species/demihuman

/obj/effect/mob_spawn/enterprise_guest/fisher
	outfit = /datum/outfit/towner/fisher

/obj/effect/mob_spawn/enterprise_guest/fisher/female
	gender = FEMALE

/obj/effect/mob_spawn/enterprise_guest/hunter
	outfit = /datum/outfit/towner/hunter
	mob_species = /datum/species/elf/wood

/obj/effect/mob_spawn/enterprise_guest/hunter/female
	gender = FEMALE

/obj/effect/mob_spawn/enterprise_guest/merchant
	outfit = /datum/outfit/waterdeep_merchant

/obj/effect/mob_spawn/enterprise_guest/merchant/female
	gender = FEMALE
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/tailor
	outfit = /datum/outfit/tailor
	mob_species = /datum/species/rakshari

/obj/effect/mob_spawn/enterprise_guest/tailor/female
	gender = FEMALE

/obj/effect/mob_spawn/enterprise_guest/sellsword
	outfit = /datum/outfit/adventurer_fighter/sellsword_hireling

/obj/effect/mob_spawn/enterprise_guest/sellsword/female
	gender = FEMALE
	mob_species = /datum/species/halforc

/obj/effect/mob_spawn/enterprise_guest/sellsword/dwarf
	mob_species = /datum/species/dwarf/mountain

/obj/effect/mob_spawn/enterprise_guest/bard
	outfit = /datum/outfit/towner/bard
	mob_species = /datum/species/human/halfelf

/obj/effect/mob_spawn/enterprise_guest/bard/female
	gender = FEMALE
	mob_species = /datum/species/tieberian

/obj/effect/mob_spawn/enterprise_guest/jester
	outfit = /datum/outfit/towner/jester

/obj/effect/mob_spawn/enterprise_guest/vagrant
	outfit = /datum/outfit/vagrant

/obj/effect/mob_spawn/enterprise_guest/vagrant/female
	gender = FEMALE

/mob/living/simple_animal/enterprise_patron
	var/guest_kind = "traveller"
	looks = list(
		/obj/effect/mob_spawn/enterprise_guest/passenger,
		/obj/effect/mob_spawn/enterprise_guest/passenger/female,
		/obj/effect/mob_spawn/enterprise_guest/burgess,
		/obj/effect/mob_spawn/enterprise_guest/burgess/female,
		/obj/effect/mob_spawn/enterprise_guest/commoner,
		/obj/effect/mob_spawn/enterprise_guest/commoner/female,
	)

/mob/living/simple_animal/enterprise_patron/proc/get_guest_data(russian)
	var/datum/enterprise_room/place
	switch(get_goal())
		if(ENTERPRISE_PATRON_GOAL_ROOM)
			place = lodging
		if(ENTERPRISE_PATRON_GOAL_TABLE, ENTERPRISE_PATRON_GOAL_ORDER)
			place = table_set?.room
		if(ENTERPRISE_PATRON_GOAL_BAR)
			var/obj/structure/stool = seat?.resolve()
			place = stool ? enterprise?.get_room(stool) : null
	return list(
		"id" = REF(src),
		"name" = name,
		"kind" = guest_kind,
		"goal" = get_goal(),
		"stage" = goal_stage,
		"place" = place?.get_title(russian),
		"status" = guest_status,
		"mood" = has_mood() ? guest_mood : null,
		"cause" = mood_cause,
		"drunk" = get_drunk_step(),
		"trouble" = get_trouble(),
		"regular" = !!regular,
		"order" = get_order_data(),
	)

/datum/enterprise
	var/list/guest_kinds = list()
	var/guest_calls_left = ENTERPRISE_GUEST_CALLS
	var/morning_guest_due = TRUE
	var/morning_guest_kind
	var/morning_guest_locked = FALSE

/datum/enterprise/proc/guests_changed()
	SStgui.update_uis(src)

/datum/enterprise/proc/pick_guest_type()
	var/renown = get_renown()
	var/list/weights = list()
	for(var/patron_type in guest_kinds)
		var/weight = get_guest_weight(patron_type, renown)
		if(weight > 0)
			weights[patron_type] = weight
	return length(weights) ? pickweight(weights) : null

/datum/enterprise/proc/can_receive_guests()
	return open && length(rooms) && length(guest_kinds) && length(get_open_goals())

/datum/enterprise/proc/is_exit_door(obj/structure/door/door)
	for(var/datum/weakref/door_ref as anything in exit_doors)
		if(door_ref.resolve() == door)
			return TRUE
	return FALSE

/datum/enterprise/proc/get_entrance_turf(open_only = FALSE)
	if(isnull(exit_doors))
		find_exit_doors()
	var/turf/best
	var/best_rank = INFINITY
	for(var/datum/weakref/door_ref as anything in exit_doors)
		var/obj/structure/door/door = door_ref.resolve()
		if(QDELETED(door))
			continue
		var/locked = door.locked()
		if(locked && open_only)
			continue
		var/turf/outside = get_outside_step(door)
		if(!outside)
			continue
		var/rank = exit_doors[door_ref] + (locked ? ENTERPRISE_GUEST_LOCKED_DOOR_PENALTY : 0)
		if(rank < best_rank)
			best = outside
			best_rank = rank
	return best

/datum/enterprise/proc/start_guest_day()
	guest_calls_left = ENTERPRISE_GUEST_CALLS
	morning_guest_due = TRUE
	morning_guest_kind = null
	morning_guest_locked = FALSE
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		patron.start_day()
	welcome_morning_guest()
	send_lodgers_to_order()

/datum/enterprise/proc/welcome_morning_guest()
	if(!morning_guest_due || !SSticker.HasRoundStarted())
		return null
	if(GLOB.tod != "dawn")
		morning_guest_due = FALSE
		return null
	. = admit_morning_guest()
	if(!. && morning_guest_due)
		addtimer(CALLBACK(src, PROC_REF(welcome_morning_guest)), ENTERPRISE_MORNING_RETRY, TIMER_UNIQUE)

/datum/enterprise/proc/admit_morning_guest()
	if(!can_receive_guests())
		return null
	var/turf/entrance = get_entrance_turf(TRUE)
	var/locked_out = isnull(entrance)
	if(locked_out)
		entrance = get_entrance_turf()
	var/mob/living/simple_animal/enterprise_patron/guest = welcome_guest(entrance)
	if(!guest)
		return null
	morning_guest_due = FALSE
	morning_guest_kind = guest.guest_kind
	morning_guest_locked = locked_out
	if(locked_out)
		guest.turn_away()
	log_game("[name]: [guest.name] came as the morning guest[locked_out ? " and found every way in locked" : ""].")
	guests_changed()
	return guest

/datum/enterprise/proc/call_guest(mob/user)
	if(!is_manager(user))
		return FALSE
	var/russian = get_preferred_ui_language(user) == "ru"
	if(!can_receive_guests())
		to_chat(user, span_warning(russian ? "Таверна закрыта: звать гостей некуда." : "The tavern is closed: there is nowhere to invite guests to."))
		return FALSE
	if(guest_calls_left <= 0)
		to_chat(user, span_warning(russian \
			? "Сегодня гостей уже звали: до утра больше никто не придёт." \
			: "Guests have been sent for already: nobody else will come before the morning."))
		return FALSE
	var/turf/entrance = get_entrance_turf(TRUE)
	if(!entrance)
		to_chat(user, span_warning(russian \
			? "Все входы заперты: гостю не войти." \
			: "Every way in is locked: no guest could come in."))
		return FALSE
	var/mob/living/simple_animal/enterprise_patron/guest = welcome_guest(entrance)
	if(!guest)
		return FALSE
	guest_calls_left--
	log_game("[key_name(user)] sent for a guest to the [name]: [guest.name].")
	to_chat(user, span_notice(russian \
		? "Весть послана, гость уже на пороге." \
		: "Word is out, and a guest is at the door."))
	return TRUE

/datum/enterprise/proc/get_guests_data(mob/user)
	var/list/present = list()
	var/russian = get_preferred_ui_language(user) == "ru"
	for(var/mob/living/simple_animal/enterprise_patron/patron as anything in patrons)
		present += list(patron.get_guest_data(russian))
	return list(
		"calls_left" = guest_calls_left,
		"calls_max" = ENTERPRISE_GUEST_CALLS,
		"can_call" = is_manager(user),
		"open" = !isnull(get_entrance_turf(TRUE)),
		"morning_due" = morning_guest_due,
		"morning_kind" = morning_guest_kind,
		"morning_locked" = morning_guest_locked,
		"present" = present,
		"regulars" = get_regulars_data(),
		"regulars_max" = get_regulars_cap(),
		"lodging" = get_lodging_data(),
		"renown" = get_renown(),
		"renown_max" = ENTERPRISE_RENOWN_MAX,
		"kinds" = get_guest_kinds_data(),
		"reviews" = get_reviews_data(),
	)
