/datum/enterprise_audience/proc/get_idle_time(mob/who)
	return who?.client ? who.client.inactivity : 0

/datum/enterprise_audience/proc/is_idle(mob/who)
	return !is_here(who) || get_idle_time(who) >= ENTERPRISE_TENANT_AWAY_TIME

/datum/status_effect/enterprise_absent
	id = "enterprise_absent"
	duration = -1
	tick_interval = STATUS_EFFECT_NO_TICK
	status_type = STATUS_EFFECT_REPLACE
	alert_type = null
	var/datum/enterprise_audience/audience
	var/hidden = FALSE
	var/old_invisibility = 0
	var/old_opacity = MOUSE_OPACITY_ICON
	var/shielded = FALSE
	var/static/list/signs_of_life = list(
		COMSIG_MOB_CLICKON,
		COMSIG_MOB_CLIENT_PRE_MOVE,
		COMSIG_MOB_SAY,
		COMSIG_MOB_EMOTE,
	)

/datum/status_effect/enterprise_absent/on_creation(mob/living/new_owner, duration_override, datum/enterprise_audience/new_audience)
	audience = new_audience || new /datum/enterprise_audience
	return ..()

/datum/status_effect/enterprise_absent/Destroy()
	. = ..()
	audience = null

/datum/status_effect/enterprise_absent/on_apply()
	RegisterSignal(owner, COMSIG_MOB_LOGIN, PROC_REF(on_return))
	RegisterSignal(owner, COMSIG_MOB_LOGOUT, PROC_REF(on_leave))
	RegisterSignal(owner, COMSIG_LIVING_DEATH, PROC_REF(on_death))
	if(audience.is_idle(owner))
		hide()
	else
		plan_look()
	return ..()

/datum/status_effect/enterprise_absent/on_remove()
	UnregisterSignal(owner, list(COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH))
	show()
	return ..()

/datum/status_effect/enterprise_absent/proc/hide()
	hidden = TRUE
	old_invisibility = owner.invisibility
	old_opacity = owner.mouse_opacity
	owner.invisibility = INVISIBILITY_MAXIMUM
	owner.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	owner.add_traits(list(TRAIT_UNDENSE, TRAIT_STASIS), TRAIT_STATUS_EFFECT(id))
	if(!(owner.status_flags & GODMODE))
		owner.status_flags |= GODMODE
		shielded = TRUE
	RegisterSignals(owner, signs_of_life, PROC_REF(on_sign_of_life))

/datum/status_effect/enterprise_absent/proc/show()
	if(!hidden)
		return
	hidden = FALSE
	UnregisterSignal(owner, signs_of_life)
	owner.invisibility = old_invisibility
	owner.mouse_opacity = old_opacity
	owner.remove_traits(list(TRAIT_UNDENSE, TRAIT_STASIS), TRAIT_STATUS_EFFECT(id))
	if(shielded)
		owner.status_flags &= ~GODMODE
		shielded = FALSE

/datum/status_effect/enterprise_absent/proc/is_at_carriage()
	var/turf/place = get_turf(owner)
	for(var/obj/structure/train/carriage/not_train/carriage as anything in GLOB.enterprise_carriages)
		if(carriage.z == place?.z && get_dist(carriage, place) <= ENTERPRISE_CARRIAGE_RANGE)
			return TRUE
	return FALSE

/datum/status_effect/enterprise_absent/proc/is_left_alone()
	return isturf(owner.loc) && !owner.pulledby && !owner.buckled && !owner.InCritical()

/datum/status_effect/enterprise_absent/proc/plan_look()
	addtimer(CALLBACK(src, PROC_REF(look)), ENTERPRISE_ABSENT_LOOK_TIME, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/status_effect/enterprise_absent/proc/look()
	if(hidden)
		return
	if(!is_at_carriage())
		qdel(src)
		return
	if(audience.is_idle(owner) && is_left_alone())
		hide()
	else
		plan_look()

/datum/status_effect/enterprise_absent/proc/on_return(datum/source)
	SIGNAL_HANDLER
	show()
	plan_look()

/datum/status_effect/enterprise_absent/proc/on_sign_of_life(datum/source)
	SIGNAL_HANDLER
	if(audience.is_here(owner))
		on_return(source)

/datum/status_effect/enterprise_absent/proc/on_leave(datum/source)
	SIGNAL_HANDLER
	plan_look()

/datum/status_effect/enterprise_absent/proc/on_death(datum/source)
	SIGNAL_HANDLER
	qdel(src)
