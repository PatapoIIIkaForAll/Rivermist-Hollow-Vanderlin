import {
  type ReactNode,
  type PointerEvent as ReactPointerEvent,
  useEffect,
  useMemo,
  useRef,
  useState,
} from 'react';
import { Button } from 'tgui-core/components';
import { classes } from 'tgui-core/react';

import {
  type Box,
  clamp,
  drawPlan,
  getRoomAt,
  getRoomShapes,
  type Size,
  TILE,
  type View,
} from './plan';
import type { FloorPlanData, RoomInfo } from './types';
import { useIconRefs } from './useIconRefs';

const DRAG_THRESHOLD = 4;
const ZOOM_STEP = 1.25;
const ZOOM_MAX = 4;
const FIT_MAX = 2;
const FIT_SHARE = 0.97;
const KEPT_IN_SIGHT = 90;
const LABEL_MIN_WIDTH = 58;
const MENU_WIDTH = 232;
const MENU_HEIGHT = 196;
const MENU_GAP = 10;
const EDGE = 8;

export type PlanMark = {
  group: number;
  text: string;
  bad: boolean;
  taken: boolean;
};

type Drag = { x: number; y: number; view: View; moved: boolean };

const getFitView = (size: Size, plan: FloorPlanData): View => {
  const width = plan.width * TILE;
  const height = plan.height * TILE;
  const scale = Math.min(
    (size.width * FIT_SHARE) / width,
    (size.height * FIT_SHARE) / height,
    FIT_MAX,
  );
  return {
    scale,
    x: Math.round((size.width - width * scale) / 2),
    y: Math.round((size.height - height * scale) / 2),
  };
};

const keepInSight = (view: View, size: Size, plan: FloorPlanData): View => ({
  scale: view.scale,
  x: Math.round(
    clamp(
      view.x,
      KEPT_IN_SIGHT - plan.width * TILE * view.scale,
      size.width - KEPT_IN_SIGHT,
    ),
  ),
  y: Math.round(
    clamp(
      view.y,
      KEPT_IN_SIGHT - plan.height * TILE * view.scale,
      size.height - KEPT_IN_SIGHT,
    ),
  ),
});

const toScreen = (box: Box, view: View): Box => ({
  left: box.left * TILE * view.scale + view.x,
  top: box.top * TILE * view.scale + view.y,
  right: box.right * TILE * view.scale + view.x,
  bottom: box.bottom * TILE * view.scale + view.y,
});

const placeMenu = (box: Box, size: Size) => {
  const top = clamp(box.top, EDGE, size.height - MENU_HEIGHT - EDGE);
  if (box.right + MENU_GAP + MENU_WIDTH + EDGE <= size.width) {
    return { left: Math.max(box.right + MENU_GAP, EDGE), top };
  }
  const left = box.left - MENU_GAP - MENU_WIDTH;
  if (left >= EDGE) {
    return { left: Math.min(left, size.width - MENU_WIDTH - EDGE), top };
  }
  return {
    left: clamp(
      (box.left + box.right - MENU_WIDTH) / 2,
      EDGE,
      size.width - MENU_WIDTH - EDGE,
    ),
    top: clamp(box.bottom + MENU_GAP, EDGE, size.height - MENU_HEIGHT - EDGE),
  };
};

const useSize = () => {
  const ref = useRef<HTMLDivElement>(null);
  const [size, setSize] = useState<Size | null>(null);

  useEffect(() => {
    const element = ref.current;
    if (!element) {
      return;
    }
    const measure = () =>
      setSize({ width: element.offsetWidth, height: element.offsetHeight });
    measure();
    const observer = new ResizeObserver(measure);
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  return { ref, size };
};

const PlanCanvas = (props: { plan: FloorPlanData }) => {
  const { plan } = props;
  const ref = useRef<HTMLCanvasElement>(null);
  const ready = useIconRefs();

  useEffect(() => {
    if (ref.current && ready) {
      return drawPlan(ref.current, plan);
    }
  }, [plan, ready]);

  return (
    <canvas ref={ref} width={plan.width * TILE} height={plan.height * TILE} />
  );
};

type FloorPlanProps = {
  plan: FloorPlanData;
  rooms: RoomInfo[];
  marks: PlanMark[];
  hovered: number | null;
  picked: number | null;
  fitLabel: string;
  onHover: (group: number | null) => void;
  onPick: (group: number | null) => void;
  children?: ReactNode;
};

export const FloorPlan = (props: FloorPlanProps) => {
  const {
    plan,
    rooms,
    marks,
    hovered,
    picked,
    fitLabel,
    onHover,
    onPick,
    children,
  } = props;
  const { ref, size } = useSize();
  const [chosenView, setChosenView] = useState<View | null>(null);
  const [dragging, setDragging] = useState(false);
  const [anchor, setAnchor] = useState<number | null>(null);
  const drag = useRef<Drag | null>(null);
  const shapes = useMemo(() => getRoomShapes(plan, rooms), [plan, rooms]);
  const view = size && (chosenView || getFitView(size, plan));

  const getPoint = (event: { clientX: number; clientY: number }) => {
    const element = ref.current;
    if (!element) {
      return { x: 0, y: 0 };
    }
    const rect = element.getBoundingClientRect();
    const ratio = rect.width ? element.offsetWidth / rect.width : 1;
    return {
      x: (event.clientX - rect.left) * ratio,
      y: (event.clientY - rect.top) * ratio,
    };
  };

  const zoom = (factor: number, point?: { x: number; y: number }) => {
    if (!size || !view) {
      return;
    }
    const least = getFitView(size, plan).scale * 0.75;
    const scale = clamp(view.scale * factor, least, ZOOM_MAX);
    const centre = point || { x: size.width / 2, y: size.height / 2 };
    const ratio = scale / view.scale;
    setChosenView(
      keepInSight(
        {
          scale,
          x: centre.x - (centre.x - view.x) * ratio,
          y: centre.y - (centre.y - view.y) * ratio,
        },
        size,
        plan,
      ),
    );
  };

  const findRoom = (event: ReactPointerEvent) => {
    if (!view) {
      return null;
    }
    const point = getPoint(event);
    return getRoomAt(
      plan,
      rooms,
      Math.floor((point.x - view.x) / (TILE * view.scale)),
      Math.floor((point.y - view.y) / (TILE * view.scale)),
    );
  };

  const onPointerDown = (event: ReactPointerEvent<HTMLDivElement>) => {
    if (event.button !== 0 || !view) {
      return;
    }
    const point = getPoint(event);
    drag.current = { ...point, view, moved: false };
    event.currentTarget.setPointerCapture(event.pointerId);
  };

  const onPointerMove = (event: ReactPointerEvent<HTMLDivElement>) => {
    const held = drag.current;
    if (!held || !size) {
      onHover(findRoom(event)?.group ?? null);
      return;
    }
    const point = getPoint(event);
    const x = point.x - held.x;
    const y = point.y - held.y;
    if (!held.moved && Math.hypot(x, y) < DRAG_THRESHOLD) {
      return;
    }
    if (!held.moved) {
      held.moved = true;
      setDragging(true);
      onHover(null);
    }
    setChosenView(
      keepInSight(
        { scale: held.view.scale, x: held.view.x + x, y: held.view.y + y },
        size,
        plan,
      ),
    );
  };

  const onPointerUp = (event: ReactPointerEvent<HTMLDivElement>) => {
    const held = drag.current;
    drag.current = null;
    setDragging(false);
    if (held && !held.moved) {
      const room = findRoom(event);
      setAnchor(room?.id ?? null);
      onPick(room?.group ?? null);
    }
  };

  const onPointerCancel = () => {
    drag.current = null;
    setDragging(false);
  };

  const pickedShape = shapes.find((shape) => shape.group === picked);
  const pickedBox =
    pickedShape &&
    ((anchor !== null && pickedShape.parts.get(anchor)) || pickedShape.label);

  return (
    <div
      ref={ref}
      className={classes([
        'RmhTavern__plan',
        dragging && 'RmhTavern__plan--dragged',
        !dragging && hovered !== null && 'RmhTavern__plan--pointed',
      ])}
      onPointerDown={onPointerDown}
      onPointerMove={onPointerMove}
      onPointerUp={onPointerUp}
      onPointerCancel={onPointerCancel}
      onPointerLeave={() => onHover(null)}
      onWheel={(event) =>
        zoom(event.deltaY > 0 ? 1 / ZOOM_STEP : ZOOM_STEP, getPoint(event))
      }
    >
      {!!view && !!size && (
        <>
          <div
            className={classes([
              'RmhTavern__planLayer',
              view.scale >= 1 && 'RmhTavern__planLayer--sharp',
            ])}
            style={{
              width: plan.width * TILE,
              height: plan.height * TILE,
              transform: `translate(${view.x}px, ${view.y}px) scale(${view.scale})`,
            }}
          >
            <PlanCanvas plan={plan} />
            <svg
              className="RmhTavern__planShapes"
              viewBox={`0 0 ${plan.width} ${plan.height}`}
            >
              {shapes.map((shape) => {
                const mark = marks.find((entry) => entry.group === shape.group);
                return (
                  <g
                    key={shape.group}
                    className={classes([
                      'RmhTavern__planRoom',
                      !!mark?.bad && 'RmhTavern__planRoom--bad',
                      shape.group === hovered && 'RmhTavern__planRoom--hovered',
                      shape.group === picked && 'RmhTavern__planRoom--picked',
                    ])}
                  >
                    <path className="RmhTavern__planFill" d={shape.fill} />
                    <path className="RmhTavern__planEdge" d={shape.edge} />
                  </g>
                );
              })}
            </svg>
          </div>
          {shapes.map((shape) => {
            const mark = marks.find((entry) => entry.group === shape.group);
            const box = toScreen(shape.label, view);
            const lit = shape.group === hovered || shape.group === picked;
            if (!mark || (!lit && box.right - box.left < LABEL_MIN_WIDTH)) {
              return null;
            }
            return (
              <div
                key={shape.group}
                className={classes([
                  'RmhTavern__planLabel',
                  mark.bad && 'RmhTavern__planLabel--bad',
                  mark.taken && 'RmhTavern__planLabel--taken',
                  lit && 'RmhTavern__planLabel--lit',
                ])}
                style={{
                  left: Math.round((box.left + box.right) / 2),
                  top: Math.round((box.top + box.bottom) / 2),
                }}
              >
                {mark.text}
              </div>
            );
          })}
          {!!pickedBox && !!children && (
            <div
              className="RmhTavern__planMenu"
              style={{
                width: MENU_WIDTH,
                ...placeMenu(toScreen(pickedBox, view), size),
              }}
              onPointerDown={(event) => event.stopPropagation()}
              onPointerMove={(event) => event.stopPropagation()}
              onPointerUp={(event) => event.stopPropagation()}
              onWheel={(event) => event.stopPropagation()}
            >
              {children}
            </div>
          )}
          <div
            className="RmhTavern__planTools"
            onPointerDown={(event) => event.stopPropagation()}
            onPointerUp={(event) => event.stopPropagation()}
          >
            <Button icon="plus" onClick={() => zoom(ZOOM_STEP)} />
            <Button icon="minus" onClick={() => zoom(1 / ZOOM_STEP)} />
            <Button
              icon="expand"
              tooltip={fitLabel}
              tooltipPosition="left"
              disabled={!chosenView}
              onClick={() => setChosenView(null)}
            />
          </div>
        </>
      )}
    </div>
  );
};
