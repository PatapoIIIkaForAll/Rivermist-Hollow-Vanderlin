/datum/enterprise_audience/proc/is_idle(mob/who)
	return !is_here(who) || !!(who.client && (who.client.manual_afk || who.client.is_afk(ENTERPRISE_IDLE_TIME)))

/datum/status_effect/enterprise_absent
	id = "enterprise_absent"
	duration = -1
	tick_interval = STATUS_EFFECT_NO_TICK
	alert_type = null
	var/old_invisibility = 0
	var/old_opacity = MOUSE_OPACITY_ICON
	var/shielded = FALSE
	var/static/list/signs_of_life = list(
		COMSIG_MOB_LOGIN,
		COMSIG_MOB_CLICKON,
		COMSIG_MOB_CLIENT_PRE_MOVE,
		COMSIG_MOB_SAY,
		COMSIG_LIVING_DEATH,
	)

/datum/status_effect/enterprise_absent/on_apply()
	old_invisibility = owner.invisibility
	old_opacity = owner.mouse_opacity
	owner.invisibility = INVISIBILITY_MAXIMUM
	owner.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	owner.add_traits(list(TRAIT_UNDENSE, TRAIT_STASIS), TRAIT_STATUS_EFFECT(id))
	if(!(owner.status_flags & GODMODE))
		owner.status_flags |= GODMODE
		shielded = TRUE
	RegisterSignals(owner, signs_of_life, PROC_REF(on_return))
	return ..()

/datum/status_effect/enterprise_absent/on_remove()
	UnregisterSignal(owner, signs_of_life)
	owner.invisibility = old_invisibility
	owner.mouse_opacity = old_opacity
	owner.remove_traits(list(TRAIT_UNDENSE, TRAIT_STASIS), TRAIT_STATUS_EFFECT(id))
	if(shielded)
		owner.status_flags &= ~GODMODE
	return ..()

/datum/status_effect/enterprise_absent/proc/on_return(datum/source)
	SIGNAL_HANDLER
	qdel(src)
