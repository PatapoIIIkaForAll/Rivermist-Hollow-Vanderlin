/datum/enterprise
	var/list/reviews = list()
	var/list/review_marks = list()
	var/review_seq = 0

/datum/enterprise/proc/get_rating()
	if(length(review_marks) < ENTERPRISE_REVIEW_MARKS_MIN || !has_feature(ENTERPRISE_FEATURE_MOOD))
		return null
	var/total = 0
	for(var/mark in review_marks)
		total += mark
	return round(total / length(review_marks), 0.1)

/datum/enterprise/proc/get_rating_bonus()
	var/rating = get_rating()
	return isnull(rating) ? 0 : (rating - ENTERPRISE_REVIEW_MARK_FAIR) / ENTERPRISE_REVIEW_WEIGHT

/datum/enterprise/proc/add_review(mob/living/simple_animal/enterprise_patron/guest)
	var/mark = guest.guest_mood - ENTERPRISE_MOOD_AGGRESSIVE + 1
	review_marks.Insert(1, mark)
	if(length(review_marks) > ENTERPRISE_REVIEW_MARKS_MAX)
		review_marks.Cut(ENTERPRISE_REVIEW_MARKS_MAX + 1)
	reviews.Insert(1, list(list(
		"id" = ++review_seq,
		"name" = guest.real_name,
		"kind" = guest.guest_kind,
		"regular" = !!guest.regular,
		"mark" = mark,
		"praise" = guest.praise,
		"grudge" = guest.grudge,
		"time" = station_time_timestamp("hh:mm"),
	)))
	if(length(reviews) > ENTERPRISE_REVIEWS_MAX)
		reviews.Cut(ENTERPRISE_REVIEWS_MAX + 1)

/datum/enterprise/proc/get_reviews_data()
	if(!has_feature(ENTERPRISE_FEATURE_MOOD))
		return null
	return list(
		"rating" = get_rating(),
		"entries" = reviews,
	)

/mob/living/simple_animal/enterprise_patron
	var/praise
	var/grudge

/mob/living/simple_animal/enterprise_patron/proc/note_feeling(amount, cause)
	mood_cause = cause
	if(amount > 0)
		praise = cause
	else
		grudge = cause

/mob/living/simple_animal/enterprise_patron/proc/leave_review()
	if(has_mood() && (praise || grudge))
		enterprise.add_review(src)
