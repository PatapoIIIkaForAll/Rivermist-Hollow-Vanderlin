/// What staff chose to keep across restarts.
#define ROUND_CONTROL_SAVE_PATH "data/round_control.json"
/// A vote whose time has already passed when staff change the settings is held this much later instead of at once.
#define ROUND_CONTROL_SHORTEST_NOTICE (5 MINUTES)
/// Staff cannot shorten a running countdown below this. Ending the round at once is a separate button.
#define ROUND_CONTROL_SHORTEST_COUNTDOWN (30 SECONDS)
/// The round end map vote has to close before the server restarts.
#define ROUND_END_MAP_VOTE_LENGTH (2 MINUTES)

/**
 * Holds the automatic round end votes and the countdown that every planned round end goes through.
 *
 * The config gives the starting settings. Staff change them in the Round Control window, for this round or for good.
 */
SUBSYSTEM_DEF(round_control)
	name = "Round Control"
	wait = 1 SECONDS
	init_order = INIT_ORDER_PERSISTENCE
	runlevels = RUNLEVEL_GAME

	/// ROUND_SETTING_* -> value.
	var/list/settings
	/// The settings staff kept for later rounds, or null.
	var/list/saved_settings
	/// Limits of the settings that are numbers. All other settings are switches.
	var/static/list/setting_limits = list(
		ROUND_SETTING_FIRST_VOTE = list(5, ROUND_CONTROL_MAX_MINUTES),
		ROUND_SETTING_VOTE_INTERVAL = list(5, ROUND_CONTROL_MAX_MINUTES),
		ROUND_SETTING_VOTE_LENGTH = list(1, 60),
		ROUND_SETTING_COUNTDOWN = list(1, ROUND_CONTROL_MAX_MINUTES),
		ROUND_SETTING_MAX_CONTINUES = list(0, 100),
	)

	/// world.time the time between votes counts from. Null until a vote or a cancelled countdown keeps the round going.
	var/vote_clock_start
	/// world.time of the next automatic vote if staff or a vote moved it.
	var/next_vote_override
	/// How many round end votes have kept the round going.
	var/continues = 0

	/// world.time the round ends at, or null if no end is planned.
	var/countdown_ends_at
	/// Time left on a paused countdown, or null if it is not paused.
	var/countdown_paused_left
	/// Why the round is ending, as told to players.
	var/countdown_reason
	/// Times left at which players are still to be reminded, longest first.
	var/list/countdown_reminders = list()
	/// Whether the map vote for the next round has been held.
	var/map_vote_held = FALSE

/datum/controller/subsystem/round_control/Initialize(timeofday)
	settings = config_settings()
	saved_settings = load_settings()
	for(var/setting in saved_settings)
		settings[setting] = saved_settings[setting]
	return ..()

/datum/controller/subsystem/round_control/Recover()
	settings = SSround_control.settings
	saved_settings = SSround_control.saved_settings
	vote_clock_start = SSround_control.vote_clock_start
	next_vote_override = SSround_control.next_vote_override
	continues = SSround_control.continues
	countdown_ends_at = SSround_control.countdown_ends_at
	countdown_paused_left = SSround_control.countdown_paused_left
	countdown_reason = SSround_control.countdown_reason
	countdown_reminders = SSround_control.countdown_reminders
	map_vote_held = SSround_control.map_vote_held

/datum/controller/subsystem/round_control/stat_entry(msg)
	if(countdown_running())
		msg = "Round ends in [DisplayTimeText(countdown_left(), 1)][isnull(countdown_paused_left) ? "" : " (paused)"]"
	else if(settings?[ROUND_SETTING_AUTO_VOTE] && SSticker.IsRoundInProgress())
		msg = "Next vote in [DisplayTimeText(max(next_vote_at() - world.time, 0), 1)]"
	return ..()

/datum/controller/subsystem/round_control/fire(resumed)
	if(countdown_running())
		remind_of_countdown()
		if(settings[ROUND_SETTING_MAP_VOTE] && !map_vote_held && isnull(countdown_paused_left))
			hold_map_vote(countdown_left())
		return
	if(!settings[ROUND_SETTING_AUTO_VOTE] || SSvote.current || world.time < next_vote_at())
		return
	var/max_continues = settings[ROUND_SETTING_MAX_CONTINUES]
	if(max_continues && continues >= max_continues)
		start_countdown(reason = "The round has been continued as often as it can be.")
		return
	SSvote.start_vote(new /datum/server_vote/round_end("the server"))


/// The settings as the config has them.
/datum/controller/subsystem/round_control/proc/config_settings()
	return list(
		ROUND_SETTING_AUTO_VOTE = !!CONFIG_GET(flag/auto_round_end_vote),
		ROUND_SETTING_FIRST_VOTE = CONFIG_GET(number/round_end_vote_first),
		ROUND_SETTING_VOTE_INTERVAL = CONFIG_GET(number/round_end_vote_interval),
		ROUND_SETTING_VOTE_LENGTH = clamp(round(CONFIG_GET(number/vote_period) / (1 MINUTES), 1), 1, 60),
		ROUND_SETTING_COUNTDOWN = CONFIG_GET(number/round_end_grace_period),
		ROUND_SETTING_MAX_CONTINUES = CONFIG_GET(number/round_end_max_continues),
		ROUND_SETTING_MAP_VOTE = !!CONFIG_GET(flag/round_end_map_vote),
		ROUND_SETTING_WEIGHTED = !!CONFIG_GET(flag/weighted_votes),
	)

/// The value a setting would get, or null if there is no such setting or the value does not fit it.
/datum/controller/subsystem/round_control/proc/clean_setting(setting, value)
	if(!istext(setting) || isnull(settings[setting]) || !isnum(value))
		return null
	var/list/limits = setting_limits[setting]
	if(!limits)
		return !!value
	value = round(value, 1)
	return (value >= limits[1] && value <= limits[2]) ? value : null

/// Changes one setting for this round. Returns FALSE if the value does not fit it.
/datum/controller/subsystem/round_control/proc/set_setting(setting, value)
	value = clean_setting(setting, value)
	if(isnull(value))
		return FALSE
	settings[setting] = value
	switch(setting)
		if(ROUND_SETTING_FIRST_VOTE)
			if(isnull(vote_clock_start))
				next_vote_override = null
		if(ROUND_SETTING_VOTE_INTERVAL)
			if(!isnull(vote_clock_start))
				next_vote_override = null
	give_notice_of_vote()
	return TRUE

/// Returns to the settings from the config and forgets the kept ones.
/datum/controller/subsystem/round_control/proc/reset_settings(path = ROUND_CONTROL_SAVE_PATH)
	settings = config_settings()
	saved_settings = null
	next_vote_override = null
	fdel(path)
	give_notice_of_vote()

/// Keeps the current settings for later rounds.
/datum/controller/subsystem/round_control/proc/save_settings(path = ROUND_CONTROL_SAVE_PATH)
	saved_settings = settings.Copy()
	rustg_file_write(json_encode(saved_settings), path)

/// The kept settings, without anything that no longer fits. Null if there are none.
/datum/controller/subsystem/round_control/proc/load_settings(path = ROUND_CONTROL_SAVE_PATH)
	if(!fexists(path))
		return null
	var/list/loaded = safe_json_decode(file2text(path))
	if(!islist(loaded))
		log_config("[path] could not be read, so the round control settings come from the config.")
		return null
	. = list()
	for(var/setting in loaded)
		var/value = clean_setting(setting, loaded[setting])
		if(!isnull(value))
			.[setting] = value

/proc/same_round_settings(list/one, list/other)
	for(var/setting in one)
		if(one[setting] != other[setting])
			return FALSE
	return length(one) == length(other)


/// world.time of the next automatic round end vote. Only means something while the round is in progress.
/datum/controller/subsystem/round_control/proc/next_vote_at()
	if(!isnull(next_vote_override))
		return next_vote_override
	if(isnull(vote_clock_start))
		return SSticker.round_start_time + settings[ROUND_SETTING_FIRST_VOTE] MINUTES
	return vote_clock_start + settings[ROUND_SETTING_VOTE_INTERVAL] MINUTES

/// Keeps a change of settings from starting a vote at once.
/datum/controller/subsystem/round_control/proc/give_notice_of_vote()
	if(!settings[ROUND_SETTING_AUTO_VOTE] || !SSticker.IsRoundInProgress())
		return
	var/soonest = world.time + ROUND_CONTROL_SHORTEST_NOTICE
	if(next_vote_at() < soonest)
		next_vote_override = soonest

/datum/controller/subsystem/round_control/proc/set_next_vote(minutes)
	next_vote_override = world.time + minutes MINUTES

/// The time between votes counts from now.
/datum/controller/subsystem/round_control/proc/restart_vote_clock()
	vote_clock_start = world.time
	next_vote_override = null

/// A vote kept the round going, for this many minutes if it said so.
/datum/controller/subsystem/round_control/proc/continue_round(minutes)
	if(countdown_running())
		cancel_countdown()
	restart_vote_clock()
	if(minutes)
		set_next_vote(minutes)

/// Holds the map vote for the next round once, within the time left. Returns TRUE if it started.
/datum/controller/subsystem/round_control/proc/hold_map_vote(time_left)
	if(!settings[ROUND_SETTING_MAP_VOTE] || map_vote_held || SSvote.current)
		return FALSE
	map_vote_held = TRUE
	return SSvote.start_map_vote("the server", min(settings[ROUND_SETTING_VOTE_LENGTH] MINUTES, time_left))

/// For rounds that ended without a countdown.
/datum/controller/subsystem/round_control/proc/hold_round_end_map_vote()
	return hold_map_vote(ROUND_END_MAP_VOTE_LENGTH)

/// Whether staff can offer this event as the result of a vote.
/datum/controller/subsystem/round_control/proc/can_vote_for_event(event_type)
	if(!event_type)
		return FALSE
	for(var/datum/round_event_control/event as anything in SSgamemode.control)
		if(event.type == event_type)
			return !event.roundstart && event.typepath
	return FALSE


/datum/controller/subsystem/round_control/proc/countdown_running()
	return !isnull(countdown_ends_at)

/// Time until the round ends, in deciseconds.
/datum/controller/subsystem/round_control/proc/countdown_left()
	if(!isnull(countdown_paused_left))
		return countdown_paused_left
	return max(countdown_ends_at - world.time, 0)

/// Whether the round should end now. Asked by the ticker through SSgamemode.
/datum/controller/subsystem/round_control/proc/countdown_finished()
	return countdown_running() && isnull(countdown_paused_left) && world.time >= countdown_ends_at

/**
 * Plans the end of the round. Play goes on as usual until the time is up.
 * Replaces the time of a countdown that is already running.
 *
 * Arguments:
 * * minutes - how long players have, the set countdown length if left out
 * * reason - what players are told
 */
/datum/controller/subsystem/round_control/proc/start_countdown(minutes, reason)
	if(!SSticker.IsRoundInProgress())
		return FALSE
	countdown_ends_at = world.time + (minutes || settings[ROUND_SETTING_COUNTDOWN]) MINUTES
	countdown_paused_left = null
	countdown_reason = reason
	plan_reminders()
	if(SSvote.current?.kind == VOTE_KIND_ROUND_END)
		SSvote.drop_vote()
	log_game("ROUND CONTROL: The round ends in [DisplayTimeText(countdown_left())]. [reason]")
	announce("[reason] The round ends in [DisplayTimeText(countdown_left())]. Please bring your scenes to a close.", with_sound = TRUE)
	return TRUE

/// Ends the round for a reason that comes from play. Never gives more time than a countdown that is already running.
/datum/controller/subsystem/round_control/proc/end_from_play(reason)
	if(countdown_running() && countdown_left() <= settings[ROUND_SETTING_COUNTDOWN] MINUTES)
		return FALSE
	return start_countdown(reason = reason)

/datum/controller/subsystem/round_control/proc/cancel_countdown()
	if(!countdown_running())
		return FALSE
	countdown_ends_at = null
	countdown_paused_left = null
	countdown_reason = null
	countdown_reminders.Cut()
	restart_vote_clock()
	log_game("ROUND CONTROL: The countdown was cancelled.")
	announce("The round is no longer ending. Play goes on.")
	return TRUE

/datum/controller/subsystem/round_control/proc/pause_countdown()
	if(!countdown_running() || !isnull(countdown_paused_left))
		return FALSE
	countdown_paused_left = countdown_left()
	announce("The countdown to the end of the round is paused with [DisplayTimeText(countdown_paused_left, 1)] left.")
	return TRUE

/datum/controller/subsystem/round_control/proc/resume_countdown()
	if(!countdown_running() || isnull(countdown_paused_left))
		return FALSE
	countdown_ends_at = world.time + countdown_paused_left
	countdown_paused_left = null
	announce("The countdown goes on. The round ends in [DisplayTimeText(countdown_left(), 1)].")
	return TRUE

/// Gives players more time, or less with negative minutes.
/datum/controller/subsystem/round_control/proc/adjust_countdown(minutes)
	if(!countdown_running())
		return FALSE
	var/new_left = clamp(countdown_left() + minutes MINUTES, ROUND_CONTROL_SHORTEST_COUNTDOWN, ROUND_CONTROL_MAX_MINUTES MINUTES)
	if(isnull(countdown_paused_left))
		countdown_ends_at = world.time + new_left
	else
		countdown_paused_left = new_left
	plan_reminders()
	announce("The round now ends in [DisplayTimeText(new_left, 1)].")
	return TRUE

/datum/controller/subsystem/round_control/proc/plan_reminders()
	countdown_reminders = list()
	for(var/reminder in list(1 HOURS, 30 MINUTES, 5 MINUTES, 2 MINUTES, 1 MINUTES))
		if(reminder < countdown_left())
			countdown_reminders += reminder

/datum/controller/subsystem/round_control/proc/remind_of_countdown()
	if(!isnull(countdown_paused_left))
		return
	var/due
	while(length(countdown_reminders) && countdown_left() <= countdown_reminders[1])
		due = popleft(countdown_reminders)
	if(due)
		announce("The round ends in [DisplayTimeText(due)].")

/datum/controller/subsystem/round_control/proc/announce(text, with_sound = FALSE)
	to_chat(world, announcement_block(span_boldannounce(text)))
	if(!with_sound)
		return
	for(var/mob/listener as anything in GLOB.player_list)
		if(listener.client?.prefs?.read_preference(/datum/preference/bitwise/toggles) & SOUND_ANNOUNCEMENTS)
			listener.playsound_local(listener, 'sound/misc/bell.ogg', 60)

#undef ROUND_CONTROL_SAVE_PATH
#undef ROUND_CONTROL_SHORTEST_NOTICE
#undef ROUND_CONTROL_SHORTEST_COUNTDOWN
#undef ROUND_END_MAP_VOTE_LENGTH
