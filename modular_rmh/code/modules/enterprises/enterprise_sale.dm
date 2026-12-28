/datum/job/adventurer_innkeeper
	title = "Adventurer Innkeeper"
	tutorial = "You kept a tavern once. It has been sold, and the road is your home now."
	department_flag = ADVENTURERS
	faction = FACTION_NEUTRAL
	total_positions = 0
	spawn_positions = 0
	job_flags = (JOB_SHOW_IN_CREDITS | JOB_EQUIP_RANK)
	selection_color = JCOLOR_ADVENTURERS

/datum/enterprise
	var/list/absence_limits = list(3 HOURS, 6 HOURS, 12 HOURS, 24 HOURS, 24 HOURS)
	var/absent_since = 0
	var/owner_room_name

/datum/enterprise/tavern
	owner_room_name = "Tavern Owner's Room"

/datum/enterprise/proc/get_absence_limit(level = keeper_level)
	return get_level_entry(absence_limits, level)

/datum/enterprise/proc/describe_absence_rule(russian)
	var/hours = describe_hours(get_absence_limit(), russian)
	return russian \
		? "Предприятия ещё в разработке, поэтому трактирщик пока считается ролью высокого приоритета. Если выйти из игры больше чем на [hours], таверну продадут: место освободится для другого, на счёт придёт [ENTERPRISE_SALE_SHARE]% заработанного за раунд, и столько же засчитают в опыт." \
		: "Enterprises are still in development, so for now the innkeeper counts as a high-priority role. Leave the game for more than [hours], and the tavern is sold: the place opens for someone else, [ENTERPRISE_SALE_SHARE]% of what you earned this round comes to your account, and as much is counted as experience."

/datum/enterprise/proc/watch_owner(mob/living/carbon/human/owner)
	var/mob/living/former = get_owner()
	if(former)
		UnregisterSignal(former, COMSIG_MOB_LOGOUT)
	owner_ref = WEAKREF(owner)
	if(!owner_ref)
		return
	RegisterSignal(owner, COMSIG_MOB_LOGOUT, PROC_REF(start_absence))
	start_absence()

/datum/enterprise/proc/start_absence()
	SIGNAL_HANDLER
	absent_since = world.time
	addtimer(CALLBACK(src, PROC_REF(end_absence)), get_absence_limit(), TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/enterprise/proc/end_absence()
	var/mob/living/carbon/human/owner = get_owner()
	if(!owner_ckey || audience.is_here(owner))
		return FALSE
	var/left = absent_since + get_absence_limit() - world.time
	if(left > 0)
		addtimer(CALLBACK(src, PROC_REF(end_absence)), left, TIMER_UNIQUE | TIMER_OVERRIDE)
		return FALSE
	return sell_house(owner)

/datum/enterprise/proc/free_owner_place()
	for(var/role_type in owner_jobs)
		var/datum/job/role = SSjob.GetJobType(role_type)
		if(role?.current_positions > 0)
			role.adjust_current_positions(-1)
			return TRUE
	return FALSE

/datum/enterprise/proc/get_owner_room()
	RETURN_TYPE(/datum/enterprise_room)
	for(var/datum/enterprise_room/room as anything in rooms)
		if(owner_room_name && room.name == owner_room_name)
			return room
	return null

/datum/enterprise/proc/sell_house(mob/living/carbon/human/seller)
	if(!free_owner_place() && !seller)
		return FALSE
	var/datum/enterprise_employee/record = get_employee(seller)
	if(record)
		pay_employee(record)
	var/list/note = list("paid" = pay_seller(seller))
	note["experience"] = bank_experience(ENTERPRISE_SALE_SHARE)
	log_game("[name]: [seller ? key_name(seller) : owner_ckey] was away for too long, so the house is sold: [note["paid"]] paid out[note["experience"] ? ", [ENTERPRISE_SALE_SHARE]% of the experience counted" : ""].")
	note_chronicle("tavern_sold", list("who" = record?.name, "paid" = note["paid"]))
	release_regulars()
	if(seller)
		if(record)
			retire_owner(record)
			record.title = /datum/job/adventurer_innkeeper::title
		take_house_keys(seller)
		take_owner_role(seller)
		if(seller.stat != DEAD)
			send_away(seller, note)
		leave_word(seller, describe_sale(note, FALSE), describe_sale(note, TRUE))
	clear_owner()
	return TRUE

/datum/enterprise/proc/pay_seller(mob/living/carbon/human/seller)
	var/payout = round(earned_round * ENTERPRISE_SALE_SHARE / 100)
	if(!seller || payout <= 0)
		return 0
	SStreasury.create_bank_account(seller)
	if(!enterprise_credit_account(seller, payout, "[name] sale"))
		return 0
	book_balance -= min(book_balance, payout)
	return payout

/datum/enterprise/proc/take_house_keys(mob/living/carbon/human/seller)
	for(var/obj/item/key/key in seller.get_all_gear())
		var/datum/enterprise_room/room = get_key_room(key)
		if(is_house_key(key) && !room?.is_tenant(seller))
			qdel(key)

/datum/enterprise/proc/take_owner_role(mob/living/carbon/human/seller)
	if(!is_type_in_list(seller.mind?.assigned_role, owner_jobs))
		return FALSE
	var/datum/job/role = SSjob.GetJobType(/datum/job/adventurer_innkeeper)
	seller.job = role.title
	seller.mind.set_assigned_role(role)
	role.adjust_current_positions(1)
	var/list/actor = GLOB.actors_list[seller.mobid]
	if(actor)
		actor["title"] = role.title
	return TRUE

/datum/enterprise/proc/send_away(mob/living/carbon/human/seller, list/note)
	var/datum/enterprise_room/room = get_owner_room()
	if(room)
		note["banked"] = pack_things(room, seller, room.get_loose_items())
	arm_adventurer(seller, note)
	var/mob/living/body = get_movable_body(seller)
	if(body && contains(body))
		drive_off(body, get_entrance_turf())

/datum/enterprise/proc/arm_adventurer(mob/living/carbon/human/seller, list/note)
	var/static/list/arms = list(
		/datum/attribute/skill/combat/swords = list(/obj/item/weapon/sword/arming),
		/datum/attribute/skill/combat/knives = list(/obj/item/weapon/knife/dagger/steel),
		/datum/attribute/skill/combat/polearms = list(/obj/item/weapon/polearm/spear),
		/datum/attribute/skill/combat/axesmaces = list(/obj/item/weapon/axe/iron),
		/datum/attribute/skill/combat/whipsflails = list(/obj/item/weapon/flail),
		/datum/attribute/skill/combat/bows = list(/obj/item/gun/ballistic/revolver/grenadelauncher/bow/short, /obj/item/ammo_holder/quiver/arrows),
		/datum/attribute/skill/combat/crossbows = list(/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow, /obj/item/ammo_holder/quiver/bolts),
	)
	var/list/unlearnt = list()
	for(var/skill in arms)
		if(seller.get_skill_level(skill) < ENTERPRISE_SALE_SKILL)
			unlearnt += skill
	var/chosen = pick(length(unlearnt) ? unlearnt : arms)
	seller.adjust_skillrank_up_to(chosen, ENTERPRISE_SALE_SKILL, TRUE)
	for(var/thing_type in arms[chosen])
		var/obj/item/thing = new thing_type(get_turf(seller))
		var/carried = put_on(seller, thing) || seller.put_in_hands(thing, forced = TRUE)
		if(!carried)
			bank_things(null, seller, list(thing))
		if(!note["weapon"])
			note["weapon"] = thing.name
			note["weapon_banked"] = !carried

/datum/enterprise/proc/describe_sale(list/note, russian)
	var/list/lines = list(russian \
		? "Меня слишком долго не было, и таверну пришлось продать." \
		: "I was away for too long, and the tavern had to be sold.")
	if(note["paid"])
		lines += russian ? "За неё на мой счёт пришло [note["paid"]]." : "It has brought [note["paid"]] to my account."
	if(note["experience"])
		lines += russian ? "Из опыта за раунд мне засчитали [ENTERPRISE_SALE_SHARE]%." : "[ENTERPRISE_SALE_SHARE]% of this round's experience is counted for me."
	lines += describe_belongings(note, russian, "Мои", "My", "", "are")
	if(note["weapon"])
		lines += russian \
			? "Теперь я искатель приключений и умею обращаться с оружием, которое [note["weapon_banked"] ? "ждёт меня в банке" : "при мне"]: [note["weapon"]]." \
			: "I am an adventurer now and know how to use the weapon [note["weapon_banked"] ? "that waits for me at the bank" : "I carry"]: [note["weapon"]]."
	list_clear_nulls(lines)
	return lines.Join(" ")

/datum/enterprise/proc/clear_owner()
	watch_owner(null)
	owner_ckey = null
	owner_earned = 0
	owner_grades = list()
	spent_grades = list()
	shift_records = list()
	earned_round = 0
	player_money = 0
	coins_out = 0
	takeover_debt = 0
	keeper_level = owner_level
	SStgui.update_uis(src)
