/datum/enterprise
	var/grows_at_once = TRUE
	var/list/shift_records = list()

/datum/enterprise/proc/get_live_earned()
	return owner_earned + ((grows_at_once && world.time >= journal_age) ? earned_round : 0)

/datum/enterprise/proc/check_growth()
	if(!grows_at_once || !owner_ckey)
		return FALSE
	var/reached = get_prestige_level(get_live_earned())
	if(reached <= owner_level)
		return FALSE
	set_owner_level(reached)
	if(grant_owner_rooms(reached))
		redraw()
	stock_house_water(reached)
	var/mob/living/owner = get_owner()
	note_chronicle("level_up", list("who" = owner?.real_name, "count" = reached))
	log_game("[name]: the house of [owner_ckey] has grown to level [reached] with [get_live_earned()] earned.")
	for(var/mind_ref in employees)
		var/datum/enterprise_employee/record = employees[mind_ref]
		var/mob/living/person = record.dismissed ? null : record.get_mob()
		if(!audience.is_here(person))
			continue
		to_chat(person, span_boldnotice(get_preferred_ui_language(person) == "ru" ? "О таверне говорят всё больше. Уровень владельца вырос до [reached]." : "Word of the tavern spreads. The owner level has risen to [reached]."))
		person.playsound_local(person, 'sound/misc/notice (2).ogg', 50, FALSE)
	return TRUE

/datum/enterprise/proc/change_records(ckey)
	if(owner_ckey == ckey)
		return
	var/list/saved = read_saved(ckey, "records")
	shift_records = islist(saved) ? saved.Copy() : list()

/datum/enterprise/proc/note_record(id, takings)
	var/best = shift_records[id] || 0
	if(takings <= best)
		return FALSE
	shift_records[id] = takings
	if(owner_ckey)
		write_saved(owner_ckey, "records", shift_records.Copy())
	return best > 0
