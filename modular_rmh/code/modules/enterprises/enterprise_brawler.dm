/datum/quirk/positive/drunken_brawler
	parent_type = /datum/quirk/positive/restored
	name = "Drunken Brawler"
	desc = "I fight best with a drink in hand and fire in my belly. Inside a tavern, once I have had enough, I can fly into a Drunken Rage."
	desc_hint = "The rage lasts for as long as you keep drinking. Leave the tavern or sober up, and you will pass out."
	point_value = -3
	granted_traits = list(TRAIT_DRUNKEN_BRAWLER)
	stat_changes = list(STAT_STRENGTH = 1, STAT_ENDURANCE = 1)
	minimum_skill_ranks = list(/datum/skill/combat/wrestling = 20, /datum/skill/combat/unarmed = 20)
	preview_render = FALSE
	var/datum/action/cooldown/drunken_rage/rage

/datum/quirk/positive/drunken_brawler/on_spawn()
	. = ..()
	if(!ishuman(owner))
		return
	RegisterSignal(owner, COMSIG_ENTER_AREA, PROC_REF(on_enter_area))
	RegisterSignal(owner, COMSIG_EXIT_AREA, PROC_REF(on_exit_area))
	on_enter_area(owner, get_area(owner))

/datum/quirk/positive/drunken_brawler/on_remove()
	if(owner)
		UnregisterSignal(owner, list(COMSIG_ENTER_AREA, COMSIG_EXIT_AREA))
		owner.remove_status_effect(/datum/status_effect/buff/drunken_rage)
	QDEL_NULL(rage)
	return ..()

/datum/quirk/positive/drunken_brawler/proc/on_enter_area(mob/living/source, area/entered)
	SIGNAL_HANDLER
	if(rage || !entered?.tavern_area)
		return
	rage = new(source)
	rage.Grant(source)

/datum/quirk/positive/drunken_brawler/proc/on_exit_area(mob/living/source, area/exited)
	SIGNAL_HANDLER
	var/area/here = get_area(source)
	if(!rage || here?.tavern_area)
		return
	QDEL_NULL(rage)
	if(!source.has_status_effect(/datum/status_effect/buff/drunken_rage))
		return
	source.remove_status_effect(/datum/status_effect/buff/drunken_rage)
	to_chat(source, span_boldwarning(get_preferred_ui_language(source) == "ru" ? "За порогом таверны хмельная сила уходит, и на меня наваливается усталость." : "Past the tavern door the drunken strength leaves me, and exhaustion rolls over me."))
	addtimer(CALLBACK(source, TYPE_PROC_REF(/mob/living, Sleeping), 1 MINUTES), rand(30 SECONDS, 60 SECONDS))

/datum/action/cooldown/drunken_rage
	name = "Drunken Rage"
	desc = "Let the drink do the fighting. It takes alcohol in the blood and a tavern around."
	button_icon = 'icons/mob/actions/roguespells.dmi'
	button_icon_state = "bloodrage"
	cooldown_time = 30 SECONDS
	check_flags = AB_CHECK_CONSCIOUS

/datum/action/cooldown/drunken_rage/Activate(atom/target)
	var/mob/living/carbon/brawler = owner
	if(!istype(brawler) || brawler.has_status_effect(/datum/status_effect/buff/drunken_rage))
		return FALSE
	if(brawler.drunkenness < ENTERPRISE_RAGE_DRINK)
		to_chat(brawler, span_warning(get_preferred_ui_language(brawler) == "ru" ? "Во мне слишком мало хмеля для драки." : "There is not enough drink in me for a fight."))
		return FALSE
	brawler.apply_status_effect(/datum/status_effect/buff/drunken_rage)
	StartCooldown()
	return TRUE

/datum/status_effect/buff/drunken_rage
	id = "drunken_rage"
	alert_type = /atom/movable/screen/alert/status_effect/buff/drunken_rage
	effectedstats = list(STAT_CONSTITUTION = 10, STAT_ENDURANCE = 10, STAT_SPEED = 5, STAT_PERCEPTION = 5, STAT_STRENGTH = -10, STAT_INTELLIGENCE = -10)
	duration = STATUS_EFFECT_PERMANENT
	tick_interval = 2 SECONDS
	var/sober_at = 0
	var/warned = FALSE
	var/smashed_tables = FALSE
	var/list/image/glows = list()

/atom/movable/screen/alert/status_effect/buff/drunken_rage
	name = "Drunken Rage"
	desc = span_nicegreen("The drink is fighting for me. I must not let it run out.")
	icon_state = "drunk"

/datum/status_effect/buff/drunken_rage/on_apply()
	. = ..()
	if(!.)
		return
	sober_at = world.time + ENTERPRISE_RAGE_SOBER_TIME
	ADD_TRAIT(owner, TRAIT_DODGEEXPERT, TRAIT_STATUS_EFFECT(id))
	ADD_TRAIT(owner, TRAIT_NOSEGRAB, TRAIT_STATUS_EFFECT(id))
	if(owner.mind?.martial_art)
		smashed_tables = owner.mind.martial_art.smashes_tables
		owner.mind.martial_art.smashes_tables = TRUE
	RegisterSignal(owner, COMSIG_MOB_ITEM_ATTACK, PROC_REF(on_item_attack))
	RegisterSignal(owner, COMSIG_MOB_KICK, PROC_REF(on_kick))
	owner.add_filter("drunken_rage", 2, outline_filter(2, "#c4a020"))
	owner.visible_message(span_danger("[owner] flies into a drunken rage!"), span_boldwarning(get_preferred_ui_language(owner) == "ru" ? "Хмель ударяет в голову, и кулаки чешутся сами!" : "The drink goes to my head, and my fists itch by themselves!"))
	playsound(owner, 'sound/magic/barbroar.ogg', 100, TRUE)
	owner.remove_status_effect(/datum/status_effect/buff/drunk)

/datum/status_effect/buff/drunken_rage/on_remove()
	REMOVE_TRAIT(owner, TRAIT_DODGEEXPERT, TRAIT_STATUS_EFFECT(id))
	REMOVE_TRAIT(owner, TRAIT_NOSEGRAB, TRAIT_STATUS_EFFECT(id))
	if(owner.mind?.martial_art)
		owner.mind.martial_art.smashes_tables = smashed_tables
	UnregisterSignal(owner, list(COMSIG_MOB_ITEM_ATTACK, COMSIG_MOB_KICK))
	owner.remove_filter("drunken_rage")
	clear_glows()
	return ..()

/datum/status_effect/buff/drunken_rage/tick()
	var/mob/living/carbon/brawler = owner
	if(!istype(brawler))
		return
	var/russian = get_preferred_ui_language(brawler) == "ru"
	brawler.remove_status_effect(/datum/status_effect/buff/drunk)
	if(brawler.drunkenness >= ENTERPRISE_RAGE_DRINK)
		sober_at = world.time + ENTERPRISE_RAGE_SOBER_TIME
		warned = FALSE
	else if(world.time >= sober_at)
		to_chat(brawler, span_danger(russian ? "Без выпивки меня валит с ног." : "Without a drink my legs give way."))
		brawler.Sleeping(1 MINUTES)
		brawler.remove_status_effect(type)
		return
	else if(!warned)
		warned = TRUE
		to_chat(brawler, span_boldwarning(russian ? "Хмель выветривается. Срочно нужно выпить!" : "The drink is wearing off. I need another one, now!"))
	show_glows()

/datum/status_effect/buff/drunken_rage/proc/clear_glows()
	if(owner?.client)
		owner.client.images -= glows
	glows.Cut()

/datum/status_effect/buff/drunken_rage/proc/show_glows()
	clear_glows()
	if(!owner.client)
		return
	for(var/obj/item/reagent_containers/vessel in view(ENTERPRISE_PATRON_SIGHT_RANGE, owner))
		if(!isturf(vessel.loc) || !vessel.reagents?.has_reagent(/datum/reagent/consumable/ethanol, 1, check_subtypes = TRUE))
			continue
		var/image/glow = new
		glow.appearance = vessel.appearance
		glow.loc = vessel
		glow.filters += outline_filter(1, "#ffcc00")
		glows += glow
	owner.client.images += glows

/datum/status_effect/buff/drunken_rage/proc/on_kick(mob/living/source, mob/living/target, selzone, damage_blocked)
	SIGNAL_HANDLER
	if(!isliving(target))
		return
	var/reach = rand(3, 4)
	RegisterSignal(target, COMSIG_MOVABLE_IMPACT, PROC_REF(on_landing), override = TRUE)
	target.throw_at(get_ranged_target_turf(target, get_dir(source, target), reach), reach, 3, source)
	target.visible_message(span_danger("[source] sends [target] flying with a drunken kick!"), span_userdanger("[source] kicks me so hard that I go flying!"))

/datum/status_effect/buff/drunken_rage/proc/on_landing(mob/living/thrown, atom/hit_atom, datum/thrownthing/throwingdatum)
	SIGNAL_HANDLER
	UnregisterSignal(thrown, COMSIG_MOVABLE_IMPACT)
	var/obj/structure/obstacle = hit_atom
	if(istype(obstacle) && obstacle.uses_integrity)
		obstacle.visible_message(span_danger("[thrown] crashes into [obstacle]!"))
		obstacle.take_damage(obstacle.max_integrity)
	thrown.Knockdown(rand(10 SECONDS, 15 SECONDS))

/datum/status_effect/buff/drunken_rage/proc/on_item_attack(mob/living/source, mob/living/target, obj/item/weapon)
	SIGNAL_HANDLER
	if(!isliving(target) || !istype(weapon) || istype(weapon, /obj/item/weapon))
		return
	target.Knockdown(2 SECONDS)
	target.visible_message(span_danger("[source] smashes [weapon] over [target]!"))
	if(weapon.uses_integrity)
		weapon.take_damage(weapon.max_integrity * 0.3)

/obj/structure/table/attack_hand_secondary(mob/user, list/modifiers)
	var/mob/living/carbon/human/brawler = user
	if(!istype(brawler) || !brawler.has_status_effect(/datum/status_effect/buff/drunken_rage) || !Adjacent(brawler))
		return ..()
	brawler.changeNext_move(CLICK_CD_MELEE)
	brawler.visible_message(span_danger("[brawler] flips [src] over!"))
	playsound(src, 'sound/combat/hits/onwood/woodimpact (1).ogg', 100, TRUE)
	for(var/mob/living/bystander in get_turf(src))
		if(bystander == brawler)
			continue
		bystander.Knockdown(2 SECONDS)
		bystander.apply_damage(10, BRUTE)
	anchored = FALSE
	throw_at(get_ranged_target_turf(src, get_dir(brawler, src), 2), 2, 3, brawler)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN
