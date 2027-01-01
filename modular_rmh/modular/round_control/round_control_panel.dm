/datum/admins/proc/round_control()
	set category = "Server.Round Control"
	set name = "Round Control"
	set desc = "Round end votes, custom votes and the countdown to the end of the round."

	if(!check_rights(R_ADMIN | R_SERVER | R_POLL))
		return
	if(!SSround_control.initialized)
		to_chat(usr, span_warning("The server is still setting up."))
		return
	SSround_control.ui_interact(usr)
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Round Control")

/// Tells the staff what one of them did here.
/datum/controller/subsystem/round_control/proc/staff_note(mob/user, text)
	log_admin("[key_name(user)] [text]")
	message_admins("[key_name_admin(user)] [html_encode(text)]")

/datum/controller/subsystem/round_control/ui_state(mob/user)
	return ADMIN_STATE(R_ADMIN | R_SERVER | R_POLL)

/datum/controller/subsystem/round_control/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "RoundControl", "Round Control")
		ui.open()

/datum/controller/subsystem/round_control/ui_static_data(mob/user)
	var/list/maps = list()
	for(var/map_name in global.config.maplist)
		maps += map_name
	var/list/events = list()
	for(var/datum/round_event_control/event as anything in SSgamemode.control)
		if(can_vote_for_event(event.type))
			events += list(list("name" = event.name, "type" = "[event.type]"))
	return list(
		"limits" = setting_limits,
		"max_minutes" = ROUND_CONTROL_MAX_MINUTES,
		"min_options" = VOTE_MIN_OPTIONS,
		"max_options" = VOTE_MAX_OPTIONS,
		"max_question_length" = VOTE_MAX_QUESTION_LENGTH,
		"max_option_length" = VOTE_MAX_OPTION_LENGTH,
		"max_message_length" = VOTE_MAX_MESSAGE_LENGTH,
		"maps" = maps,
		"events" = events,
	)

/datum/controller/subsystem/round_control/ui_data(mob/user)
	var/in_progress = SSticker.IsRoundInProgress()
	. = list(
		"can_server" = !!check_rights_for(user.client, R_SERVER),
		"can_vote" = can_run_votes(user),
		"in_progress" = in_progress,
		"round_time" = in_progress ? round((world.time - SSticker.round_start_time) / (1 SECONDS)) : 0,
		"settings" = settings,
		"has_saved" = !!saved_settings,
		"is_saved" = same_round_settings(settings, saved_settings || config_settings()),
		"continues" = continues,
		"next_vote" = null,
		"countdown" = null,
		"vote" = null,
		"scheduled" = list(),
	)
	if(in_progress && settings[ROUND_SETTING_AUTO_VOTE] && !countdown_running())
		.["next_vote"] = max(round((next_vote_at() - world.time) / (1 SECONDS)), 0)
	if(countdown_running())
		.["countdown"] = list(
			"left" = round(countdown_left() / (1 SECONDS)),
			"paused" = !isnull(countdown_paused_left),
			"reason" = countdown_reason,
		)
	var/datum/server_vote/vote = SSvote.current
	if(vote)
		var/list/tally = vote.tally()
		var/list/options = list()
		for(var/i in 1 to length(vote.options))
			var/datum/vote_option/option = vote.options[i]
			options += list(list("text" = option.text, "votes" = tally[i]))
		.["vote"] = list(
			"question" = vote.question,
			"left" = max(round((vote.ends_at - world.time) / (1 SECONDS)), 0),
			"voters" = length(vote.ballots),
			"options" = options,
		)
	for(var/datum/server_vote/waiting as anything in SSvote.scheduled)
		.["scheduled"] += list(list(
			"ref" = REF(waiting),
			"question" = waiting.question,
			"starts_in" = max(round((waiting.starts_at - world.time) / (1 SECONDS)), 0),
		))

/datum/controller/subsystem/round_control/proc/can_run_votes(mob/user)
	return !!check_rights_for(user.client, R_POLL | R_SERVER)

/datum/controller/subsystem/round_control/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	if(can_run_votes(user) && vote_act(user, action, params))
		return TRUE
	if(check_rights_for(user.client, R_SERVER) && server_act(user, action, params))
		return TRUE

/// Actions of staff who can run votes. Returns TRUE if it did something.
/datum/controller/subsystem/round_control/proc/vote_act(mob/user, action, list/params)
	switch(action)
		if("start_round_end_vote")
			if(!SSticker.IsRoundInProgress() || countdown_running())
				return FALSE
			if(!SSvote.start_vote(new /datum/server_vote/round_end(SSvote.staff_name(user))))
				return FALSE
			staff_note(user, "started a round end vote.")
			return TRUE
		if("start_map_vote")
			if(!SSvote.start_map_vote(SSvote.staff_name(user)))
				to_chat(user, span_warning("The map vote could not start. There has to be more than one map to choose from, and no other vote running."))
				return FALSE
			staff_note(user, "started a map vote.")
			return TRUE
		if("start_custom_vote")
			var/delay = params["delay"] ? clean_vote_minutes(params["delay"]) : 0
			if(isnull(delay))
				to_chat(user, span_warning("The vote cannot start that far ahead."))
				return FALSE
			if(!delay && SSvote.current)
				to_chat(user, span_warning("Another vote is still running."))
				return FALSE
			var/datum/server_vote/custom/vote = new(SSvote.staff_name(user))
			var/problem = vote.fill_in(params)
			if(problem)
				to_chat(user, span_warning(html_encode(problem)))
				qdel(vote)
				return FALSE
			var/list/summary = list()
			for(var/datum/vote_option/option as anything in vote.options)
				summary += "[option.text] = [option.result][option.value ? " ([option.value])" : ""]"
			if(delay)
				SSvote.schedule_vote(vote, delay MINUTES)
				staff_note(user, "scheduled the vote \"[vote.question]\" in [DisplayTimeText(delay MINUTES)]. Options: [summary.Join("; ")]")
			else
				SSvote.start_vote(vote)
				staff_note(user, "started the vote \"[vote.question]\". Options: [summary.Join("; ")]")
			return TRUE
		if("cancel_vote")
			if(!SSvote.current)
				return FALSE
			staff_note(user, "cancelled the vote \"[SSvote.current.question]\".")
			SSvote.cancel_vote()
			return TRUE
		if("cancel_scheduled")
			for(var/datum/server_vote/waiting as anything in SSvote.scheduled)
				if(REF(waiting) != params["ref"])
					continue
				staff_note(user, "cancelled the scheduled vote \"[waiting.question]\".")
				SSvote.scheduled -= waiting
				qdel(waiting)
				return TRUE
	return FALSE

/// Actions of staff who can run the server. Returns TRUE if it did something.
/datum/controller/subsystem/round_control/proc/server_act(mob/user, action, list/params)
	switch(action)
		if("set_setting")
			var/setting = params["setting"]
			if(!set_setting(setting, params["value"]))
				return FALSE
			staff_note(user, "set the round control setting [setting] to [settings[setting]].")
			return TRUE
		if("save_settings")
			save_settings()
			staff_note(user, "kept the current round control settings for later rounds.")
			return TRUE
		if("reset_settings")
			reset_settings()
			staff_note(user, "reset the round control settings to the config.")
			return TRUE
		if("set_next_vote")
			var/minutes = clean_vote_minutes(params["minutes"])
			if(!minutes || !SSticker.IsRoundInProgress())
				return FALSE
			set_next_vote(minutes)
			staff_note(user, "moved the next automatic round end vote to [DisplayTimeText(minutes MINUTES)] from now.")
			return TRUE
		if("start_countdown")
			var/minutes = clean_vote_minutes(params["minutes"])
			if(!minutes || !start_countdown(minutes, "Staff have decided to end the round."))
				return FALSE
			staff_note(user, "started the countdown to the end of the round: [DisplayTimeText(minutes MINUTES)].")
			return TRUE
		if("adjust_countdown")
			var/minutes = params["minutes"]
			if(!isnum(minutes) || !adjust_countdown(round(minutes, 1)))
				return FALSE
			staff_note(user, "changed the countdown to the end of the round. Time left: [DisplayTimeText(countdown_left(), 1)].")
			return TRUE
		if("pause_countdown")
			if(!pause_countdown())
				return FALSE
			staff_note(user, "paused the countdown to the end of the round.")
			return TRUE
		if("resume_countdown")
			if(!resume_countdown())
				return FALSE
			staff_note(user, "resumed the countdown to the end of the round.")
			return TRUE
		if("cancel_countdown")
			if(!cancel_countdown())
				return FALSE
			staff_note(user, "cancelled the end of the round.")
			return TRUE
		if("end_now")
			if(!SSticker.IsRoundInProgress())
				return FALSE
			staff_note(user, "ended the round.")
			SSticker.force_ending = TRUE
			return TRUE
	return FALSE
