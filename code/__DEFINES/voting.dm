/// Kinds of votes, sent to the voting window.
#define VOTE_KIND_ROUND_END "round_end"
#define VOTE_KIND_MAP "map"
#define VOTE_KIND_CUSTOM "custom"

/// What an option of a vote does when it wins.
#define VOTE_RESULT_ANNOUNCE "announce"
#define VOTE_RESULT_END_ROUND "end_round"
#define VOTE_RESULT_CONTINUE "continue"
#define VOTE_RESULT_MAP "map"
#define VOTE_RESULT_EVENT "event"
#define VOTE_RESULT_STAFF "staff"

#define VOTE_MIN_OPTIONS 2
#define VOTE_MAX_OPTIONS 10
#define VOTE_MAX_QUESTION_LENGTH 200
#define VOTE_MAX_OPTION_LENGTH 100
#define VOTE_MAX_MESSAGE_LENGTH 500

/// Settings of SSround_control. Times are in minutes.
#define ROUND_SETTING_AUTO_VOTE "auto_vote"
#define ROUND_SETTING_FIRST_VOTE "first_vote"
#define ROUND_SETTING_VOTE_INTERVAL "vote_interval"
#define ROUND_SETTING_VOTE_LENGTH "vote_length"
#define ROUND_SETTING_COUNTDOWN "countdown"
#define ROUND_SETTING_MAX_CONTINUES "max_continues"
#define ROUND_SETTING_MAP_VOTE "map_vote"
#define ROUND_SETTING_WEIGHTED "weighted"

/// Longest time staff can enter anywhere in the Round Control window, in minutes.
#define ROUND_CONTROL_MAX_MINUTES (7 * 24 * 60)
