/datum/enterprise_employee
	var/uid
	var/datum/weakref/mind_ref
	var/name
	var/title
	var/base_rank = ENTERPRISE_RANK_WORKER
	var/rank = ENTERPRISE_RANK_WORKER
	var/wage = ENTERPRISE_WAGE_DEFAULT
	var/dismissed = FALSE
	var/shifts = 0
	var/paid = 0

/datum/enterprise_employee/proc/get_mob()
	var/datum/mind/mind = mind_ref?.resolve()
	return mind?.current

/datum/enterprise
	var/alist/employees = alist()
	var/employee_seq = 0

/datum/enterprise/proc/get_job_rank(datum/job/role)
	if(is_type_in_list(role, owner_jobs))
		return ENTERPRISE_RANK_OWNER
	if(is_type_in_list(role, manager_jobs))
		return ENTERPRISE_RANK_MANAGER
	return is_type_in_list(role, staff_jobs) ? ENTERPRISE_RANK_WORKER : ENTERPRISE_RANK_NONE

/datum/enterprise/proc/get_employee(mob/user)
	RETURN_TYPE(/datum/enterprise_employee)
	var/datum/mind/mind = user?.mind
	if(!mind)
		return null
	var/datum/enterprise_employee/record = employees[WEAKREF(mind)]
	if(record)
		return record
	var/rank = get_job_rank(mind.assigned_role)
	return rank ? add_employee(user, rank) : null

/datum/enterprise/proc/add_employee(mob/user, rank)
	RETURN_TYPE(/datum/enterprise_employee)
	var/datum/enterprise_employee/record = new
	record.uid = ++employee_seq
	record.mind_ref = WEAKREF(user.mind)
	record.name = user.real_name
	record.title = user.mind.assigned_role?.title
	record.base_rank = rank
	record.rank = rank
	if(rank >= ENTERPRISE_RANK_OWNER)
		record.wage = 0
	employees[record.mind_ref] = record
	return record

/datum/enterprise/proc/get_employee_by_id(uid)
	RETURN_TYPE(/datum/enterprise_employee)
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		if(record.uid == uid)
			return record
	return null

/datum/enterprise/proc/get_rank(mob/user)
	var/datum/enterprise_employee/record = get_employee(user)
	return (record && !record.dismissed) ? record.rank : ENTERPRISE_RANK_NONE

/datum/enterprise/proc/is_owner(mob/user)
	return get_rank(user) >= ENTERPRISE_RANK_PARTNER

/datum/enterprise/proc/is_manager(mob/user)
	return get_rank(user) >= ENTERPRISE_RANK_MANAGER

/datum/enterprise/proc/is_staff(mob/user)
	return get_rank(user) >= ENTERPRISE_RANK_WORKER

/datum/enterprise/proc/can_command(mob/user, datum/enterprise_employee/record)
	return is_owner(user) && record && record.rank < get_rank(user)

/datum/enterprise/proc/get_recruits(mob/user)
	var/list/found = list()
	for(var/mob/living/carbon/human/candidate in view(ENTERPRISE_HIRE_REACH, user))
		if(candidate != user && candidate.mind && candidate.stat == CONSCIOUS && audience.is_here(candidate) && !is_staff(candidate))
			found += candidate
	return found

/datum/enterprise/proc/offer_job(mob/living/user, ref)
	var/mob/living/carbon/human/candidate = istext(ref) ? (locate(ref) in get_recruits(user)) : null
	if(!candidate || !is_owner(user) || !press(user, "offer [candidate.real_name]"))
		return FALSE
	INVOKE_ASYNC(src, PROC_REF(ask_recruit), user, candidate)
	return FALSE

/datum/enterprise/proc/ask_recruit(mob/living/user, mob/living/carbon/human/candidate)
	var/russian = get_preferred_ui_language(user) == "ru"
	var/candidate_russian = get_preferred_ui_language(candidate) == "ru"
	to_chat(user, span_notice(russian ? "Я предлагаю [candidate.real_name] место в таверне." : "I offer [candidate.real_name] a place in the tavern."))
	var/agreed = audience.agrees(candidate, \
		candidate_russian ? "[user.real_name] зовёт меня работать в таверне. За каждую смену платят [ENTERPRISE_WAGE_DEFAULT] на счёт, остальное можно обсудить." : "[user.real_name] asks me to work in the tavern. A shift pays [ENTERPRISE_WAGE_DEFAULT] to my account, the rest is up for a talk.", \
		candidate_russian ? "Работа в таверне" : "Work in the tavern", \
		candidate_russian ? "Согласиться" : "Agree", \
		candidate_russian ? "Отказаться" : "Refuse")
	if(QDELETED(src) || QDELETED(user) || QDELETED(candidate) || !candidate.mind)
		return FALSE
	if(!agreed || !is_owner(user) || is_staff(candidate))
		to_chat(user, span_warning(russian ? "[candidate.real_name] отвечает отказом." : "[candidate.real_name] turns the offer down."))
		return FALSE
	var/datum/enterprise_employee/record = get_employee(candidate) || add_employee(candidate, ENTERPRISE_RANK_WORKER)
	record.dismissed = FALSE
	record.rank = record.base_rank
	log_game("[key_name(user)] hired [key_name(candidate)] to the [name].")
	note_chronicle("hired", list("who" = candidate.real_name))
	to_chat(candidate, span_notice(candidate_russian ? "Теперь я работаю в таверне: книга на постаменте открыта и для меня." : "I work in the tavern now: the ledger on the pedestal is open to me too."))
	to_chat(user, span_notice(russian ? "[candidate.real_name] теперь в списке персонала." : "[candidate.real_name] is on the staff now."))
	SStgui.update_uis(src)
	return TRUE

/datum/enterprise/proc/dismiss_employee(mob/user, datum/enterprise_employee/record)
	if(!can_command(user, record) || record.dismissed || !press(user, "dismiss [record.uid]"))
		return FALSE
	record.dismissed = TRUE
	record.rank = record.base_rank
	var/mob/living/dismissed = record.get_mob()
	for(var/id in shifts)
		var/datum/enterprise_shift/shift = shifts[id]
		shift.quit(dismissed)
	if(dismissed)
		to_chat(dismissed, span_warning(get_preferred_ui_language(dismissed) == "ru" ? "Меня уволили из таверны." : "I have been dismissed from the tavern."))
	log_game("[key_name(user)] dismissed [record.name] from the [name].")
	note_chronicle("fired", list("who" = record.name))
	return TRUE

/datum/enterprise/proc/recall_employee(mob/user, datum/enterprise_employee/record)
	if(!can_command(user, record) || !record.dismissed || !press(user, "recall [record.uid]"))
		return FALSE
	record.dismissed = FALSE
	var/mob/living/recalled = record.get_mob()
	if(recalled)
		to_chat(recalled, span_notice(get_preferred_ui_language(recalled) == "ru" ? "Меня взяли обратно в таверну." : "I have been taken back to the tavern."))
	note_chronicle("hired", list("who" = record.name))
	return TRUE

/datum/enterprise/proc/set_partner(mob/user, datum/enterprise_employee/record, partner)
	if(get_rank(user) < ENTERPRISE_RANK_OWNER || !can_command(user, record) || record.dismissed)
		return FALSE
	var/new_rank = partner ? ENTERPRISE_RANK_PARTNER : record.base_rank
	if(record.rank == new_rank || !press(user, "partner [record.uid]"))
		return FALSE
	record.rank = new_rank
	var/mob/living/raised = record.get_mob()
	if(raised)
		var/russian = get_preferred_ui_language(raised) == "ru"
		if(partner)
			to_chat(raised, span_notice(russian ? "Теперь я совладелец таверны." : "I am a co-owner of the tavern now."))
		else
			to_chat(raised, span_warning(russian ? "Я больше не совладелец таверны." : "I am no longer a co-owner of the tavern."))
	log_game("[key_name(user)] made [record.name] [partner ? "a co-owner" : "an ordinary employee"] of the [name].")
	note_chronicle(partner ? "promoted" : "demoted", list("who" = record.name))
	return TRUE

/datum/enterprise/proc/set_wage(mob/user, datum/enterprise_employee/record, wage)
	if(!can_command(user, record) || !isnum(wage))
		return FALSE
	record.wage = clamp(round(wage), 0, ENTERPRISE_WAGE_MAX)
	return TRUE

/datum/enterprise/proc/pay_wage(mob/living/carbon/human/worker, share)
	var/datum/enterprise_employee/record = get_employee(worker)
	if(!record || !istype(worker))
		return 0
	record.shifts++
	var/due = round(record.wage * clamp(share, 0, 1), 1)
	if(due <= 0)
		return 0
	var/russian = get_preferred_ui_language(worker) == "ru"
	var/paid = min(due, book_balance)
	if(paid <= 0)
		to_chat(worker, span_warning(russian ? "В кассе пусто: платить за смену нечем." : "The ledger is empty: there is nothing to pay for the shift with."))
		return 0
	book_balance -= paid
	record.paid += paid
	enterprise_give_money(worker, paid)
	to_chat(worker, span_notice(russian ? "За смену мне заплатили [paid]." : "The shift has paid me [paid]."))
	return paid

/datum/enterprise/proc/get_people_data(mob/user)
	var/list/people = list()
	var/rank = get_rank(user)
	var/datum/enterprise_employee/own = get_employee(user)
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		var/commanded = can_command(user, record)
		people += list(list(
			"id" = record.uid,
			"name" = record.name,
			"title" = record.title,
			"rank" = record.rank,
			"wage" = (commanded || record == own || rank >= ENTERPRISE_RANK_PARTNER) ? record.wage : null,
			"dismissed" = record.dismissed,
			"here" = audience.is_here(record.get_mob()),
			"shifts" = record.shifts,
			"paid" = record.paid,
			"commanded" = commanded,
		))
	return people

/datum/enterprise/proc/get_staff_data(mob/user)
	var/rank = get_rank(user)
	var/list/recruits = list()
	if(rank >= ENTERPRISE_RANK_PARTNER)
		for(var/mob/living/carbon/human/candidate as anything in get_recruits(user))
			recruits += list(list("id" = REF(candidate), "name" = candidate.real_name))
	return list(
		"rank" = rank,
		"people" = get_people_data(user),
		"recruits" = recruits,
		"wage_max" = ENTERPRISE_WAGE_MAX,
	)

/datum/enterprise/proc/staff_act(action, list/params, mob/user)
	switch(action)
		if("offer_job")
			return offer_job(user, params["ref"])
		if("dismiss")
			return dismiss_employee(user, get_employee_by_id(params["id"]))
		if("recall")
			return recall_employee(user, get_employee_by_id(params["id"]))
		if("partner")
			return set_partner(user, get_employee_by_id(params["id"]), params["partner"])
		if("wage")
			return set_wage(user, get_employee_by_id(params["id"]), params["wage"])
	return null
