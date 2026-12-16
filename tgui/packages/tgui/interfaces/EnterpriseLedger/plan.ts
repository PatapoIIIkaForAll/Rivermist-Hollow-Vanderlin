import type { FloorPlanData, RoomInfo } from './types';

export const TILE = 32;

const LOAD_ATTEMPTS = 5;
const LOAD_RETRY = 1000;
const PAINT_DELAY = 60;

export type Size = { width: number; height: number };
export type View = { scale: number; x: number; y: number };
export type Box = { left: number; top: number; right: number; bottom: number };

type Placed = { sprite: number; column: number; row: number };
type Picture = HTMLImageElement | HTMLCanvasElement;

const loadedImages = new Map<string, HTMLImageElement>();

export const clamp = (value: number, min: number, max: number) =>
  Math.min(Math.max(value, min), Math.max(min, max));

const getOrder = (plan: FloorPlanData) => {
  const order: Placed[] = [];
  plan.cells.forEach((cell, index) => {
    if (!cell) {
      return;
    }
    const column = index % plan.width;
    const row = Math.floor(index / plan.width);
    for (const look of cell) {
      for (const sprite of plan.looks[look - 1]) {
        order.push({ sprite: sprite - 1, column, row });
      }
    }
  });
  return order.sort((a, b) => {
    const first = plan.sprites[a.sprite];
    const second = plan.sprites[b.sprite];
    return first[3] - second[3] || first[4] - second[4];
  });
};

const getSource = (plan: FloorPlanData, sprite: number) => {
  const [icon, state, dir] = plan.sprites[sprite];
  const ref = Byond.iconRefMap?.[plan.icons[icon - 1]];
  return ref ? `${ref}?state=${state}&dir=${dir}&movement=false&frame=1` : null;
};

const tintImage = (image: HTMLImageElement, tint: string) => {
  const canvas = document.createElement('canvas');
  canvas.width = image.width;
  canvas.height = image.height;
  const context = canvas.getContext('2d');
  if (!context) {
    return image;
  }
  context.drawImage(image, 0, 0);
  context.globalCompositeOperation = 'multiply';
  context.fillStyle = tint;
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.globalCompositeOperation = 'destination-in';
  context.drawImage(image, 0, 0);
  return canvas;
};

const paint = (
  context: CanvasRenderingContext2D,
  plan: FloorPlanData,
  order: Placed[],
  pictures: (Picture | undefined)[],
) => {
  context.clearRect(0, 0, context.canvas.width, context.canvas.height);
  context.imageSmoothingEnabled = false;
  for (const { sprite, column, row } of order) {
    const picture = pictures[sprite];
    if (!picture) {
      continue;
    }
    const [, , , , , x = 0, y = 0, , alpha = 255, turn] = plan.sprites[sprite];
    const left = column * TILE + x;
    const bottom = (row + 1) * TILE - y;
    context.globalAlpha = alpha / 255;
    if (!turn) {
      context.drawImage(picture, left, bottom - picture.height);
      continue;
    }
    const [a, b, c, d, e, f] = turn;
    context.save();
    context.translate(left + picture.width / 2, bottom - picture.height / 2);
    context.transform(a, -d, -b, e, c, -f);
    context.drawImage(picture, -picture.width / 2, -picture.height / 2);
    context.restore();
  }
  context.globalAlpha = 1;
};

export const drawPlan = (canvas: HTMLCanvasElement, plan: FloorPlanData) => {
  const context = canvas.getContext('2d');
  if (!context) {
    return () => {};
  }
  const order = getOrder(plan);
  const pictures: (Picture | undefined)[] = [];
  const waiting = new Set<HTMLImageElement>();
  const timers = new Set<ReturnType<typeof setTimeout>>();
  let stopped = false;
  let queued = false;

  const queue = () => {
    if (queued || stopped) {
      return;
    }
    queued = true;
    const timer = setTimeout(() => {
      timers.delete(timer);
      queued = false;
      paint(context, plan, order, pictures);
    }, PAINT_DELAY);
    timers.add(timer);
  };

  const users = new Map<string, number[]>();
  plan.sprites.forEach((_, sprite) => {
    const source = getSource(plan, sprite);
    if (source) {
      users.set(source, [...(users.get(source) || []), sprite]);
    }
  });

  const use = (source: string, image: HTMLImageElement) => {
    for (const sprite of users.get(source) || []) {
      const tint = plan.sprites[sprite][7];
      pictures[sprite] = tint ? tintImage(image, tint) : image;
    }
    queue();
  };

  for (const source of users.keys()) {
    const known = loadedImages.get(source);
    if (known) {
      use(source, known);
      continue;
    }
    const image = new Image();
    let attempts = 0;
    waiting.add(image);
    image.onload = () => {
      waiting.delete(image);
      loadedImages.set(source, image);
      use(source, image);
    };
    image.onerror = () => {
      attempts += 1;
      if (attempts >= LOAD_ATTEMPTS) {
        waiting.delete(image);
        return;
      }
      const timer = setTimeout(() => {
        timers.delete(timer);
        image.src = `${source}&attempt=${attempts}`;
      }, LOAD_RETRY);
      timers.add(timer);
    };
    image.src = source;
  }

  return () => {
    stopped = true;
    for (const timer of timers) {
      clearTimeout(timer);
    }
    for (const image of waiting) {
      image.onload = null;
      image.onerror = null;
    }
  };
};

export type RoomShape = {
  group: number;
  box: Box;
  label: Box;
  fill: string;
  edge: string;
};

const growBox = (box: Box, column: number, row: number) => {
  box.left = Math.min(box.left, column);
  box.top = Math.min(box.top, row);
  box.right = Math.max(box.right, column + 1);
  box.bottom = Math.max(box.bottom, row + 1);
};

const emptyBox = (): Box => ({
  left: Infinity,
  top: Infinity,
  right: 0,
  bottom: 0,
});

export const getRoomShapes = (
  plan: FloorPlanData,
  rooms: RoomInfo[],
): RoomShape[] => {
  const groupOf = new Map(rooms.map((room) => [room.id, room.group]));
  const cellGroups = plan.owners.map((owner) => groupOf.get(owner));
  const shapes = new Map<number, RoomShape>();
  const parts = new Map<number, { cells: number; box: Box }>();
  const largest = new Map<number, number>();

  const at = (column: number, row: number) =>
    column < 0 || row < 0 || column >= plan.width || row >= plan.height
      ? undefined
      : cellGroups[row * plan.width + column];

  cellGroups.forEach((group, index) => {
    if (group === undefined) {
      return;
    }
    const column = index % plan.width;
    const row = Math.floor(index / plan.width);
    let shape = shapes.get(group);
    if (!shape) {
      shape = {
        group,
        box: emptyBox(),
        label: emptyBox(),
        fill: '',
        edge: '',
      };
      shapes.set(group, shape);
    }
    growBox(shape.box, column, row);
    shape.fill += `M${column} ${row}h1v1h-1z`;
    if (at(column, row - 1) !== group) {
      shape.edge += `M${column} ${row}h1`;
    }
    if (at(column, row + 1) !== group) {
      shape.edge += `M${column} ${row + 1}h1`;
    }
    if (at(column - 1, row) !== group) {
      shape.edge += `M${column} ${row}v1`;
    }
    if (at(column + 1, row) !== group) {
      shape.edge += `M${column + 1} ${row}v1`;
    }

    const owner = plan.owners[index];
    let part = parts.get(owner);
    if (!part) {
      part = { cells: 0, box: emptyBox() };
      parts.set(owner, part);
    }
    part.cells += 1;
    growBox(part.box, column, row);
    if (part.cells > (largest.get(group) || 0)) {
      largest.set(group, part.cells);
      shape.label = part.box;
    }
  });
  return [...shapes.values()];
};

export const getGroupAt = (
  plan: FloorPlanData,
  rooms: RoomInfo[],
  column: number,
  row: number,
) => {
  if (column < 0 || row < 0 || column >= plan.width || row >= plan.height) {
    return null;
  }
  const owner = plan.owners[row * plan.width + column];
  return rooms.find((room) => room.id === owner)?.group ?? null;
};
