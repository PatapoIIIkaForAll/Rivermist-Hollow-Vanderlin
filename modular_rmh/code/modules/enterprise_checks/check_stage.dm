/datum/enterprise_audience/bots
	var/list/mob/present = list()
	var/list/mob/idle = list()
	var/answer = TRUE
	var/asked = 0
	var/list/told

/datum/enterprise_audience/bots/is_here(mob/who)
	return (who in present) || ..()

/datum/enterprise_audience/bots/get_idle_time(mob/who)
	return idle[who] || ..()

/datum/enterprise_audience/bots/agrees(mob/user, question, title, yes, no)
	if(!(user in present))
		return ..()
	asked++
	return answer

/datum/enterprise_audience/bots/accepts(mob/user, title, lead, list/rules, question, yes, no)
	if(!(user in present))
		return ..()
	asked++
	told = rules
	return answer

/datum/enterprise_stage
	var/place = CHECK_ON_PAPER
	var/datum/enterprise/enterprise
	var/datum/enterprise_audience/bots/audience
	var/list/mob/living/carbon/human/bots = list()
	var/lack
	var/treasury_before

/datum/enterprise_stage/Destroy()
	enterprise = null
	audience = null
	bots = null
	return ..()

/datum/enterprise_stage/proc/open(enterprise_type, list/extras)
	enterprise = new enterprise_type
	enterprise.name = "[enterprise.name] check"
	return TRUE

/datum/enterprise_stage/proc/close()
	dismiss_all()
	QDEL_NULL(enterprise)

/datum/enterprise_stage/proc/bring_bots()
	audience = new
	treasury_before = SStreasury.treasury_value
	SStreasury.treasury_value += CHECK_TREASURY

/datum/enterprise_stage/proc/dismiss_all()
	for(var/mob/living/carbon/human/bot as anything in bots.Copy())
		dismiss(bot)
	if(!isnull(treasury_before))
		SStreasury.treasury_value = treasury_before
	treasury_before = null

/datum/enterprise_stage/proc/hire(job_type, atom/where, here = TRUE)
	RETURN_TYPE(/mob/living/carbon/human)
	var/static/hired = 0
	var/mob/living/carbon/human/bot = new(get_turf(where))
	bot.mind_initialize()
	if(job_type)
		bot.mind.set_assigned_role(job_type)
	bot.ckey = "enterprisecheck[++hired]"
	bot.mind.key = bot.ckey
	SStreasury.bank_accounts[bot] = 0
	ADD_TRAIT(bot, TRAIT_PRESERVE_UI_WITHOUT_CLIENT, CHECK_TRAIT_SOURCE)
	bots += bot
	if(here)
		audience.present += bot
	return bot

/datum/enterprise_stage/proc/dismiss(mob/living/carbon/human/bot)
	bots -= bot
	audience?.present -= bot
	audience?.idle -= bot
	SStreasury.bank_accounts -= bot
	SStreasury.untaxed_deposits -= bot
	GLOB.player_list -= bot
	if(QDELETED(bot))
		return
	if(bot.mind)
		SStreasury.bank_account_owner_by_mind -= bot.mind
		SStreasury.pending_payroll_notifications -= bot.mind
		SSticker.minds -= bot.mind
	bot.ckey = null
	qdel(bot)

/datum/enterprise_stage/proc/get_owner_job()
	return length(enterprise.owner_jobs) ? enterprise.owner_jobs[1] : null

/datum/enterprise_stage/proc/get_staff_job()
	return length(enterprise.staff_jobs) ? enterprise.staff_jobs[1] : null

/datum/enterprise_stage/proc/hire_owner()
	return hire(get_owner_job(), get_spot_by(enterprise.ledgers[1]))

/datum/enterprise_stage/proc/get_spot_by(atom/thing)
	var/turf/centre = get_turf(thing)
	for(var/direction in GLOB.alldirs)
		var/turf/spot = get_step(centre, direction)
		if(is_free(spot))
			return spot
	return centre

/datum/enterprise_stage/proc/is_free(turf/spot)
	return isopenturf(spot) && !isopenspace(spot) && !spot.is_blocked_turf() && !(locate(/obj/structure/chair) in spot) && !(locate(/obj/structure/door) in spot)

/datum/enterprise_stage/proc/get_free_turf(datum/enterprise_room/room)
	for(var/turf/member as anything in room.turfs)
		if(is_free(member))
			return member
	return null

/datum/enterprise_stage/polygon
	place = CHECK_ON_POLYGON
	var/static/datum/space_level/level
	var/static/laid_type
	var/datum/enterprise_blueprint/blueprint
	var/datum/enterprise/replaced
	var/left = 0
	var/bottom = 0

/datum/enterprise_stage/polygon/open(enterprise_type, list/extras)
	blueprint = get_enterprise_blueprint(enterprise_type)
	if(!blueprint)
		lack = "There is no blueprint of a test house for this enterprise."
		return FALSE
	if(world.maxx < blueprint.width + 2 || world.maxy < blueprint.height + 2)
		lack = "The world is too small for the test house."
		return FALSE
	if(!level)
		level = SSmapping.add_new_zlevel("Enterprise check", list(ZTRAIT_AWAY = TRUE))
		if(level)
			SSmapping.build_area_turfs(level.z_value, TRUE)
	if(!level)
		lack = "There is no spare level for the test house."
		return FALSE
	left = round((world.maxx - blueprint.width) / 2) + 1
	bottom = round((world.maxy - blueprint.height) / 2) + 1
	sweep()
	lay_ground()
	bring_bots()
	take_over(enterprise_type)
	furnish(extras)
	hang_keys()
	return length(enterprise.rooms) > 0

/datum/enterprise_stage/polygon/close()
	dismiss_all()
	var/list/turf/open/floor/rough = list()
	for(var/turf/open/floor/member as anything in enterprise?.bare_floors)
		rough += member
	for(var/turf/open/floor/member as anything in rough)
		enterprise.set_bare_floor(member, FALSE)
	QDEL_NULL(enterprise)
	if(replaced)
		SSenterprises.enterprises[replaced.type] = replaced
		replaced = null
		SSenterprises.RegisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED, TYPE_PROC_REF(/datum/controller/subsystem/enterprises, on_time_of_day), override = TRUE)
	if(blueprint)
		sweep()

/datum/enterprise_stage/polygon/proc/take_over(enterprise_type)
	replaced = SSenterprises.get_enterprise(enterprise_type)
	SSenterprises.UnregisterSignal(SSdcs, COMSIG_GLOB_TIME_OF_DAY_CHANGED)
	enterprise = new enterprise_type
	enterprise.name = "[enterprise.name] check"
	enterprise.morning_guest_due = FALSE
	QDEL_NULL(enterprise.audience)
	enterprise.audience = audience
	SSenterprises.enterprises[enterprise_type] = enterprise

/datum/enterprise_stage/polygon/proc/get_turf_at(column, row)
	return locate(left + column - 1, bottom + blueprint.height - row, level.z_value)

/datum/enterprise_stage/polygon/proc/get_all_turfs()
	var/list/turf/found = list()
	for(var/row in 1 - blueprint.margin to blueprint.height + blueprint.margin)
		for(var/column in 1 - blueprint.margin to blueprint.width + blueprint.margin)
			var/turf/spot = get_turf_at(column, row)
			if(spot)
				found[spot] = blueprint.get_key(column, row)
	return found

/datum/enterprise_stage/polygon/proc/sweep()
	for(var/turf/spot as anything in get_all_turfs())
		for(var/mob/thing in spot)
			qdel(thing)
		for(var/obj/thing in spot)
			qdel(thing)
		CHECK_TICK

/datum/enterprise_stage/polygon/proc/lay_ground()
	if(laid_type == blueprint.type)
		return
	laid_type = blueprint.type
	var/list/turf/spots = get_all_turfs()
	for(var/turf/spot as anything in spots)
		var/key = spots[spot]
		var/turf/laid = spot.ChangeTurf(blueprint.get_ground(key))
		var/area_type = blueprint.get_area_type(key)
		var/area/wanted = GLOB.areas_by_type[area_type] || new area_type(null)
		var/area/present = laid.loc
		if(present != wanted)
			laid.change_area(present, wanted)
		CHECK_TICK

/datum/enterprise_stage/polygon/proc/furnish(list/extras)
	var/list/turf/spare = list()
	var/turf/ledger_spot
	for(var/row in 1 to blueprint.height)
		for(var/column in 1 to blueprint.width)
			var/key = blueprint.get_key(column, row)
			var/turf/spot = get_turf_at(column, row)
			if(key == blueprint.spare_key)
				spare += spot
			for(var/fence_dir in blueprint.fences[key])
				var/obj/structure/fluff/railing/fence = new(spot)
				fence.setDir(fence_dir)
			if(blueprint.doors[key])
				hang_door(spot, blueprint.doors[key])
			for(var/thing_type in blueprint.things[key])
				if(thing_type == blueprint.ledger_type)
					ledger_spot = spot
				else
					new thing_type(spot)
	for(var/extra_type in extras)
		var/turf/spot = length(spare) ? pick_n_take(spare) : null
		if(spot)
			new extra_type(spot)
	if(ledger_spot)
		var/ledger_type = blueprint.ledger_type
		new ledger_type(ledger_spot)

/datum/enterprise_stage/polygon/proc/hang_door(turf/spot, list/plate)
	var/obj/structure/door/fancy/door = new(spot)
	if(!length(plate))
		return
	door.name = plate[1]
	var/datum/lock/key/key_lock = door.lock
	key_lock.set_access(list(plate[2]))

/datum/enterprise_stage/polygon/proc/hang_keys()
	var/list/vendors = enterprise.get_key_vendors()
	if(!length(vendors) || !enterprise.owner_keyring)
		return
	var/obj/structure/fake_machine/vendor/vendor = vendors[1]
	var/obj/item/storage/keyring/ring = new enterprise.owner_keyring(null)
	for(var/obj/item/key/key in ring)
		if(!enterprise.get_key_room(key))
			continue
		var/key_type = key.type
		var/obj/item/key/copy = new key_type(vendor)
		vendor.held_items[copy] = list("NAME" = copy.name, "PRICE" = 20)
	qdel(ring)
	enterprise.watch_key_desks()

/datum/enterprise_stage/premises
	place = CHECK_ON_PREMISES
	var/datum/enterprise_audience/usual_audience
	var/list/kept = list()
	var/kept_level = 0
	var/static/list/kept_vars = list(
		"book_balance",
		"chronicle",
		"coins_out",
		"earned_round",
		"earned_today",
		"exit_doors",
		"guest_calls_left",
		"handbook_day",
		"keeper_level",
		"morning_guest_due",
		"next_chatter",
		"order_log",
		"player_money",
		"regular_seq",
		"regulars",
		"review_marks",
		"review_seq",
		"reviews",
		"shift_records",
		"sneak_calm_until",
		"takeover_debt",
	)

/datum/enterprise_stage/premises/open(enterprise_type, list/extras)
	enterprise = SSenterprises.enterprises[enterprise_type]
	if(!length(enterprise?.rooms) || !length(enterprise.ledgers))
		lack = "This map has no such house."
		enterprise = null
		return FALSE
	bring_bots()
	usual_audience = enterprise.audience
	enterprise.audience = audience
	kept_level = enterprise.owner_level
	for(var/name in kept_vars)
		var/value = enterprise.vars[name]
		if(islist(value))
			var/list/copied = value
			value = copied.Copy()
		kept[name] = value
	var/list/menu_copy = list()
	for(var/department in enterprise.menu)
		var/list/listing = enterprise.menu[department]
		menu_copy[department] = listing.Copy()
	kept["menu"] = menu_copy
	enterprise.morning_guest_due = FALSE
	return TRUE

/datum/enterprise_stage/premises/close()
	if(enterprise)
		enterprise.set_owner_level(kept_level)
		for(var/name in kept)
			enterprise.vars[name] = kept[name]
		enterprise.audience = usual_audience
		SStgui.update_uis(enterprise)
	usual_audience = null
	dismiss_all()
	enterprise = null
