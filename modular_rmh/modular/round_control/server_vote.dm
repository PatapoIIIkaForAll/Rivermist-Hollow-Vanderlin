/// One option of a vote and what happens when it wins.
/datum/vote_option
	var/text
	/// One of the VOTE_RESULT_* defines.
	var/result
	/// Minutes, a map name, an event type or a message, depending on the result. Without minutes the current settings apply.
	var/value

/datum/vote_option/New(text, result = VOTE_RESULT_ANNOUNCE, value)
	src.text = text
	src.result = result
	src.value = value

/// What players are told about this option before they vote. Events are left out so that they stay a surprise.
/datum/vote_option/proc/describe()
	switch(result)
		if(VOTE_RESULT_END_ROUND)
			var/minutes = value || SSround_control.settings[ROUND_SETTING_COUNTDOWN]
			return "The round ends [DisplayTimeText(minutes MINUTES)] after the vote."
		if(VOTE_RESULT_CONTINUE)
			if(value)
				return "The round goes on, with no automatic round end vote for [DisplayTimeText(value MINUTES)]."
			if(SSround_control.settings[ROUND_SETTING_AUTO_VOTE])
				return "The next vote is in [DisplayTimeText(SSround_control.settings[ROUND_SETTING_VOTE_INTERVAL] MINUTES)]."
		if(VOTE_RESULT_MAP)
			return "The next map will be [value]."
		if(VOTE_RESULT_STAFF)
			return "Staff will carry this out."

/datum/vote_option/proc/carry_out(datum/server_vote/vote)
	switch(result)
		if(VOTE_RESULT_ANNOUNCE)
			if(value)
				to_chat(world, announcement_block(span_boldannounce(html_encode(value))))
		if(VOTE_RESULT_END_ROUND)
			SSround_control.start_countdown(value, "The vote has decided to end the round.")
		if(VOTE_RESULT_CONTINUE)
			SSround_control.continue_round(value)
		if(VOTE_RESULT_MAP)
			var/datum/map_config/chosen = global.config.maplist?[value]
			if(!chosen)
				message_admins("The vote \"[html_encode(vote.question)]\" chose the map [html_encode(value)], which no longer exists.")
				return
			SSmapping.changemap(chosen)
			SSmapping.map_voted = TRUE
		if(VOTE_RESULT_EVENT)
			for(var/datum/round_event_control/event as anything in SSgamemode.control)
				if(event.type != value)
					continue
				message_admins("The vote \"[html_encode(vote.question)]\" started the event [event.name].")
				INVOKE_ASYNC(event, TYPE_PROC_REF(/datum/round_event_control, runEvent), FALSE, TRUE)
				return
		if(VOTE_RESULT_STAFF)
			message_admins(span_boldannounce("The vote \"[html_encode(vote.question)]\" chose \"[html_encode(text)]\". Staff should now carry it out[value ? ": [html_encode(value)]" : "."]"))

/// A vote everyone on the server can take part in. SSvote runs one at a time.
/datum/server_vote
	/// One of the VOTE_KIND_* defines.
	var/kind = VOTE_KIND_CUSTOM
	var/question
	/// Who started the vote, as shown to players.
	var/initiator
	var/list/datum/vote_option/options = list()
	/// How long the vote stays open, in deciseconds.
	var/length
	/// world.time a scheduled vote starts at.
	var/starts_at
	/// world.time the vote closes at. Set when it starts.
	var/ends_at
	/// ckey -> index of the chosen option.
	var/list/ballots = list()
	/// ckey -> how many votes that ballot counts for.
	var/list/weights = list()
	/// Whether some voters get more than one vote, see voting_power().
	var/weighted = FALSE
	/// Whether only living characters can vote.
	var/living_only = FALSE
	/// Whether the votes for each option stay hidden until the vote closes.
	var/hide_tally = FALSE

/datum/server_vote/New(initiator)
	src.initiator = initiator
	length = SSround_control.settings[ROUND_SETTING_VOTE_LENGTH] MINUTES
	weighted = SSround_control.settings[ROUND_SETTING_WEIGHTED]

/datum/server_vote/Destroy(force)
	QDEL_LIST(options)
	return ..()

/datum/server_vote/proc/can_vote(mob/voter)
	if(!voter?.ckey)
		return FALSE
	return !living_only || (isliving(voter) && voter.stat != DEAD)

/// How many votes this person's ballot counts for.
/datum/server_vote/proc/voting_power(mob/voter)
	. = 1
	if(!weighted)
		return
	if(voter.client?.holder)
		. += 5
	if(!ishuman(voter))
		return
	if(voter.stat != DEAD)
		. += 3
	if(voter.mind?.assigned_role && is_type_in_list(voter.mind.assigned_role, GLOB.townhall_positions))
		. += 5
		return
	for(var/datum/antagonist/antagonist as anything in voter.mind?.antag_datums)
		if(antagonist.increase_votepwr)
			. += 3

/// Records a ballot, replacing this person's earlier one. Returns FALSE if there is no such option.
/datum/server_vote/proc/cast(voter_ckey, option_index, power = 1)
	if(!voter_ckey || !isnum(option_index) || option_index != round(option_index) || option_index < 1 || option_index > length(options))
		return FALSE
	ballots[voter_ckey] = option_index
	weights[voter_ckey] = power
	return TRUE

/// Votes for each option, in the order of the options. Final is TRUE for the count that decides the vote.
/datum/server_vote/proc/tally(final = FALSE)
	. = new /list(length(options))
	for(var/i in 1 to length(options))
		.[i] = 0
	for(var/voter_ckey in ballots)
		.[ballots[voter_ckey]] += weights[voter_ckey]

/// All options with the most votes. Empty if nobody voted.
/datum/server_vote/proc/leading_options(list/tally)
	. = list()
	var/most = max(tally)
	if(!most)
		return
	for(var/i in 1 to length(options))
		if(tally[i] == most)
			. += options[i]

/// The option that wins with these votes, or null if none does. A tie decides nothing.
/datum/server_vote/proc/pick_winner(list/tally)
	RETURN_TYPE(/datum/vote_option)
	var/list/leading = leading_options(tally)
	return length(leading) == 1 ? leading[1] : null

/// The line under the counted votes.
/datum/server_vote/proc/result_text(datum/vote_option/winner, list/tally)
	if(winner)
		return "Result: [html_encode(winner.text)]"
	return length(ballots) ? "The vote is tied, so nothing changes." : "Nobody voted, so nothing changes."

/// Counts the votes, tells everyone and carries out the winning option.
/datum/server_vote/proc/conclude()
	var/list/tally = tally(final = TRUE)
	var/datum/vote_option/winner = pick_winner(tally)
	var/list/lines = list("<b>[html_encode(question)]</b>")
	for(var/i in 1 to length(options))
		var/datum/vote_option/option = options[i]
		lines += "[html_encode(option.text)]: [tally[i]]"
	lines += "<b>[result_text(winner, tally)]</b>"
	log_vote(lines.Join(" | "))
	to_chat(world, announcement_block(span_purple(lines.Join("<br>"))))
	winner?.carry_out(src)

/// Called when staff cancel the vote before it closes.
/datum/server_vote/proc/on_cancelled()
	return


/// Decides whether the round goes on. A tie or no votes keep it going.
/datum/server_vote/round_end
	kind = VOTE_KIND_ROUND_END
	question = "Should the round end?"

/datum/server_vote/round_end/New(initiator)
	. = ..()
	options += new /datum/vote_option("Continue playing", VOTE_RESULT_CONTINUE)
	options += new /datum/vote_option("End the round", VOTE_RESULT_END_ROUND)

/datum/server_vote/round_end/pick_winner(list/tally)
	return tally[2] > tally[1] ? options[2] : options[1]

/datum/server_vote/round_end/result_text(datum/vote_option/winner, list/tally)
	. = ..()
	if(tally[1] == tally[2])
		. += length(ballots) ? " (a tie keeps the round going)" : " (nobody voted)"

/datum/server_vote/round_end/conclude()
	. = ..()
	if(!SSround_control.countdown_running())
		SSround_control.continues++

/datum/server_vote/round_end/on_cancelled()
	SSround_control.restart_vote_clock()


/// Chooses the next map.
/datum/server_vote/map
	kind = VOTE_KIND_MAP
	question = "Which map should be next?"

/datum/server_vote/map/New(initiator)
	. = ..()
	for(var/map_name in global.config.maplist)
		var/datum/map_config/map = global.config.maplist[map_name]
		if(map.available_for_vote())
			options += new /datum/vote_option(map.map_name, VOTE_RESULT_MAP, map.map_name)

/// Everyone present who did not vote counts for the default map, unless the config says otherwise.
/datum/server_vote/map/tally(final = FALSE)
	. = ..()
	if(!final || CONFIG_GET(flag/default_no_vote))
		return
	for(var/i in 1 to length(options))
		var/datum/vote_option/option = options[i]
		if(option.value != global.config.defaultmap?.map_name)
			continue
		for(var/client/player as anything in GLOB.clients)
			if(player && !ballots[player.ckey] && !player.is_afk())
				.[i]++
		return

/datum/server_vote/map/pick_winner(list/tally)
	var/list/leading = leading_options(tally)
	return length(leading) ? pick(leading) : null


/// A vote written by staff in the Round Control window.
/datum/server_vote/custom

/**
 * Fills the vote in from what the Round Control window sent.
 * Returns what is wrong with it, or null if the vote is ready.
 */
/datum/server_vote/custom/proc/fill_in(list/params)
	question = clean_vote_text(params["question"], VOTE_MAX_QUESTION_LENGTH)
	if(!question)
		return "The vote needs a question."

	var/minutes = clean_vote_minutes(params["length"], 1, 60)
	if(!minutes)
		return "The vote can stay open for 1 to 60 minutes."
	length = minutes MINUTES

	weighted = !!params["weighted"]
	living_only = !!params["living_only"]
	hide_tally = !!params["hide_tally"]

	var/list/sent_options = params["options"]
	if(!islist(sent_options) || length(sent_options) < VOTE_MIN_OPTIONS || length(sent_options) > VOTE_MAX_OPTIONS)
		return "The vote needs [VOTE_MIN_OPTIONS] to [VOTE_MAX_OPTIONS] options."
	var/list/used_texts = list()
	for(var/list/sent_option in sent_options)
		var/text = clean_vote_text(sent_option["text"], VOTE_MAX_OPTION_LENGTH)
		if(!text)
			return "Every option needs a text."
		if(LOWER_TEXT(text) in used_texts)
			return "Two options have the same text: [text]."
		used_texts += LOWER_TEXT(text)

		var/result = sent_option["result"]
		var/value = sent_option["value"]
		switch(result)
			if(VOTE_RESULT_ANNOUNCE, VOTE_RESULT_STAFF)
				value = clean_vote_text(value, VOTE_MAX_MESSAGE_LENGTH)
			if(VOTE_RESULT_END_ROUND, VOTE_RESULT_CONTINUE)
				value = clean_vote_minutes(value)
				if(!value)
					return "\"[text]\" needs a time in minutes."
			if(VOTE_RESULT_MAP)
				if(!istext(value) || !global.config.maplist?[value]) // there is no list without a maps.txt
					return "\"[text]\" needs a map."
			if(VOTE_RESULT_EVENT)
				value = istext(value) ? text2path(value) : null
				if(!SSround_control.can_vote_for_event(value))
					return "\"[text]\" needs an event."
			else
				return "\"[text]\" has no result."
		options += new /datum/vote_option(text, result, value)
	if(length(options) != length(sent_options))
		return "One of the options could not be read."

/// Trimmed text of a limited length, or null if there is nothing in it.
/proc/clean_vote_text(text, max_length)
	if(!istext(text))
		return null
	return trim(copytext_char(text, 1, max_length + 1)) || null

/// Whole minutes within the limits, or null if this is not a number within them.
/proc/clean_vote_minutes(minutes, lowest = 1, highest = ROUND_CONTROL_MAX_MINUTES)
	if(!isnum(minutes))
		return null
	minutes = round(minutes, 1)
	return (minutes >= lowest && minutes <= highest) ? minutes : null
