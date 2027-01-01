/// Shared setup: a round in progress, known settings, and everything put back afterwards.
/datum/unit_test/round_control
	abstract_type = /datum/unit_test/round_control
	var/list/old_settings
	var/list/old_saved_settings
	var/old_round_state
	var/old_round_start
	var/save_path = "data/unit_test_round_control.json"

/datum/unit_test/round_control/New()
	. = ..()
	old_settings = SSround_control.settings
	old_saved_settings = SSround_control.saved_settings
	old_round_state = SSticker.current_state
	old_round_start = SSticker.round_start_time
	SSround_control.settings = list(
		ROUND_SETTING_AUTO_VOTE = TRUE,
		ROUND_SETTING_FIRST_VOTE = 1440,
		ROUND_SETTING_VOTE_INTERVAL = 60,
		ROUND_SETTING_VOTE_LENGTH = 2,
		ROUND_SETTING_COUNTDOWN = 10,
		ROUND_SETTING_MAX_CONTINUES = 0,
		ROUND_SETTING_MAP_VOTE = FALSE,
		ROUND_SETTING_WEIGHTED = FALSE,
	)
	SSticker.current_state = GAME_STATE_PLAYING
	clear_state()

/datum/unit_test/round_control/Destroy()
	clear_state()
	SSround_control.settings = old_settings
	SSround_control.saved_settings = old_saved_settings
	SSticker.current_state = old_round_state
	SSticker.round_start_time = old_round_start
	fdel(save_path)
	return ..()

/datum/unit_test/round_control/proc/clear_state()
	if(SSvote.current)
		SSvote.drop_vote()
	QDEL_LIST(SSvote.scheduled)
	SSround_control.countdown_ends_at = null
	SSround_control.countdown_paused_left = null
	SSround_control.countdown_reminders = list()
	SSround_control.vote_clock_start = null
	SSround_control.next_vote_override = null
	SSround_control.continues = 0

/// Runs a round end vote with this many ballots for each side.
/datum/unit_test/round_control/proc/hold_round_end_vote(for_continuing, for_ending)
	SSvote.start_vote(new /datum/server_vote/round_end("a unit test"))
	for(var/i in 1 to for_continuing)
		SSvote.current.cast("continue[i]", 1)
	for(var/i in 1 to for_ending)
		SSvote.current.cast("end[i]", 2)
	SSvote.finish_vote()


/// The first vote comes after the set time, and a vote that keeps the round going restarts the clock.
/datum/unit_test/round_control/automatic_vote/Run()
	SSticker.round_start_time = world.time - 1439 MINUTES
	SSround_control.fire()
	TEST_ASSERT_NULL(SSvote.current, "The first vote was held too early")

	SSticker.round_start_time = world.time - 1440 MINUTES
	SSround_control.settings[ROUND_SETTING_AUTO_VOTE] = FALSE
	SSround_control.fire()
	TEST_ASSERT_NULL(SSvote.current, "A vote was held although automatic votes are off")

	SSround_control.settings[ROUND_SETTING_AUTO_VOTE] = TRUE
	SSround_control.fire()
	TEST_ASSERT_EQUAL(SSvote.current?.kind, VOTE_KIND_ROUND_END, "The first vote was not held on time")

	SSvote.cancel_vote()
	SSround_control.fire()
	TEST_ASSERT_NULL(SSvote.current, "A cancelled vote started again at once")
	TEST_ASSERT_EQUAL(SSround_control.next_vote_at(), world.time + 60 MINUTES, "A cancelled vote did not restart the clock")

	SSround_control.settings[ROUND_SETTING_MAX_CONTINUES] = 1
	SSround_control.next_vote_override = world.time
	SSround_control.fire()
	TEST_ASSERT(SSvote.current, "The second vote was not held")
	SSvote.finish_vote()
	SSround_control.next_vote_override = world.time
	SSround_control.fire()
	TEST_ASSERT(SSround_control.countdown_running(), "The round did not end after being continued as often as allowed")


/// Only a majority for ending ends the round.
/datum/unit_test/round_control/round_end_result/Run()
	hold_round_end_vote(0, 0)
	TEST_ASSERT(!SSround_control.countdown_running(), "The round ends although nobody voted")
	hold_round_end_vote(2, 2)
	TEST_ASSERT(!SSround_control.countdown_running(), "The round ends although the vote was tied")
	hold_round_end_vote(3, 2)
	TEST_ASSERT(!SSround_control.countdown_running(), "The round ends although most voted to continue")
	TEST_ASSERT_EQUAL(SSround_control.continues, 3, "Votes that kept the round going were not counted")
	hold_round_end_vote(2, 3)
	TEST_ASSERT(SSround_control.countdown_running(), "The round goes on although most voted to end it")
	TEST_ASSERT_EQUAL(SSround_control.countdown_left(), 10 MINUTES, "Players did not get the set time after the vote")
	TEST_ASSERT(!SSgamemode.check_finished(), "The round ended at once")
	SSround_control.countdown_ends_at = world.time
	TEST_ASSERT(SSgamemode.check_finished(), "The round did not end when the countdown was over")


/// A person has one ballot, and can change it.
/datum/unit_test/round_control/ballots/Run()
	var/datum/server_vote/round_end/vote = allocate(/datum/server_vote/round_end, "a unit test")
	TEST_ASSERT(vote.cast("someone", 1), "A ballot was refused")
	TEST_ASSERT(vote.cast("someone", 2, 4), "A changed ballot was refused")
	for(var/bad_option in list(0, 3, 1.5, -1, "1", null))
		TEST_ASSERT(!vote.cast("someone", bad_option), "A ballot for option [bad_option] was accepted")
	var/list/tally = vote.tally()
	TEST_ASSERT_EQUAL(tally[1], 0, "The earlier ballot still counts")
	TEST_ASSERT_EQUAL(tally[2], 4, "The ballot does not count for as much as it should")


/// Staff can pause, change and cancel the countdown, and reminders do not repeat.
/datum/unit_test/round_control/countdown/Run()
	TEST_ASSERT(SSround_control.start_countdown(4, "Unit test."), "The countdown did not start")
	TEST_ASSERT_EQUAL(length(SSround_control.countdown_reminders), 2, "Wrong reminders for a countdown of 4 minutes")
	SSround_control.countdown_ends_at = world.time + 90 SECONDS
	SSround_control.fire()
	TEST_ASSERT_EQUAL(length(SSround_control.countdown_reminders), 1, "The reminder was not used up")

	TEST_ASSERT(SSround_control.pause_countdown(), "The countdown could not be paused")
	SSround_control.countdown_ends_at = world.time - 1 MINUTES
	TEST_ASSERT(!SSround_control.countdown_finished(), "A paused countdown ended the round")
	TEST_ASSERT(SSround_control.resume_countdown(), "The countdown could not be resumed")
	TEST_ASSERT_EQUAL(SSround_control.countdown_left(), 90 SECONDS, "Pausing changed the time left")

	SSround_control.adjust_countdown(5)
	TEST_ASSERT_EQUAL(SSround_control.countdown_left(), 390 SECONDS, "The countdown was not extended")
	SSround_control.adjust_countdown(-60)
	TEST_ASSERT(SSround_control.countdown_left() > 0, "Shortening the countdown ended the round at once")

	TEST_ASSERT(!SSround_control.end_from_play("Unit test."), "An event in play gave more time than was left")
	TEST_ASSERT(SSround_control.cancel_countdown(), "The countdown could not be cancelled")
	TEST_ASSERT(!SSround_control.countdown_running(), "The cancelled countdown is still running")
	TEST_ASSERT_EQUAL(SSround_control.next_vote_at(), world.time + 60 MINUTES, "The next vote does not count from the cancelled countdown")


/// Settings are checked, never bring a vote on at once, and survive a restart.
/datum/unit_test/round_control/settings/Run()
	for(var/list/bad in list(
		list(ROUND_SETTING_COUNTDOWN, 0),
		list(ROUND_SETTING_COUNTDOWN, "10"),
		list(ROUND_SETTING_VOTE_LENGTH, 61),
		list("no such setting", 1),
		list(null, 1),
	))
		TEST_ASSERT(!SSround_control.set_setting(bad[1], bad[2]), "The setting [bad[1]] accepted [bad[2]]")

	SSticker.round_start_time = world.time - 100 MINUTES
	TEST_ASSERT(SSround_control.set_setting(ROUND_SETTING_FIRST_VOTE, 120), "A valid setting was refused")
	TEST_ASSERT_EQUAL(SSround_control.next_vote_at(), world.time + 20 MINUTES, "The new time of the first vote does not apply at once")
	SSround_control.set_setting(ROUND_SETTING_FIRST_VOTE, 30)
	TEST_ASSERT(SSround_control.next_vote_at() > world.time, "Changing a setting started a vote at once")

	SSround_control.save_settings(save_path)
	var/list/loaded = SSround_control.load_settings(save_path)
	TEST_ASSERT(same_round_settings(SSround_control.settings, loaded), "The settings changed on the way to the file and back")

	fdel(save_path)
	text2file("{\"[ROUND_SETTING_COUNTDOWN]\":-5,\"[ROUND_SETTING_MAP_VOTE]\":1,\"something else\":3}", save_path)
	loaded = SSround_control.load_settings(save_path)
	TEST_ASSERT_EQUAL(length(loaded), 1, "Settings that do not fit were loaded")
	fdel(save_path)
	text2file("not json", save_path)
	TEST_ASSERT_NULL(SSround_control.load_settings(save_path), "A broken file gave settings")


/// Votes written by staff are checked, and their winning option is carried out.
/datum/unit_test/round_control/custom_vote
	/// What the Round Control window sends for a valid vote.
	var/list/valid = list(
		"question" = "  What now?  ",
		"length" = 5,
		"hide_tally" = TRUE,
		"options" = list(
			list("text" = "Finish", "result" = VOTE_RESULT_END_ROUND, "value" = 15),
			list("text" = "Go on", "result" = VOTE_RESULT_CONTINUE, "value" = 180),
			list("text" = "Nothing", "result" = VOTE_RESULT_ANNOUNCE, "value" = ""),
		),
	)

/datum/unit_test/round_control/custom_vote/proc/problem_with(key, value)
	var/list/params = deepCopyList(valid)
	params[key] = value
	var/datum/server_vote/custom/vote = allocate(/datum/server_vote/custom, "a unit test")
	return vote.fill_in(params)

/datum/unit_test/round_control/custom_vote/proc/start_valid_vote()
	var/datum/server_vote/custom/vote = new("a unit test")
	. = vote.fill_in(deepCopyList(valid))
	SSvote.start_vote(vote)

/datum/unit_test/round_control/custom_vote/Run()
	TEST_ASSERT_NULL(start_valid_vote(), "A valid vote was refused")
	TEST_ASSERT_EQUAL(SSvote.current.question, "What now?", "The question was not trimmed")
	TEST_ASSERT_EQUAL(SSvote.current.ends_at, world.time + 5 MINUTES, "The vote does not stay open for as long as staff set")
	SSvote.current.cast("one", 1)
	SSvote.finish_vote()
	TEST_ASSERT_EQUAL(SSround_control.countdown_left(), 15 MINUTES, "The option that ends the round was not carried out")

	start_valid_vote()
	SSvote.current.cast("one", 2)
	SSvote.finish_vote()
	TEST_ASSERT(!SSround_control.countdown_running(), "The option to go on did not stop the countdown")
	TEST_ASSERT_EQUAL(SSround_control.next_vote_at(), world.time + 180 MINUTES, "The option to go on did not move the next vote")

	start_valid_vote()
	SSvote.current.cast("one", 1)
	SSvote.current.cast("two", 2)
	SSvote.finish_vote()
	TEST_ASSERT(!SSround_control.countdown_running(), "A tie was decided")

	TEST_ASSERT(problem_with("question", "   "), "A vote without a question was accepted")
	TEST_ASSERT(problem_with("length", 0), "A vote without a length was accepted")
	TEST_ASSERT(problem_with("options", list(list("text" = "Alone", "result" = VOTE_RESULT_ANNOUNCE))), "A vote with one option was accepted")
	var/list/other_option = list("text" = "Other", "result" = VOTE_RESULT_ANNOUNCE)
	for(var/list/bad_option in list(
		list("text" = "other", "result" = VOTE_RESULT_ANNOUNCE),
		list("text" = "", "result" = VOTE_RESULT_ANNOUNCE),
		list("text" = "End", "result" = VOTE_RESULT_END_ROUND, "value" = -5),
		list("text" = "Map", "result" = VOTE_RESULT_MAP, "value" = "No Such Map"),
		list("text" = "Event", "result" = VOTE_RESULT_EVENT, "value" = "/datum/unit_test"),
		list("text" = "Odd", "result" = "no such result"),
	))
		TEST_ASSERT(problem_with("options", list(other_option, bad_option)), "This option was accepted: [json_encode(bad_option)]")

	var/datum/server_vote/custom/later = new("a unit test")
	later.fill_in(deepCopyList(valid))
	SSvote.schedule_vote(later, 10 MINUTES)
	SSvote.fire()
	TEST_ASSERT_NULL(SSvote.current, "A scheduled vote started early")
	later.starts_at = world.time
	SSvote.fire()
	TEST_ASSERT_EQUAL(SSvote.current, later, "A scheduled vote did not start")
	TEST_ASSERT(!length(SSvote.scheduled), "The vote is still scheduled after it started")


/// The windows get their data, and staff actions reach the vote and the countdown.
/datum/unit_test/round_control/windows/Run()
	var/mob/living/carbon/human/person = allocate(/mob/living/carbon/human)
	TEST_ASSERT(!SSround_control.ui_data(person)["can_server"], "Someone without rights can change the settings")
	TEST_ASSERT_EQUAL(length(SSround_control.ui_static_data(person)["maps"]), length(global.config.maplist), "The window does not offer the maps from the config")
	TEST_ASSERT_NULL(SSvote.ui_data(person)["vote"], "The voting window shows a vote when there is none")

	TEST_ASSERT(SSround_control.vote_act(person, "start_custom_vote", list(
		"question" = "Now?",
		"length" = 1,
		"hide_tally" = TRUE,
		"options" = list(
			list("text" = "Yes", "result" = VOTE_RESULT_STAFF, "value" = "Do it"),
			list("text" = "No", "result" = VOTE_RESULT_ANNOUNCE),
		),
	)), "Staff could not start a vote")
	SSvote.current.cast("someone", 1)
	var/list/shown_vote = SSvote.ui_data(person)["vote"]
	TEST_ASSERT_EQUAL(shown_vote["question"], "Now?", "The voting window shows the wrong vote")
	TEST_ASSERT_NULL(shown_vote["options"][1]["votes"], "The voting window shows a count that should be hidden")
	TEST_ASSERT_EQUAL(SSround_control.ui_data(person)["vote"]["options"][1]["votes"], 1, "Staff do not see the count")
	TEST_ASSERT(!SSround_control.vote_act(person, "start_round_end_vote"), "A second vote started over the first")
	TEST_ASSERT(SSround_control.vote_act(person, "cancel_vote"), "Staff could not cancel the vote")

	TEST_ASSERT(SSround_control.vote_act(person, "start_round_end_vote"), "Staff could not start a round end vote")
	TEST_ASSERT(SSround_control.server_act(person, "start_countdown", list("minutes" = 20)), "Staff could not start the countdown")
	TEST_ASSERT_NULL(SSvote.current, "The round end vote goes on although the end is decided")
	TEST_ASSERT_EQUAL(SSvote.ui_data(person)["countdown"], 20 * 60, "The voting window shows the wrong time left")
	TEST_ASSERT_EQUAL(SSround_control.ui_data(person)["countdown"]["left"], 20 * 60, "Staff see the wrong time left")
	TEST_ASSERT(SSround_control.server_act(person, "cancel_countdown"), "Staff could not cancel the countdown")

	TEST_ASSERT(SSround_control.server_act(person, "set_setting", list("setting" = ROUND_SETTING_AUTO_VOTE, "value" = 0)), "Staff could not turn off automatic votes")
	TEST_ASSERT_NULL(SSround_control.ui_data(person)["next_vote"], "A next vote is shown although automatic votes are off")
