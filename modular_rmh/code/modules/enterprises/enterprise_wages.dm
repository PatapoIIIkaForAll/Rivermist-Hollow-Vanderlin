/datum/enterprise_employee
	var/russian = FALSE
	var/takings = 0
	var/share_counted = 0
	var/owed_wage = 0
	var/owed_share = 0
	var/owed_tips = 0

/datum/enterprise_employee/proc/note_language(mob/worker)
	if(worker?.client)
		russian = get_preferred_ui_language(worker) == "ru"

/datum/enterprise_employee/proc/credit_shift(earned)
	shifts++
	owed_wage += wage
	takings += earned
	var/share = clamp(round(takings * ENTERPRISE_STAFF_SHARE / 100), ENTERPRISE_STAFF_SHARE_MIN, ENTERPRISE_STAFF_SHARE_MAX)
	owed_share += share - share_counted
	share_counted = share

/datum/enterprise_employee/proc/credit_tip(amount, giver)
	owed_tips += amount
	var/mob/living/worker = get_mob()
	if(worker?.client)
		to_chat(worker, span_notice(get_preferred_ui_language(worker) == "ru" ? "[giver] оставляет мне чаевые: [amount]." : "[giver] leaves me a tip: [amount]."))

/datum/enterprise_employee/proc/start_day()
	takings = 0
	share_counted = 0

/datum/enterprise_employee/proc/get_owed()
	return owed_wage + owed_share + owed_tips

/datum/enterprise_employee/proc/get_pay_note(wage, share, tips)
	var/paid = wage + share + tips
	var/left = get_owed()
	if(!paid)
		return russian \
			? "За работу в таверне мне должны [left], но платить сейчас нечем." \
			: "I am owed [left] for my work in the tavern, but there is nothing to pay it with yet."
	var/list/parts = list()
	if(wage)
		parts += russian ? "смены [wage]" : "shifts [wage]"
	if(share)
		parts += russian ? "доля выручки [share]" : "a share of the takings [share]"
	if(tips)
		parts += russian ? "чаевые [tips]" : "tips [tips]"
	. = russian \
		? "За работу в таверне на мой счёт пришло [paid]: [jointext(parts, ", ")]." \
		: "My work in the tavern has brought [paid] to my account: [jointext(parts, ", ")]."
	if(left)
		. += russian ? " Ещё [left] мне должны: на всё денег не хватило." : " I am still owed [left]: there was not enough for everything."

/datum/enterprise/proc/is_pay_time()
	return GLOB.tod == "night"

/datum/enterprise/proc/pay_day()
	var/list/datum/enterprise_employee/crew = list()
	for(var/mind_ref in employees)
		crew += employees[mind_ref]
	return pay_staff(crew)

/datum/enterprise/proc/pay_staff(list/datum/enterprise_employee/crew)
	var/spent = 0
	var/count = 0
	for(var/datum/enterprise_employee/record as anything in crew)
		var/wage = pay_employee(record)
		if(wage)
			spent += wage
			count++
	if(spent)
		note_chronicle("wages", list("paid" = spent, "count" = count))
	funds_changed()
	return spent

/datum/enterprise/proc/pay_employee(datum/enterprise_employee/record)
	var/mob/living/carbon/human/worker = record.get_mob()
	if(!record.get_owed() || !istype(worker) || worker.stat == DEAD)
		return 0
	SStreasury.create_bank_account(worker)
	var/share = min(record.owed_share, max(floor(SStreasury.treasury_value), 0))
	if(share && !SStreasury.give_money_account(share, worker, "[name] wages", FALSE))
		share = 0
	var/wage = min(record.owed_wage, book_balance)
	var/tips = record.owed_tips
	if(!enterprise_credit_account(worker, wage + tips, "[name] wages"))
		wage = 0
		tips = 0
	book_balance -= wage
	record.owed_wage -= wage
	record.owed_share -= share
	record.owed_tips -= tips
	var/paid = wage + share + tips
	record.paid += paid
	record.note_language(worker)
	log_game("[name]: [key_name(worker)] is paid [paid], [wage] of it from the till; [record.get_owed()] is still owed.")
	SStreasury.notify_payroll_mind(worker.mind, record.get_owed() ? span_warning(record.get_pay_note(wage, share, tips)) : span_notice(record.get_pay_note(wage, share, tips)))
	return wage

/datum/enterprise_shift/proc/note_presence()
	var/passed = world.time - last_tick
	last_tick = world.time
	. = FALSE
	for(var/datum/weakref/worker_ref as anything in workers)
		if(!is_present(worker_ref.resolve()))
			continue
		time_present[worker_ref] += passed
		. = TRUE

/datum/enterprise_shift/proc/has_worked(datum/weakref/worker_ref)
	return time_present[worker_ref] >= ENTERPRISE_SHIFT_LENGTH * ENTERPRISE_SHIFT_STAY

/datum/enterprise_shift/proc/is_short(mob/user)
	if(is_worker(user))
		return !has_worked(WEAKREF(user))
	for(var/datum/weakref/worker_ref as anything in workers)
		if(has_worked(worker_ref))
			return FALSE
	return TRUE

/datum/enterprise_shift/proc/get_verdict(datum/weakref/worker_ref)
	if(!served && !missed)
		return "empty"
	if(!results["stars"])
		return "poor"
	return has_worked(worker_ref) ? "counted" : "short"

/datum/enterprise_shift/proc/settle_crew(russian_summary, english_summary)
	var/pay_now = enterprise.is_pay_time()
	var/list/verdicts = list(
		"empty" = "There were no orders: the shift can be started again.",
		"poor" = "Fewer than half of the orders were served, so the shift does not count.",
		"short" = "I worked less than half of a shift, so it does not count for me.",
		"counted" = pay_now ? "The shift counts." : "The shift counts: the pay will come to my account in the evening.",
	)
	var/list/verdicts_ru = list(
		"empty" = "Заказов не было, смену можно начать заново.",
		"poor" = "Подано меньше половины заказов, и смену не засчитали.",
		"short" = "Отработано меньше половины смены, и мне её не засчитали.",
		"counted" = pay_now ? "Смена засчитана." : "Смена засчитана, плата придёт на счёт вечером.",
	)
	var/list/datum/enterprise_employee/crew = list()
	for(var/datum/weakref/worker_ref as anything in time_present)
		if(!(worker_ref in workers) && !has_worked(worker_ref))
			continue
		var/mob/living/worker = worker_ref.resolve()
		var/datum/enterprise_employee/record = enterprise.get_employee(worker)
		if(!record)
			continue
		var/verdict = get_verdict(worker_ref)
		if(verdict == "counted")
			record.credit_shift(earned)
			crew += record
		if(enterprise.audience.is_here(worker))
			to_chat(worker, span_notice(get_preferred_ui_language(worker) == "ru" ? "[russian_summary] [verdicts_ru[verdict]]" : "[english_summary] [verdicts[verdict]]"))
	if(pay_now)
		enterprise.pay_staff(crew)
