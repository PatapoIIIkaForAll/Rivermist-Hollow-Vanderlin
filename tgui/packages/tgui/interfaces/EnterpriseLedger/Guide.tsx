import { type RefObject, useLayoutEffect, useRef, useState } from 'react';
import { Button } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import type { Feature, GuideStep, Locale } from './types';

const CARD_WIDTH = 300;
const CARD_GAP = 12;
const EDGE = 8;

type Rect = { top: number; left: number; width: number; height: number };
type Size = { width: number; height: number };
type Mark = GuideStep & { rect: Rect };

const clamp = (value: number, min: number, max: number) =>
  Math.min(Math.max(value, min), Math.max(min, max));

export const getKnownSteps = (
  steps: GuideStep[] | undefined,
  features: Feature[],
) =>
  (steps || []).filter(
    ({ since, until }) =>
      (!since || features.includes(since)) &&
      (!until || !features.includes(until)),
  );

const placeCard = (rect: Rect, root: Size, height: number) => {
  const top = clamp(rect.top, EDGE, root.height - height - EDGE);
  const right = rect.left + rect.width + CARD_GAP;
  if (right + CARD_WIDTH + EDGE <= root.width) {
    return { left: right, top };
  }
  const before = rect.left - CARD_GAP - CARD_WIDTH;
  if (before >= EDGE) {
    return { left: before, top };
  }
  const left = clamp(rect.left, EDGE, root.width - CARD_WIDTH - EDGE);
  const below = rect.top + rect.height + CARD_GAP;
  if (below + height + EDGE <= root.height) {
    return { left, top: below };
  }
  return { left, top: Math.max(rect.top - CARD_GAP - height, EDGE) };
};

const getVisibleRect = (element: Element, root: Element): Rect => {
  const base = root.getBoundingClientRect();
  let { top, left, right, bottom } = element.getBoundingClientRect();
  let parent = element.parentElement;
  while (parent && parent !== root) {
    if (getComputedStyle(parent).overflow !== 'visible') {
      const edge = parent.getBoundingClientRect();
      top = Math.max(top, edge.top);
      left = Math.max(left, edge.left);
      right = Math.min(right, edge.right);
      bottom = Math.min(bottom, edge.bottom);
    }
    parent = parent.parentElement;
  }
  return {
    top: top - base.top,
    left: left - base.left,
    width: right - left,
    height: bottom - top,
  };
};

const findTargets = (root: Element, steps: GuideStep[]) =>
  steps.flatMap((step) => {
    const element = root.querySelector(step.target);
    return element?.getClientRects().length ? [{ step, element }] : [];
  });

const useMarks = (
  rootRef: RefObject<HTMLDivElement | null>,
  steps: GuideStep[],
  active: number,
) => {
  const [marks, setMarks] = useState<Mark[]>([]);
  const [size, setSize] = useState<Size>({ width: 0, height: 0 });

  useLayoutEffect(() => {
    const root = rootRef.current;
    if (!root) {
      return;
    }
    const measure = () => {
      setSize({ width: root.clientWidth, height: root.clientHeight });
      setMarks(
        findTargets(root, steps).map(({ step, element }) => ({
          ...step,
          rect: getVisibleRect(element, root),
        })),
      );
    };
    findTargets(root, steps)[active]?.element.scrollIntoView({
      block: 'nearest',
    });
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(root);
    for (const { element } of findTargets(root, steps)) {
      observer.observe(element);
    }
    root.addEventListener('scroll', measure, true);
    return () => {
      observer.disconnect();
      root.removeEventListener('scroll', measure, true);
    };
  }, [rootRef, steps, active]);

  return { marks, size };
};

export const Guide = (props: {
  locale: Locale;
  steps: GuideStep[];
  rootRef: RefObject<HTMLDivElement | null>;
  onClose: () => void;
}) => {
  const { locale, steps, rootRef, onClose } = props;
  const [chosen, setChosen] = useState(0);
  const [height, setHeight] = useState(0);
  const cardRef = useRef<HTMLDivElement>(null);
  const { marks, size } = useMarks(rootRef, steps, chosen);
  const active = Math.min(chosen, marks.length - 1);
  const mark = marks[active];
  const text = locale.guide;

  useLayoutEffect(() => {
    setHeight(cardRef.current?.offsetHeight || 0);
  }, [mark?.target]);

  if (!mark) {
    return null;
  }

  const last = active === marks.length - 1;
  return (
    <div className="RmhTavern__guide">
      <div className="RmhTavern__guideShade" onClick={onClose} />
      {marks.map(
        (entry, index) =>
          entry.rect.height > 0 && (
            <div
              key={entry.target}
              className={classes([
                'RmhTavern__guideFrame',
                index === active && 'RmhTavern__guideFrame--active',
              ])}
              style={entry.rect}
            >
              <button
                type="button"
                className="RmhTavern__guideMark"
                onClick={() => setChosen(index)}
              >
                {index + 1}
              </button>
            </div>
          ),
      )}
      <div
        ref={cardRef}
        className="RmhTavern__guideCard"
        style={{ width: CARD_WIDTH, ...placeCard(mark.rect, size, height) }}
      >
        <h3>{mark.title}</h3>
        <p>{mark.text}</p>
        <div className="RmhTavern__guideActs">
          <Button disabled={!active} onClick={() => setChosen(active - 1)}>
            {text.back}
          </Button>
          <span>
            {active + 1} / {marks.length}
          </span>
          <Button onClick={last ? onClose : () => setChosen(active + 1)}>
            {last ? text.done : text.next}
          </Button>
        </div>
      </div>
    </div>
  );
};
