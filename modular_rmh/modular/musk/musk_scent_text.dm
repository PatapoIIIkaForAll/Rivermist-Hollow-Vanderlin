/proc/musk_quality_text(mob/living/reader, datum/component/musk/musk)
	switch(musk?.get_scent_for(reader))
		if(MUSK_SCENT_FOUL)
			return musk_localized(reader, "It is rank enough to sting the eyes, and my thoughts turn muddy with it.", "Он так резок, что щиплет глаза, и мысли от него мутнеют.")
		if(MUSK_SCENT_PLEASANT)
			if(musk.scent_quality == MUSK_SCENT_FOUL)
				return musk_localized(reader, "Others would wrinkle their noses. To me nothing has ever smelled sweeter.", "Другие поморщились бы. Для меня нет запаха слаще.")
			return musk_localized(reader, "It is sweet to breathe, and every breath leaves me lighter.", "Дышать им сладко, и с каждым вдохом становится легче на душе.")
	return null

/proc/musk_notice_text(mob/reader, quality, level)
	var/heavy = level >= MUSK_HEAVY_LEVEL
	switch(quality)
		if(MUSK_SCENT_FOUL)
			if(heavy)
				return musk_localized(reader, "A heavy reek of sweat hits my nose. It stinks.", "В нос бьёт тяжёлый, вонючий запах пота.")
			return musk_localized(reader, "A stinking, sour smell of sweat reaches my nose.", "До меня доносится вонючий, кислый запах пота.")
		if(MUSK_SCENT_PLEASANT)
			if(heavy)
				return musk_localized(reader, "A heavy smell of sweat hangs in the air, rich and oddly pleasant.", "В воздухе висит тяжёлый запах пота, густой и неожиданно приятный.")
			return musk_localized(reader, "I catch a smell of sweat nearby, and it is not unpleasant at all.", "Я улавливаю рядом запах пота, и он совсем не противен.")
	if(heavy)
		return musk_localized(reader, "A heavy smell of sweat hangs in the air.", "В воздухе висит тяжёлый запах пота.")
	return musk_localized(reader, "I catch a plain smell of sweat nearby.", "Я улавливаю рядом обычный запах пота.")

/proc/musk_air_text(mob/reader, level)
	var/static/list/english = list("fresh sweat", "warm sweat and musk", "heavy musk", "rank, heady musk")
	var/static/list/russian = list("свежего пота", "тёплого пота и мускуса", "тяжёлого мускуса", "резкого, дурманящего мускуса")
	var/index = clamp(level, 1, MUSK_LEVEL_MAX)
	return musk_localized(reader, "The odour of [english[index]] fills the air.", "В воздухе стоит запах [russian[index]].")

/proc/musk_notes_text(mob/reader, notes)
	if(!notes)
		return null
	return musk_localized(reader, "There are notes of [notes] in it.", "В нём угадываются нотки: [notes].")

/proc/musk_hiding_text(mob/reader, hiding, hidden)
	if(!hiding)
		return musk_localized(reader, "I stop minding my clothes. Let my scent go where it will.", "Я больше не слежу за одеждой. Пусть мой запах идёт куда хочет.")
	if(hidden)
		return musk_localized(reader, "I draw my clothes close, and my scent stays beneath them.", "Я плотнее запахиваю одежду, и мой запах остаётся под ней.")
	return musk_localized(reader, "I mean to keep my scent under my clothes, but too much of me is bare for that.", "Я хочу удержать запах под одеждой, но слишком многое осталось неприкрытым.")

/proc/musk_hidden_alert_text(mob/reader)
	return musk_localized(reader, "My clothes keep it close to my skin.", "Одежда не выпускает его наружу.")

/proc/musk_smear_text(mob/reader)
	return musk_localized(reader, "A damp sole drags over my lips and nose, and its musk stays behind.", "Влажная ступня проходится по губам и носу, и её мускус остаётся на мне.")

/proc/musk_smear_washed_text(mob/reader)
	return musk_localized(reader, "The smell of somebody's feet washes off my face.", "Запах чужих ног смывается с моего лица.")

/proc/musk_smear_alert_text(mob/reader)
	return musk_localized(reader, "Somebody's sweat is smeared over my face, and I breathe it in with every breath. A wash would take it away.", "Моё лицо вымазано чужим потом, и я дышу им с каждым вдохом. Его унесёт вода.")

/proc/musk_toes_text(mob/reader)
	return musk_localized(reader, "Toes slide over my tongue, warm and salty, and the musk between them fills my mouth.", "Пальцы ног скользят по языку, тёплые и солёные, и мускус между ними заполняет рот.")
