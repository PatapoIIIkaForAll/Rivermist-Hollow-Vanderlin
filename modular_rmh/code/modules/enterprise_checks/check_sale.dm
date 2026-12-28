/datum/enterprise_check/sale
	owner_level = 2
	name = "Sale of the tavern and the innkeepers after it"
	name_ru = "Продажа таверны и трактирщики после неё"
	house_types = list(/datum/enterprise/tavern)
	needs_purposes = list(ENTERPRISE_PURPOSE_STAFF_QUARTERS)
	var/seller_key = "enterprisecheckseller"
	var/heir_key = "enterprisecheckheir"
	var/master_key = "enterprisecheckmaster"

/datum/enterprise_check/sale/conduct()
	forget_everyone()
	enterprise.journal_age = 0
	enterprise.welcomed = list()
	enterprise.owner_ckey = null
	var/datum/job/role = SSjob.GetJobType(stage.get_owner_job())
	var/places = role.current_positions
	role.adjust_current_positions(1)
	var/mob/living/carbon/human/seller = stage.hire_owner()
	enterprise.save_prestige(seller_key, enterprise.prestige_thresholds[2], list())
	CHECK_NEEDED(enterprise.welcome_owner(seller, seller_key), "The innkeeper is not welcomed")
	CHECK_SAME(enterprise.takeover_debt, 0, "The debt of the first innkeeper")
	check_waiting(seller)
	check_deal(seller)
	CHECK_SAME(role.current_positions, places, "The taken places of an innkeeper after the sale")
	check_return(seller)
	check_heir()
	check_master()
	forget_everyone()

/datum/enterprise_check/sale/proc/forget_everyone()
	for(var/key in list(seller_key, heir_key, master_key))
		forget_saves(key)

/datum/enterprise_check/sale/proc/count_house_keys(mob/living/carbon/human/holder)
	. = 0
	for(var/obj/item/key/key in holder.get_all_gear())
		if(enterprise.is_house_key(key))
			.++

/datum/enterprise_check/sale/proc/check_waiting(mob/living/carbon/human/seller)
	CHECK_SAME(enterprise.get_absence_limit(), 12 HOURS, "The time the house waits for an innkeeper of the level 2")
	enterprise.absent_since = world.time - enterprise.get_absence_limit()
	CHECK_THAT(!enterprise.end_absence(), "The house was sold while the innkeeper was here")
	stage.audience.present -= seller
	SEND_SIGNAL(seller, COMSIG_MOB_LOGOUT)
	CHECK_SAME(enterprise.absent_since, world.time, "The start of the absence")
	CHECK_THAT(!enterprise.end_absence(), "The house was sold before the time was up")

/datum/enterprise_check/sale/proc/check_deal(mob/living/carbon/human/seller)
	var/datum/enterprise_room/room = get_room(ENTERPRISE_PURPOSE_STAFF_QUARTERS)
	enterprise.owner_room_name = room.name
	var/obj/item/candle/belonging = new(stage.get_free_turf(room))
	seller.put_in_hands(new enterprise.owner_keyring(get_turf(seller)))
	CHECK_THAT(count_house_keys(seller), "The innkeeper has no keys of the house to give back")
	enterprise.book_balance = 0
	enterprise.earned_round = 0
	set_bank(seller, 0)
	enterprise.earn(1000)
	enterprise.absent_since = world.time - enterprise.get_absence_limit()
	var/list/known = get_fighting_skills(seller)
	CHECK_NEEDED(enterprise.end_absence(), "The house was not sold after a long absence")
	CHECK_SAME(get_bank(seller), 500, "The account of the innkeeper after the sale")
	CHECK_SAME(enterprise.book_balance, 500, "The till after the sale")
	CHECK_SAME(enterprise.load_prestige(seller_key)["earned"], enterprise.prestige_thresholds[2] + 500, "The progress of the innkeeper after the sale")
	CHECK_SAME(enterprise.owner_level, 2, "The level of the house after the sale")
	CHECK_THAT(has_chronicle("tavern_sold"), "The sale is not in the chronicle")
	CHECK_THAT(isnull(enterprise.owner_ckey) && !enterprise.get_owner(), "The house still has its innkeeper after the sale")
	CHECK_THAT(!enterprise.is_staff(seller), "The former innkeeper is still on the staff")
	CHECK_SAME(seller.job, /datum/job/adventurer_innkeeper::title, "The role of the former innkeeper")
	CHECK_THAT(istype(seller.mind.assigned_role, /datum/job/adventurer_innkeeper), "The mind of the former innkeeper keeps the old role")
	CHECK_SAME(count_house_keys(seller), 0, "The keys of the house on the former innkeeper")
	CHECK_THAT(!QDELETED(belonging) && isnull(belonging.loc), "The things from the room of the innkeeper are not at the bank")
	CHECK_SAME(get_turf(seller), get_enterprise_carriage_spot() || enterprise.get_entrance_turf(), "The place of the former innkeeper")
	CHECK_SAME(seller.invisibility, INVISIBILITY_MAXIMUM, "The sight of a former innkeeper who is away")
	check_arms(seller, known)
	qdel(belonging)

/datum/enterprise_check/sale/proc/get_fighting_skills(mob/living/carbon/human/seller)
	var/list/skills = list()
	for(var/skill in subtypesof(/datum/attribute/skill/combat))
		if(seller.get_skill_level(skill) >= ENTERPRISE_SALE_SKILL)
			skills |= canonical_skill_type(skill)
	return skills

/datum/enterprise_check/sale/proc/check_arms(mob/living/carbon/human/seller, list/known)
	CHECK_SAME(length(get_fighting_skills(seller) - known), 1, "The weapon skills the former innkeeper has learnt")
	var/armed = FALSE
	for(var/obj/item/thing in seller.get_all_gear())
		if(istype(thing, /obj/item/weapon) || istype(thing, /obj/item/gun))
			armed = TRUE
	CHECK_THAT(armed, "The former innkeeper has no weapon")

/datum/enterprise_check/sale/proc/check_return(mob/living/carbon/human/seller)
	var/list/letter = enterprise.eviction_notes[WEAKREF(seller)]
	CHECK_NEEDED(letter, "The former innkeeper got no word about the sale")
	check_texts(letter[1], letter[2], "The word about the sale")
	stage.audience.present += seller
	SEND_SIGNAL(seller, COMSIG_MOB_LOGIN)
	CHECK_SAME(seller.invisibility, 0, "The sight of a former innkeeper who came back")
	CHECK_THAT(!enterprise.end_absence(), "The house was sold twice")
	var/datum/job/adventurer = SSjob.GetJobType(/datum/job/adventurer_innkeeper)
	adventurer.adjust_current_positions(-1)

/datum/enterprise_check/sale/proc/check_heir()
	var/mob/living/carbon/human/heir = stage.hire_owner()
	var/finish = enterprise.get_finish()
	var/book = enterprise.book_balance
	var/debt = round((enterprise.get_rooms_worth() - enterprise.get_grant_worth(0)) * ENTERPRISE_TAKEOVER_SHARE / 100)
	CHECK_THAT(debt > 0, "The rooms of a house of the level 2 are worth nothing")
	CHECK_SAME(enterprise.get_finish(), finish, "The rooms after their worth was counted")
	enterprise.save_prestige(heir_key, 0, list())
	enterprise.welcome_owner(heir, heir_key)
	CHECK_SAME(enterprise.owner_level, 2, "The level of the house under a new innkeeper")
	CHECK_SAME(enterprise.keeper_level, 0, "The level of the new innkeeper")
	CHECK_SAME(enterprise.get_absence_limit(), 3 HOURS, "The time the house waits for a new innkeeper")
	CHECK_SAME(enterprise.get_finish(), finish, "The rooms under a new innkeeper")
	CHECK_SAME(enterprise.takeover_debt, debt, "The debt of a new innkeeper")
	CHECK_THAT(has_chronicle("tavern_taken"), "The new innkeeper is not in the chronicle")
	for(var/owed in list(debt, 0))
		enterprise.takeover_debt = owed
		check_texts(enterprise.describe_welcome(TRUE, TRUE, FALSE), enterprise.describe_welcome(TRUE, TRUE, TRUE), "The welcome of a new innkeeper")
	enterprise.takeover_debt = debt
	enterprise.earn(100)
	CHECK_SAME(enterprise.takeover_debt, debt - 50, "The debt after the first 100")
	CHECK_SAME(enterprise.book_balance, book + 50, "The till after the first 100")
	CHECK_SAME(enterprise.earned_round, 0, "The takings of a house in debt")
	enterprise.takeover_debt = 50
	enterprise.earn(500)
	CHECK_SAME(enterprise.takeover_debt, 0, "The debt after it was paid")
	CHECK_SAME(enterprise.book_balance, book + 500, "The till after the debt was paid")
	CHECK_SAME(enterprise.earned_round, 400, "The takings after the debt was paid")
	CHECK_THAT(enterprise.bank_experience(), "The takings of the new innkeeper are not saved")
	CHECK_SAME(enterprise.load_prestige(heir_key)["earned"], 100, "The progress of an innkeeper whose house is better than they are")

/datum/enterprise_check/sale/proc/check_master()
	var/mob/living/carbon/human/master = stage.hire_owner()
	var/finish = enterprise.get_finish()
	enterprise.save_prestige(master_key, enterprise.prestige_thresholds[3], list())
	enterprise.welcome_owner(master, master_key)
	CHECK_SAME(enterprise.owner_level, 3, "The level of the house under a better innkeeper")
	CHECK_SAME(enterprise.get_experience_share(), 100, "The share of the takings that counts for a better innkeeper")
	CHECK_SAME(enterprise.takeover_debt, 0, "The debt of a better innkeeper")
	CHECK_THAT(enterprise.get_finish() > finish, "A better innkeeper has brought no better rooms")
