/datum/action/cooldown/spell/mask
	name = "Mask Miracle"
	desc = "A shadowed favour of Mask."
	button_icon = 'modular_rmh/icons/mob/actions/maskmiracles.dmi'
	spell_type = SPELL_MANA
	charge_required = FALSE
	click_to_activate = TRUE
	self_cast_possible = FALSE
	invocation_type = INVOCATION_SHOUT
	var/invocation_ru

/datum/action/cooldown/spell/mask/invocation(mob/living/invoker)
	invocation = (get_preferred_ui_language(invoker) == "ru" && invocation_ru) ? invocation_ru : initial(invocation)
	. = ..()

/datum/action/cooldown/spell/mask/amnnite
	name = "Amnnite"
	desc = "Invest amns from your pockets into one strike against an adjacent foe. The more you invest, the harder it hits."
	button_icon_state = "amnnite"
	invocation = "Gold strikes true! Mask, take thy share!"
	invocation_ru = "Золото бьёт без промаха! Маск, забери свою долю!"
	cast_range = 1
	cooldown_time = 25 SECONDS
	spell_cost = 10

/datum/action/cooldown/spell/mask/amnnite/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/amnnite/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	var/wealth = get_mammons_in_atom(caster)
	if(wealth < 10)
		to_chat(caster, span_warning("I lack the amns to invest in this strike."))
		return FALSE
	var/invested = remove_mammons_from_atom(caster, min(wealth, 100))
	cast_on.adjustBruteLoss(round(invested / 2))
	caster.visible_message(span_danger("[caster] strikes [cast_on] with a purse of gilded weight!"), span_notice("I invest [invested] amns into my strike."))
	return TRUE

/datum/action/cooldown/spell/mask/transact
	name = "Transact"
	desc = "Burn the value of the item in your hand into healing for an adjacent ally. The item is lost."
	button_icon_state = "transact"
	invocation = "Value burns into mending! Mask, I accept this exchange!"
	invocation_ru = "Ценность сгорает в исцеление! Маск, я принимаю сделку!"
	cast_range = 1
	cooldown_time = 45 SECONDS
	spell_cost = 15

/datum/action/cooldown/spell/mask/transact/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on)

/datum/action/cooldown/spell/mask/transact/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	var/obj/item/held = caster.get_active_held_item()
	if(!held)
		to_chat(caster, span_info("I need something of value to make a transaction."))
		return FALSE
	var/value = held.get_real_price()
	if(value < 10)
		to_chat(caster, span_info("This has no value worth transacting."))
		return FALSE
	if(length(held.contents))
		to_chat(caster, span_warning("I should empty it first."))
		return FALSE
	cast_on.adjustBruteLoss(-round(value / 2))
	caster.visible_message(span_notice("[held] burns away in gilded flames, and [cast_on] is bathed in its worth."))
	qdel(held)
	return TRUE

/datum/action/cooldown/spell/mask/barter
	name = "Barter"
	desc = "Offer an adjacent item to Mask. He keeps a cut and pays the rest back in amns."
	button_icon_state = "barter"
	invocation = "Mask, take this offering and name its worth!"
	invocation_ru = "Маск, прими дар и назови его цену!"
	cast_range = 1
	cooldown_time = 15 SECONDS
	spell_cost = 10

/datum/action/cooldown/spell/mask/barter/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isitem(cast_on)

/datum/action/cooldown/spell/mask/barter/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || !isitem(cast_on))
		return FALSE
	var/obj/item/offering = cast_on
	var/payout = round(offering.get_real_price() * 0.6)
	if(payout < 1)
		to_chat(caster, span_warning("Mask has no use for this worthless thing."))
		return FALSE
	if(length(offering.contents))
		to_chat(caster, span_warning("I should empty it first."))
		return FALSE
	to_chat(caster, span_notice("Mask takes [offering] and names its worth: [payout] amns."))
	add_mammons_to_atom(caster, payout)
	qdel(offering)
	return TRUE

/datum/action/cooldown/spell/mask/equalize
	name = "Equalize"
	desc = "Force equality upon an adjacent foe. For three minutes you borrow their strength and speed, and they lose the same."
	button_icon_state = "equalize"
	invocation = "Your strength is mine now, Mask. We are even!"
	invocation_ru = "Твоя сила теперь моя, Маск. Мы квиты!"
	cast_range = 1
	cooldown_time = 6 MINUTES
	spell_cost = 40

/datum/action/cooldown/spell/mask/equalize/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isliving(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/equalize/cast(mob/living/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	cast_on.apply_status_effect(/datum/status_effect/debuff/mask_equalized)
	caster.apply_status_effect(/datum/status_effect/buff/mask_equalized)
	caster.visible_message(span_warning("[caster] forces equality upon [cast_on]!"))
	return TRUE

/datum/status_effect/buff/mask_equalized
	id = "mask_equalized_buff"
	alert_type = null
	duration = 3 MINUTES
	effectedstats = list(STAT_STRENGTH = 2, STAT_SPEED = 2)

/datum/status_effect/debuff/mask_equalized
	id = "mask_equalized_debuff"
	alert_type = null
	duration = 3 MINUTES
	effectedstats = list(STAT_STRENGTH = -2, STAT_SPEED = -2)

/datum/action/cooldown/spell/mask/anastasis
	name = "Rekindled Exchange"
	desc = "Pay 50 amns to call an adjacent dead soul back, returned with only a fraction of its strength."
	button_icon_state = "revival"
	invocation = "Mask, buy this soul back from the dark!"
	invocation_ru = "Маск, выкупи эту душу из тьмы!"
	cast_range = 1
	cooldown_time = 2 MINUTES
	spell_cost = 60

/datum/action/cooldown/spell/mask/anastasis/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return ishuman(cast_on)

/datum/action/cooldown/spell/mask/anastasis/cast(mob/living/carbon/human/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster) || cast_on.stat != DEAD)
		return FALSE
	if(get_mammons_in_atom(caster) < 50)
		to_chat(caster, span_warning("I lack the 50 amns this exchange costs."))
		return FALSE
	if(cast_on.client && tgui_alert(cast_on, "Mask offers to return you for 50 amns. Return?", "Rekindled Exchange", list("Return", "Stay dead"), timeout = 15 SECONDS) != "Return")
		return FALSE
	remove_mammons_from_atom(caster, 50)
	cast_on.revive(full_heal_flags = NONE, force_grab_ghost = TRUE)
	caster.visible_message(span_notice("[caster] exchanges amns for the life of [cast_on]."))
	return TRUE

/datum/action/cooldown/spell/mask/churn
	name = "Churn Wealthy"
	desc = "Burn a human within three tiles by the weight of their greed. The more amns they carry, the worse the burning."
	button_icon_state = "churnwealthy"
	invocation = "Your greed weighs you down! Mask judges!"
	invocation_ru = "Твоя алчность тянет тебя вниз! Маск судит!"
	cast_range = 3
	cooldown_time = 10 MINUTES
	spell_cost = 60

/datum/action/cooldown/spell/mask/churn/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return ishuman(cast_on) && cast_on != owner

/datum/action/cooldown/spell/mask/churn/cast(mob/living/carbon/human/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	var/wealth = get_mammons_in_atom(cast_on)
	if(wealth <= 10)
		to_chat(caster, span_info("[cast_on] has no wealth to hold against them."))
		return FALSE
	cast_on.adjustFireLoss(clamp(round(wealth / 2), 10, 150))
	caster.visible_message(span_danger("[cast_on] is burned by the weight of their greed!"))
	to_chat(cast_on, span_userdanger("The weight of my wealth burns at my soul!"))
	return TRUE

/datum/action/cooldown/spell/mask/raze
	name = "Raze"
	desc = "Exhale a cone of stolen fire in the direction you face, scorching everyone within three tiles in front of you."
	button_icon_state = "breath"
	invocation = "Stolen fire, burn them all! Mask, let it rise!"
	invocation_ru = "Краденый огонь, сожги их всех! Маск, пусть он вырвется!"
	click_to_activate = FALSE
	cooldown_time = 2 MINUTES
	spell_cost = 30

/datum/action/cooldown/spell/mask/raze/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	caster.visible_message(span_danger("[caster] sharply exhales, breathing out a cloud of stolen fire!"))
	for(var/mob/living/victim in oview(3, caster))
		if(!(get_dir(caster, victim) & caster.dir))
			continue
		victim.adjustFireLoss(25)
		to_chat(victim, span_userdanger("I am scorched by stolen fire!"))
	return TRUE

/datum/action/cooldown/spell/mending
	name = "Mending"
	desc = "Mend an item in reach or the armor worn by a living target. The repair scales with your Intelligence."
	button_icon_state = "mending"
	var/invocation_ru
	invocation = "Reficio!"
	invocation_ru = "Почини!"
	invocation_type = INVOCATION_SHOUT
	spell_type = SPELL_STAMINA
	spell_cost = 10
	cast_range = 1
	cooldown_time = 20 SECONDS
	charge_required = FALSE
	click_to_activate = TRUE
	self_cast_possible = TRUE

/datum/action/cooldown/spell/mending/invocation(mob/living/invoker)
	invocation = (get_preferred_ui_language(invoker) == "ru" && invocation_ru) ? invocation_ru : initial(invocation)
	. = ..()

/datum/action/cooldown/spell/mending/is_valid_target(atom/cast_on)
	. = ..()
	if(!.)
		return FALSE
	return isitem(cast_on) || isliving(cast_on)

/datum/action/cooldown/spell/mending/proc/mendable(obj/item/I)
	return I.anvilrepair || I.sewrepair

/datum/action/cooldown/spell/mending/proc/needs_mending(obj/item/I)
	return I.uses_integrity && I.get_integrity() < I.max_integrity

/datum/action/cooldown/spell/mending/cast(atom/cast_on)
	. = ..()
	var/mob/living/carbon/human/caster = owner
	if(!istype(caster))
		return FALSE
	var/list/targets = list()
	if(isitem(cast_on))
		var/obj/item/I = cast_on
		if(!mendable(I))
			to_chat(caster, span_warning("Not even magic can mend this item!"))
			return FALSE
		if(!needs_mending(I))
			to_chat(caster, span_info("[I] appears to be in perfect condition."))
			return FALSE
		targets += I
	else
		var/mob/living/wearer = cast_on
		for(var/obj/item/worn as anything in wearer.get_equipped_items())
			if(mendable(worn) && needs_mending(worn))
				targets += worn
		if(!length(targets))
			to_chat(caster, span_info("[wearer] wears nothing that magic can mend."))
			return FALSE
	caster.visible_message(span_notice("[caster] begins to concentrate on [cast_on]..."), span_notice("I begin to concentrate on [cast_on]..."))
	if(!do_after(caster, 4 SECONDS, cast_on))
		to_chat(caster, span_warning("My concentration breaks!"))
		return FALSE
	var/bonus = clamp(caster.STAINT * 0.01, 0.01, 0.9)
	for(var/obj/item/I as anything in targets)
		if(QDELETED(I))
			continue
		I.repair_damage(I.max_integrity * (0.2 + bonus))
	caster.visible_message(span_info("[cast_on] glows in a faint mending light."))
	playsound(cast_on, 'sound/magic/mending.ogg', 35, TRUE, -2)
	return TRUE

/obj/item/book/mask_litany
	name = "litany of miracles"
	desc = "A litany of the Mask's miracles. Read it to learn what each miracle does."
	icon_state = "basic_book_1"
	unique = TRUE
	override_find_book = TRUE

/obj/item/book/mask_litany/read(mob/user)
	if(!open)
		to_chat(user, span_info("Open me first."))
		return FALSE
	if(!user.client || !user.hud_used)
		return
	if(!user.hud_used.reads)
		return
	if(!user.can_read(src))
		user.adjust_experience(/datum/attribute/skill/misc/reading, 4, FALSE)
		return
	if(!in_range(user, src) && !isobserver(user))
		return span_warning("You're too far away to read it.")
	var/language = get_preferred_ui_language(user)
	send_miracle_icons(user)
	user << browse("<!DOCTYPE html><html lang='[language]'><meta charset='UTF-8'><head><style type='text/css'>[litany_style()]</style></head><body>[litany_body(language)]</body></html>", "window=reading;size=1000x700;can_close=1;can_minimize=1;can_maximize=1;can_resize=1;titlebar=1")
	onclose(user, "reading", src)
	SEND_SIGNAL(user, COMSIG_BOOK_READ)

/obj/item/book/mask_litany/proc/send_miracle_icons(mob/user)
	var/list/sprites = list(
		"mask_amnnite.png" = /datum/action/cooldown/spell/mask/amnnite,
		"mask_transact.png" = /datum/action/cooldown/spell/mask/transact,
		"mask_barter.png" = /datum/action/cooldown/spell/mask/barter,
		"mask_equalize.png" = /datum/action/cooldown/spell/mask/equalize,
		"mask_anastasis.png" = /datum/action/cooldown/spell/mask/anastasis,
		"mask_churn.png" = /datum/action/cooldown/spell/mask/churn,
		"mask_raze.png" = /datum/action/cooldown/spell/mask/raze,
		"mask_mending.png" = /datum/action/cooldown/spell/mending,
	)
	for(var/sprite_name in sprites)
		var/datum/action/cooldown/spell/spell_type = sprites[sprite_name]
		user << browse_rsc(icon(initial(spell_type.button_icon), initial(spell_type.button_icon_state)), sprite_name)

/obj/item/book/mask_litany/proc/litany_style()
	return file2text('modular_rmh/html/mask_litany.css')

/obj/item/book/mask_litany/proc/litany_body(language)
	if(language == "ru")
		return {"<article class='mask-book'>
<header class='mask-chapter-header'>
<span class='mask-sigil'>❖ Повелитель Теней ❖</span>
<h1 class='mask-chapter-title'>Литания о чудесах</h1>
<p class='mask-subtitle'>Слова, которые Маск слышит из тени</p>
</header>
<section class='mask-prose'>
<p><span class='mask-dropcap'>Ч</span>удо не просит молитвы, только крика и готовности платить. Ниже восемь чудес: удар, сделка или тень. Читай внимательно, прежде чем кричать.</p>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_amnnite.png'>Амнните</h2>
<p>Вложи амны из карманов в один удар по соседнему врагу. Чем больше вложишь, тем сильнее удар.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_transact.png'>Сделка</h2>
<p>Сожги стоимость предмета в руке и преврати её в исцеление соседнего союзника. Предмет будет утрачен.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_barter.png'>Бартер</h2>
<p>Отдай соседний предмет в дар и получи амны обратно за вычетом доли.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_equalize.png'>Уравнивание</h2>
<p>Уравняй себя с соседним врагом. На три минуты ты берёшь его силу и скорость, а он теряет столько же.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_anastasis.png'>Возожжённый обмен</h2>
<p>Заплати 50 амнов, чтобы вернуть к жизни мёртвую душу рядом, но лишь с долей её прежних сил.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_churn.png'>Жгучая алчность</h2>
<p>Сожги человека в трёх клетках весом его жадности. Чем больше амнов при нём, тем сильнее ожог.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_raze.png'>Испепеление</h2>
<p>Выдохни конус краденого огня в направлении взгляда. Всё в трёх клетках впереди получает ожоги.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_mending.png'>Починка</h2>
<p>Почини предмет в досягаемости или броню живой цели. Сила починки растёт с интеллектом.</p>
</section>
</section>
<blockquote class='mask-quote'>
«Золото бьёт без промаха и никогда не спрашивает, чей был карман.»
<cite>— Изречение Ночного Хода</cite>
</blockquote>
<details class='mask-secret'>
<summary>Скрытая приписка на полях (нажмите, чтобы открыть)</summary>
<p>Кто дочитал до этой строки, тот знает: Маск не дарит даром. Амны возвращаются в карман тогда, когда их уже не ждёшь.</p>
</details>
<footer class='mask-footer'>
<span class='mask-footer-left'>Догмат Тени</span>
<div class='mask-clear'></div>
</footer>
<a href='byond://?src=[REF(src)];close=1' class='mask-close'>Закрыть</a>
</article>"}
	return {"<article class='mask-book'>
<header class='mask-chapter-header'>
<span class='mask-sigil'>❖ Lord of Shadows ❖</span>
<h1 class='mask-chapter-title'>Litany of Miracles</h1>
<p class='mask-subtitle'>Words the Mask hears from the shadows</p>
</header>
<section class='mask-prose'>
<p><span class='mask-dropcap'>S</span>hadows ask no prayer, only a shout and a willingness to pay. Below are eight miracles: a strike, a deal or a shadow. Read carefully before you shout.</p>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_amnnite.png'>Amnnite</h2>
<p>Invest amns from your pockets into one strike against an adjacent foe. The more you invest, the harder it hits.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_transact.png'>Transact</h2>
<p>Burn the value of the item in your hand into healing for an adjacent ally. The item is lost.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_barter.png'>Barter</h2>
<p>Offer an adjacent item to Mask. He keeps a cut and pays the rest back in amns.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_equalize.png'>Equalize</h2>
<p>Force equality upon an adjacent foe. For three minutes you borrow their strength and speed, and they lose the same.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_anastasis.png'>Rekindled Exchange</h2>
<p>Pay 50 amns to call an adjacent dead soul back, returned with only a fraction of its strength.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_churn.png'>Churn Wealthy</h2>
<p>Burn a human within three tiles by the weight of their greed. The more amns they carry, the worse the burning.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_raze.png'>Raze</h2>
<p>Exhale a cone of stolen fire in the direction you face, scorching everyone within three tiles in front of you.</p>
</section>
<section class='mask-miracle'>
<h2><img class='mask-icon' src='mask_mending.png'>Mending</h2>
<p>Mend an item in reach or the armor worn by a living target. The repair scales with your Intelligence.</p>
</section>
</section>
<blockquote class='mask-quote'>
«Gold strikes true, and never asks whose pocket it came from.»
<cite>— Saying of the Night Walk</cite>
</blockquote>
<details class='mask-secret'>
<summary>Hidden note in the margin (click to open)</summary>
<p>Whoever reads this far knows: the Mask gives nothing for free. Amns return to your pocket when you no longer expect them.</p>
</details>
<footer class='mask-footer'>
<span class='mask-footer-left'>Dogma of Shadows</span>
<div class='mask-clear'></div>
</footer>
<a href='byond://?src=[REF(src)];close=1' class='mask-close'>Close</a>
</article>"}
