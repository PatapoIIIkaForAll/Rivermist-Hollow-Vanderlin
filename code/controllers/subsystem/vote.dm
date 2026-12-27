/// Runs the votes everyone on the server takes part in, one at a time. The votes themselves are /datum/server_vote.
SUBSYSTEM_DEF(vote)
	name = "Vote"
	wait = 1 SECONDS
	flags = SS_KEEP_TIMING | SS_NO_INIT
	runlevels = RUNLEVEL_LOBBY | RUNLEVELS_DEFAULT

	/// The vote that is open now.
	var/datum/server_vote/current
	/// Votes that start later, see schedule_vote().
	var/list/datum/server_vote/scheduled = list()
	/// Whether someone voted since the open windows were last updated.
	var/ballots_changed = FALSE
	/// world.time the last vote closed at.
	var/last_vote_at

/datum/controller/subsystem/vote/Recover()
	current = SSvote.current
	scheduled = SSvote.scheduled
	last_vote_at = SSvote.last_vote_at

/datum/controller/subsystem/vote/stat_entry(msg)
	msg = current ? "Open: [current.question]" : "Scheduled: [length(scheduled)]"
	return ..()

/datum/controller/subsystem/vote/fire(resumed)
	if(!current)
		for(var/datum/server_vote/waiting as anything in scheduled)
			if(world.time >= waiting.starts_at)
				scheduled -= waiting
				start_vote(waiting)
				break
		return
	if(world.time >= current.ends_at)
		finish_vote()
	else if(ballots_changed)
		ballots_changed = FALSE
		SStgui.update_uis(src)

/// Opens a vote to everyone. Returns FALSE and deletes it if another one is running.
/datum/controller/subsystem/vote/proc/start_vote(datum/server_vote/vote)
	if(current)
		qdel(vote)
		return FALSE
	current = vote
	vote.ends_at = world.time + vote.length
	log_vote("[vote.initiator] started a vote: [vote.question]")
	to_chat(world, announcement_block(span_purple("<b>[html_encode(vote.question)]</b><br>A vote started by [html_encode(vote.initiator)]. You have [DisplayTimeText(vote.length)] to <a href='byond://?src=[REF(src)];open_vote=1'>place your vote</a>.")))
	show_vote()
	return TRUE

/datum/controller/subsystem/vote/proc/schedule_vote(datum/server_vote/vote, delay)
	vote.starts_at = world.time + delay
	scheduled += vote

/// Starts a vote on the next map. Returns FALSE if there is nothing to choose from or another vote is running.
/datum/controller/subsystem/vote/proc/start_map_vote(initiator, length)
	if(current)
		return FALSE
	var/datum/server_vote/map/vote = new(initiator)
	if(length(vote.options) < VOTE_MIN_OPTIONS)
		qdel(vote)
		return FALSE
	if(length)
		vote.length = length
	return start_vote(vote)

/// Opens the voting window for everyone who can vote.
/datum/controller/subsystem/vote/proc/show_vote()
	set waitfor = FALSE
	for(var/client/voter as anything in GLOB.clients.Copy())
		if(!current)
			return
		if(voter && current.can_vote(voter.mob))
			INVOKE_ASYNC(src, TYPE_PROC_REF(/datum, ui_interact), voter.mob)
		CHECK_TICK

/// Closes the vote and carries out its result.
/datum/controller/subsystem/vote/proc/finish_vote()
	var/datum/server_vote/vote = close_vote()
	vote?.conclude()
	qdel(vote)

/// Closes the vote without a result.
/datum/controller/subsystem/vote/proc/cancel_vote()
	var/datum/server_vote/vote = close_vote()
	if(!vote)
		return
	to_chat(world, announcement_block(span_purple("The vote \"[html_encode(vote.question)]\" was cancelled.")))
	vote.on_cancelled()
	qdel(vote)

/// Closes a vote that something else has already decided.
/datum/controller/subsystem/vote/proc/drop_vote()
	qdel(close_vote())

/datum/controller/subsystem/vote/proc/close_vote()
	RETURN_TYPE(/datum/server_vote)
	. = current
	current = null
	ballots_changed = FALSE
	last_vote_at = world.time
	SStgui.close_uis(src)

/// How a vote names the staff member who started it.
/datum/controller/subsystem/vote/proc/staff_name(mob/user)
	return user.client?.holder?.fakekey ? "Administrator" : user.key

/// Players can start a map vote if the config allows it and there was no vote recently.
/datum/controller/subsystem/vote/proc/players_can_start_map_vote()
	if(current || !CONFIG_GET(flag/allow_vote_map))
		return FALSE
	return !last_vote_at || world.time >= last_vote_at + CONFIG_GET(number/vote_delay)

/datum/controller/subsystem/vote/Topic(href, list/href_list)
	. = ..()
	if(href_list["open_vote"] && usr?.client)
		ui_interact(usr)

/datum/controller/subsystem/vote/ui_state(mob/user)
	return GLOB.always_state

/datum/controller/subsystem/vote/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "VotingWindow", "Vote")
		ui.set_autoupdate(FALSE) // the window counts down by itself, and fire() sends new votes
		ui.open()

/datum/controller/subsystem/vote/ui_data(mob/user)
	. = list(
		"vote" = null,
		"next_vote" = null,
		"countdown" = null,
		"can_start_map_vote" = players_can_start_map_vote(),
	)
	if(SSticker.IsRoundInProgress())
		if(SSround_control.countdown_running())
			.["countdown"] = round(SSround_control.countdown_left() / (1 SECONDS))
		else if(SSround_control.settings[ROUND_SETTING_AUTO_VOTE])
			.["next_vote"] = max(round((SSround_control.next_vote_at() - world.time) / (1 SECONDS)), 0)
	if(!current)
		return
	var/list/tally = current.hide_tally ? null : current.tally()
	var/list/options = list()
	for(var/i in 1 to length(current.options))
		var/datum/vote_option/option = current.options[i]
		options += list(list(
			"text" = option.text,
			"about" = option.describe(),
			"votes" = tally?[i],
		))
	.["vote"] = list(
		"ref" = REF(current),
		"question" = current.question,
		"initiator" = current.initiator,
		"left" = max(round((current.ends_at - world.time) / (1 SECONDS)), 0),
		"options" = options,
		"voters" = length(current.ballots),
		"choice" = current.ballots[user.ckey],
		"power" = current.voting_power(user),
		"can_vote" = current.can_vote(user),
	)

/datum/controller/subsystem/vote/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	switch(action)
		if("vote")
			// A click on a window that still shows an earlier vote must not count for this one.
			if(!current?.can_vote(user) || params["ref"] != REF(current))
				return FALSE
			if(current.cast(user.ckey, params["option"], current.voting_power(user)))
				ballots_changed = TRUE
				ui.send_update()
			// Everyone else gets the new count from fire(), once a second at most.
			return FALSE
		if("start_map_vote")
			if(players_can_start_map_vote())
				start_map_vote(user.key)
			return FALSE

/mob/verb/vote()
	set category = "OOC"
	set name = "Vote"
	set desc = "Open the voting window."
	SSvote.ui_interact(src)
