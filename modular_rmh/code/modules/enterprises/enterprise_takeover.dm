/datum/enterprise
	var/keeper_level = 0
	var/takeover_debt = 0
	var/list/spent_by = list()

/datum/enterprise/proc/get_rooms_worth()
	. = 0
	for(var/datum/enterprise_room/room as anything in rooms)
		if(room.leader || !room.template)
			continue
		for(var/level in 1 to room.level)
			. += get_level_value(upgrade_costs, level)

/datum/enterprise/proc/get_grant_worth(level)
	var/list/kept_levels = list()
	for(var/datum/enterprise_room/room as anything in rooms)
		kept_levels[room] = room.level
		room.level = ENTERPRISE_LEVEL_BARE
	grant_owner_rooms(level, FALSE)
	. = get_rooms_worth()
	for(var/datum/enterprise_room/room as anything in rooms)
		room.level = kept_levels[room]
	price_keys()

/datum/enterprise/proc/get_finish()
	. = 0
	for(var/datum/enterprise_room/room as anything in rooms)
		. += room.level

/datum/enterprise/proc/get_experience_share()
	return owner_level > keeper_level ? ENTERPRISE_TAKEOVER_EXPERIENCE : 100

/datum/enterprise/proc/get_round_experience(percent = 100)
	return round(earned_round * (get_experience_share() / 100) * (percent / 100))

/datum/enterprise/proc/take_over(mob/living/carbon/human/owner)
	takeover_debt = round(max(get_rooms_worth() - get_grant_worth(keeper_level), 0) * ENTERPRISE_TAKEOVER_SHARE / 100)
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		var/mob/living/former = record.get_mob()
		if(record.rank >= ENTERPRISE_RANK_OWNER && former != owner && !audience.is_here(former))
			retire_owner(record)
	note_chronicle("tavern_taken", list("who" = owner.real_name, "paid" = takeover_debt))
	log_game("[key_name(owner)] takes over the [name] of level [owner_level] with their own level [keeper_level] and owes [takeover_debt] for its rooms.")

/datum/enterprise/proc/retire_owner(datum/enterprise_employee/record)
	record.dismissed = TRUE
	record.base_rank = ENTERPRISE_RANK_WORKER
	record.rank = ENTERPRISE_RANK_WORKER
	record.wage = ENTERPRISE_WAGE_DEFAULT
	quit_shifts(record.get_mob())

/datum/enterprise/proc/pay_takeover(amount)
	. = min(round(amount * ENTERPRISE_TAKEOVER_PAYMENT / 100), takeover_debt)
	takeover_debt -= .
	var/mob/living/owner = get_owner()
	if(. && !takeover_debt && owner)
		leave_word(owner, "The debt for the tavern is paid, and what I earn counts as experience now.", "Долг за таверну выплачен, теперь заработок идёт в опыт.")

/datum/enterprise/proc/describe_takeover(russian)
	var/list/lines = list()
	if(takeover_debt)
		lines += russian \
			? "Таверна досталась мне от прежнего трактирщика со всем добром, и за неё с меня причитается [takeover_debt]. В счёт долга уходит [ENTERPRISE_TAKEOVER_PAYMENT]% выручки, и пока он не выплачен, опыта не прибавится." \
			: "The tavern has come to me from its former innkeeper with all its goods, and I owe [takeover_debt] for it. [ENTERPRISE_TAKEOVER_PAYMENT]% of the takings go towards the debt, and until it is paid I gain no experience."
	var/share = get_experience_share()
	if(share < 100)
		lines += russian \
			? "Таверна лучше моего уровня, поэтому [takeover_debt ? "потом " : ""]в опыт пойдёт [share]% заработка." \
			: "The tavern is better than my level, so [share]% of what I earn [takeover_debt ? "after that " : ""]counts as experience."
	return lines
