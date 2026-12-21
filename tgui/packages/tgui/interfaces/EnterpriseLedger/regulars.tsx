import { ItemName } from './ItemName';
import { Avatar, Chip, Empty, Marks, Meter, type Tone } from './parts';
import type {
  Locale,
  RegularInfo,
  RegularState,
  ReviewInfo,
  ReviewsData,
} from './types';

const TRUST_MAX = 5;
const MARK_MAX = 5;

const STATE_TONES: Record<RegularState, Tone> = {
  here: 'good',
  due: 'info',
  gone: 'dim',
};

const RegularRow = (props: { locale: Locale; regular: RegularInfo }) => {
  const { locale, regular } = props;
  return (
    <div className="RmhTavern__guest">
      <Avatar name={regular.name} />
      <div className="RmhTavern__guestText">
        <div className="RmhTavern__guestName">
          {regular.name}
          <span className="RmhTavern__guestStatus">
            {locale.guestKinds[regular.kind] || regular.kind}
          </span>
          <Chip tone={STATE_TONES[regular.state]}>
            {locale.regulars.states[regular.state]}
          </Chip>
        </div>
        <div className="RmhTavern__guestDoing">
          <ItemName
            name={regular.favourite}
            translated={regular.favourite_ru}
          />{' '}
          {!regular.offered && (
            <Chip tone="warn">{locale.regulars.missing}</Chip>
          )}
        </div>
      </div>
      <div className="RmhTavern__guestSide">
        <Marks
          icon="heart"
          value={regular.trust}
          max={TRUST_MAX}
          title={locale.formatTrust(regular.trust, TRUST_MAX)}
        />
        <div className="RmhTavern__hint">
          {locale.formatVisits(regular.visits)}
        </div>
      </div>
    </div>
  );
};

export const Regulars = (props: {
  locale: Locale;
  regulars: RegularInfo[];
}) => {
  const { locale, regulars } = props;
  const sorted = [...regulars].sort(
    (a, b) => b.trust - a.trust || b.visits - a.visits,
  );
  return (
    <>
      {sorted.map((regular) => (
        <RegularRow key={regular.id} locale={locale} regular={regular} />
      ))}
    </>
  );
};

const getReviewText = (locale: Locale, review: ReviewInfo) =>
  [review.praise, review.grudge]
    .map((cause) => {
      const lines = cause ? locale.reviews.lines[cause] : undefined;
      return lines?.[review.id % lines.length];
    })
    .filter(Boolean)
    .join(' ');

export const Reviews = (props: { locale: Locale; reviews: ReviewsData }) => {
  const { locale, reviews } = props;
  if (!reviews.entries.length) {
    return <Empty icon="feather-pointed">{locale.reviews.none}</Empty>;
  }
  return (
    <>
      {reviews.rating !== null && (
        <div className="RmhTavern__renown">
          {locale.formatRating(reviews.rating)}
          <Meter value={reviews.rating} max={MARK_MAX} tone="gold" />
        </div>
      )}
      {reviews.entries.map((review) => (
        <div key={review.id} className="RmhTavern__event">
          <span className="RmhTavern__eventTime">{review.time}</span>
          <div className="RmhTavern__eventText">
            <div className="RmhTavern__guestName">
              {review.name}
              <span className="RmhTavern__guestStatus">
                {locale.guestKinds[review.kind] || review.kind}
              </span>
              <Marks value={review.mark} max={MARK_MAX} />
            </div>
            <div className="RmhTavern__guestDoing">
              {getReviewText(locale, review)}
            </div>
          </div>
        </div>
      ))}
    </>
  );
};
