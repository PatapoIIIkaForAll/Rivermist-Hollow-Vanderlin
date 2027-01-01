// Non-blocking swing windup (TA port). The attack chain still sleeps for the
// windup, but this effect makes the windup *visible game state*: clicks are
// gated via is_swinging(), and disrupt-type swings can be cancelled by a hit.

/// Shortest windup, in deciseconds, that outlines the swinger.
#define SWING_TELEGRAPH_MIN 4
/// The effect outlives the windup by this much, so the disrupt check after the sleep can still read it.
#define SWING_WINDUP_GRACE 2
/// Windup of the heaviest animals, in deciseconds.
#define BEAST_HEAVY_WINDUP 7

/datum/status_effect/swingdelay
	id = "swingdelay"
	duration = 1 SECONDS
	alert_type = null
	status_type = STATUS_EFFECT_REPLACE
	/// Outline of the swinger during a long windup.
	var/telegraph_color = "#f2ead0"

/datum/status_effect/swingdelay/on_creation(mob/living/new_owner, duration_override, ...)
	. = ..()
	if(!.)
		return
	if(initial_duration - SWING_WINDUP_GRACE >= SWING_TELEGRAPH_MIN)
		owner.add_filter(get_telegraph_filter_name(), 2, outline_filter(1, telegraph_color))

/datum/status_effect/swingdelay/on_apply()
	. = ..()
	owner.swing_state = TRUE

/datum/status_effect/swingdelay/on_remove()
	. = ..()
	hide_telegraph()

/// The kinds of swing can overlap, so each has an outline of its own.
/datum/status_effect/swingdelay/proc/get_telegraph_filter_name()
	return "[id]_telegraph"

/datum/status_effect/swingdelay/proc/hide_telegraph()
	owner?.remove_filter(get_telegraph_filter_name())

/datum/status_effect/swingdelay/penalty
	id = "swingdelay_penalty"

/datum/status_effect/swingdelay/disrupt
	id = "swingdelay_disrupt"
	telegraph_color = "#e02020"
	var/is_disrupted = FALSE
	var/apply_slow = FALSE

/datum/status_effect/swingdelay/disrupt/on_creation(mob/living/new_owner, newdur, apply_slow = FALSE)
	src.apply_slow = apply_slow
	return ..()

/datum/status_effect/swingdelay/disrupt/on_apply()
	. = ..()
	if(apply_slow)
		owner.add_movespeed_modifier(MOVESPEED_ID_STATUS_EFFECT(id), multiplicative_slowdown = 2)

/datum/status_effect/swingdelay/disrupt/on_remove()
	. = ..()
	if(apply_slow)
		owner?.remove_movespeed_modifier(MOVESPEED_ID_STATUS_EFFECT(id))

/datum/status_effect/swingdelay/disrupt/proc/attacked()
	owner.swing_state = FALSE
	is_disrupted = TRUE
	hide_telegraph()
	owner.balloon_alert_to_viewers("<font color='#d07171'>interrupted!</font>", balloon_flag = DISABLE_BALLOON_COMBAT, y_offset = -8)

// ---- Swing state helpers (moved here from click.dm, natural home alongside the effects) ----

/// Deciseconds this mob winds up before a blow with swing_intent lands.
/mob/living/proc/get_swing_windup(datum/intent/swing_intent)
	return swing_intent?.swingdelay || 0

/mob/living/simple_animal/get_swing_windup(datum/intent/swing_intent)
	. = ..()
	// Someone steering the animal strikes as fast as its intent allows.
	if(!client)
		. = max(., attack_windup)

/mob/living/proc/add_swingdelay(datum/intent/swing_intent, windup)
	if(!windup || !swing_intent?.swingdelay_type)
		return FALSE
	var/delay = windup + SWING_WINDUP_GRACE
	switch(swing_intent.swingdelay_type)
		if(SWINGDELAY_NORMAL)
			apply_status_effect(/datum/status_effect/swingdelay, delay)
			return TRUE
		if(SWINGDELAY_PENALTY)
			apply_status_effect(/datum/status_effect/swingdelay/penalty, delay)
			return TRUE
		if(SWINGDELAY_CANCEL, SWINGDELAY_CANCELSLOW)
			apply_status_effect(/datum/status_effect/swingdelay/disrupt, delay, (swing_intent.swingdelay_type == SWINGDELAY_CANCELSLOW))
			return TRUE

/mob/living/proc/is_swinging(disrupt_only = FALSE)
	if(disrupt_only)
		return has_status_effect(/datum/status_effect/swingdelay/disrupt)
	return (has_status_effect(/datum/status_effect/swingdelay) || has_status_effect(/datum/status_effect/swingdelay/penalty) || has_status_effect(/datum/status_effect/swingdelay/disrupt))

/// Shared swing-windup wrapper: applies the windup status effect, sleeps the
/// windup, then reports whether the swing survived (FALSE = disrupted, abort the blow).
/mob/living/proc/do_swing_windup(datum/intent/swing_intent)
	var/windup = get_swing_windup(swing_intent)
	if(windup)
		add_swingdelay(swing_intent, windup)
		sleep(windup)
	var/datum/status_effect/swingdelay/current_swing = is_swinging()
	current_swing?.hide_telegraph()
	if(current_swing && !swing_state)
		return FALSE
	swing_state = FALSE
	return TRUE
