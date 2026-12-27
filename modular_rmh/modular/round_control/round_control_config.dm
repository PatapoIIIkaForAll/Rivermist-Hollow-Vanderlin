/// Starting values of the Round Control window. Staff can change them during a round, see SSround_control.

/// Hold round end votes on a timer.
/datum/config_entry/flag/auto_round_end_vote

/// Minutes from the start of the round to the first automatic round end vote.
/datum/config_entry/number/round_end_vote_first
	config_entry_value = 1440
	min_val = 5
	max_val = ROUND_CONTROL_MAX_MINUTES

/// Minutes from a round end vote that kept the round going to the next one.
/datum/config_entry/number/round_end_vote_interval
	config_entry_value = 1440
	min_val = 5
	max_val = ROUND_CONTROL_MAX_MINUTES

/// Minutes players have to finish their scenes once it is decided that the round ends.
/datum/config_entry/number/round_end_grace_period
	config_entry_value = 10
	min_val = 1
	max_val = ROUND_CONTROL_MAX_MINUTES

/// How many round end votes may keep the round going before it ends without another vote. 0 is no limit.
/datum/config_entry/number/round_end_max_continues
	config_entry_value = 0
	min_val = 0
	max_val = 100

/// Hold a map vote once the round is ending.
/datum/config_entry/flag/round_end_map_vote

/// Living characters, town hall roles, antagonists and staff get more than one vote.
/datum/config_entry/flag/weighted_votes
