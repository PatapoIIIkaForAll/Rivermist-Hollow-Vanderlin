import type { GuideStep } from './types';

const guide: Record<string, GuideStep[]> = {
  overview: [
    {
      target: '.RmhTavern__openToggle',
      title: 'Is the tavern open',
      text: 'An open tavern takes guests. Close it, and no new ones come, the shifts end, and those sitting idle leave. A padlock means the tavern is open but every front door is locked.',
    },
    {
      target: '.RmhTavern__day',
      title: 'Time',
      text: 'A new day starts at dawn: the town takes its tax, the hired hands get paid, the morning guest comes. Lodgers pay at dusk, and at nightfall the staff get paid for their shifts.',
    },
    {
      target: '.RmhTavern__kpis',
      title: 'In short',
      text: 'Money in the till, guests, the state of the rooms and your owner level.',
    },
    {
      target: "[data-guide='tasks']",
      title: 'To do',
      text: 'What needs attention right now, the most urgent on top. The arrow takes you where it can be dealt with.',
    },
    {
      target: "[data-guide='chronicle']",
      title: 'Chronicle',
      text: 'Everything that happened in the tavern. If the lines are struck through, a thief has been at the book and they cannot be trusted.',
    },
    {
      target: "[data-guide='cash']",
      title: 'Till',
      text: 'It pays wages and repairs. Only the owner can take money out, and anyone on the staff may put coins in: here or with a click on the ledger. Money from townsfolk counts as takings only up to the limit written under the sum. Money taken out and put back does not count as takings.',
      until: 'grades',
    },
    {
      target: "[data-guide='cash']",
      title: 'Till',
      text: 'It pays wages, repairs, upgrades and products. Only the owner can take money out, and anyone on the staff may put coins in: here or with a click on the ledger. Money from townsfolk counts as takings only up to the limit written under the sum. Money taken out and put back does not count as takings.',
      since: 'grades',
      until: 'gold',
    },
    {
      target: "[data-guide='cash']",
      title: 'Till',
      text: 'It pays wages, repairs, upgrades and products. Only the owner can take money out, and anyone on the staff may put coins in: here or with a click on the ledger. Money taken out and put back does not count as takings.',
      since: 'gold',
    },
    {
      target: "[data-guide='hall']",
      title: 'Who is in',
      text: 'The guests and what they are doing.',
      until: 'mood',
    },
    {
      target: "[data-guide='hall']",
      title: 'Who is in',
      text: 'The guests, what they are doing and how they feel.',
      since: 'mood',
    },
  ],
  guests: [
    {
      target: '.RmhTavern__kpi--action',
      title: 'Send for a guest',
      text: 'Twice a day a manager may send for a guest. They come to the nearest open door.',
    },
    {
      target: "[data-guide='orders']",
      title: 'Orders',
      text: 'Who asked for what and how long they will wait. A red frame means time is almost up. Put the order on the table in front of the guest or hand it over. A vagrant does not care what is poured or into what, while people of means expect a mug or a goblet.',
    },
    {
      target: "[data-guide='present']",
      title: 'Guests',
      text: 'Who is in the tavern now, where they sit and what they are doing.',
      until: 'mood',
    },
    {
      target: "[data-guide='present']",
      title: 'Guests',
      text: 'Mood decides how much a guest pays and whether they tip. Hover over the face to see why they feel that way.',
      since: 'mood',
    },
    {
      target: "[data-guide='regulars']",
      title: 'Regulars',
      text: 'A pleased guest may come back. They drop in once a day under the same name and ask for their favourite. Serve it, and the hearts grow; every third time they bring products. Leave them without their order, and the hearts shrink. When none are left, they will not come again.',
    },
    {
      target: "[data-guide='reviews']",
      title: 'Reviews',
      text: 'What guests say as they leave. The last twenty make up the rating, and it nudges the renown of the house up or down.',
      since: 'mood',
    },
    {
      target: "[data-guide='zones']",
      title: 'Where they may go',
      text: 'Close the bar, the tables, the terrace or the rooms, and guests will keep out. A shift cannot start in a closed part.',
    },
    {
      target: "[data-guide='lodging']",
      title: 'Lodgers',
      text: 'NPC guests rent no more than half of the rooms and pay at dusk: the bright squares are for them, the rest for players. To keep a room free, take its key out of the machine.',
    },
    {
      target: "[data-guide='kinds']",
      title: 'Who comes',
      text: 'Renown comes from your owner level, the best hall and the best room. The higher it is, the more often people with money drop in.',
      until: 'mood',
    },
    {
      target: "[data-guide='kinds']",
      title: 'Who comes',
      text: 'Renown comes from your owner level, the best hall, the best room and the reviews. The higher it is, the more often people with money drop in.',
      since: 'mood',
    },
  ],
  menu: [
    {
      target: '.RmhTavern__menuCard',
      title: 'Menu',
      text: 'Guests choose from here, and more often what is ready. While a section is empty, they ask for anything.',
    },
    {
      target: "[data-guide='places']",
      title: 'Places',
      text: 'How many lines are taken and how many there are. The higher your owner level, the more places you have and the less often guests ask for what is not listed. No shift starts while there are empty lines.',
    },
    {
      target: '.RmhTavern__dishPrice',
      title: 'Price',
      text: 'What the products cost on the market today, plus your markup. Click the price to change it. High prices annoy the guests, low ones please them.',
    },
    {
      target: "[data-guide='ready']",
      title: 'What is ready',
      text: 'Fills the empty lines with what is ready right now, the dearest first.',
    },
    {
      target: "[data-guide='markup']",
      title: 'Markup for everything',
      text: 'Changes the markup of the whole section at once.',
      since: 'mood',
    },
    {
      target: '.RmhTavern__catalogueTools',
      title: 'What can be served',
      text: 'Search by name. A click on a line adds it to the menu or takes it off.',
      until: 'kitchen',
    },
    {
      target: '.RmhTavern__catalogueTools',
      title: 'What can be served',
      text: 'Switch between the kitchen and the bar, or search by name. A click on a line adds it to the menu or takes it off.',
      since: 'kitchen',
    },
    {
      target: '.RmhTavern__tierHead',
      title: 'Tiers',
      text: 'The higher the tier, the wealthier the guest who will like it.',
    },
  ],
  shifts: [
    {
      target: '.RmhTavern__shiftCard',
      title: 'Shift',
      text: 'Fifteen minutes of work. Anyone on the staff may take any role. Guests come by the number of hands: one person on three shifts gets no more of them than on one. Fall behind, and the flow slows down.',
    },
    {
      target: '.RmhTavern__shiftRules',
      title: 'Rules',
      text: 'How long a shift lasts, how many guests there are at once and how long they will wait.',
      until: 'kitchen',
    },
    {
      target: '.RmhTavern__shiftRules',
      title: 'Rules',
      text: 'How long a shift lasts, how many guests there are at once and how long they will wait. A dish at a table needs a fork or a spoon.',
      since: 'kitchen',
    },
    {
      target: '.RmhTavern__shiftFoot',
      title: 'Start',
      text: 'Each shift opens once a day. If the button is grey, the reason is next to it. A shift counts if at least half of the orders were served, and only for those who worked at least half of it. The pay comes to the account in the evening.',
    },
  ],
  staff: [
    {
      target: '.RmhTavern__tabs',
      title: 'Who works here',
      text: 'People are other players. Hired hands are workers you took from the list or wrote in yourself. Looking for work shows who came today.',
    },
    {
      target: '.RmhTavern__wage',
      title: 'Wage',
      text: 'What the person gets from the till for every shift that counts. In the evening a share of the takings of those shifts is added.',
      until: 'commissions',
    },
    {
      target: '.RmhTavern__wage',
      title: 'Wage',
      text: 'What the person gets from the till for every shift that counts. In the evening a share of the takings of those shifts is added, and the tips for the orders of townsfolk.',
      since: 'commissions',
    },
    {
      target: '.RmhTavern__personActs',
      title: 'Rights',
      text: 'The crown makes a person a co-owner who can hire and take money. The red button dismisses.',
      until: 'grades',
    },
    {
      target: '.RmhTavern__personActs',
      title: 'Rights',
      text: 'The crown makes a person a co-owner who can hire, take money and upgrade rooms. The red button dismisses.',
      since: 'grades',
    },
    {
      target: "[data-guide='recruits']",
      title: 'Take someone on',
      text: 'Those who stand near you show up here. They get an offer and decide for themselves.',
    },
    {
      target: "[data-guide='handbook']",
      title: 'A copy of the book',
      text: "Once a day you may copy the innkeeper's handbook and give the copy to a worker. A stranger can read only its first chapter.",
    },
    {
      target: '.RmhTavern__hand',
      title: 'A hired hand',
      text: 'Stars are skill, the bar is strength. When it runs out, the worker goes to sleep and comes back alone.',
    },
    {
      target: '.RmhTavern__handActs',
      title: 'To work',
      text: 'The day is paid from the till in advance, then every morning. Two days without pay, and the worker leaves for good. Those you let go stay on the list and can be called again.',
    },
    {
      target: '.RmhTavern__places',
      title: 'Places',
      text: 'Stand where the worker should stand or sleep and press Here. The cross gives the choice back to them.',
    },
    {
      target: "[data-guide='create']",
      title: 'Write in your own',
      text: 'Make up a name, looks, a temper and a skill. The better they are, the more they cost.',
    },
  ],
  commissions: [
    {
      target: "[data-guide='town']",
      title: 'The town asks',
      text: 'Three requests a day. Make it yourself and hand it in: part of the reward goes to the till, part to you, with a sack of products on top.',
    },
    {
      target: "[data-guide='people']",
      title: 'The neighbours ask',
      text: 'Anyone can order food at the tavern board. They have already paid, and may leave a tip when they pick the order up. In the evening it goes to those who handed it in.',
    },
    {
      target: '.RmhTavern__commission .Button',
      title: 'Hand in',
      text: 'Take the finished thing in hand and press. A tray of dishes or a vessel with the drink will do too.',
    },
    {
      target: "[data-guide='sent']",
      title: 'Sent off',
      text: 'What has already left. The town took its duty.',
    },
  ],
  premises: [
    {
      target: "[data-guide='map']",
      title: 'Plan',
      text: 'Hold the left button to drag the plan, zoom with the wheel. Click a room and its menu opens beside it: repair or see what is inside.',
      until: 'grades',
    },
    {
      target: "[data-guide='map']",
      title: 'Plan',
      text: 'Hold the left button to drag the plan, zoom with the wheel. Click a room and its menu opens beside it: upgrade, repair or see what is inside.',
      since: 'grades',
    },
    {
      target: "[data-guide='legend']",
      title: 'Rooms on this floor',
      text: 'Hover to find a room on the plan. Click to choose it. Red marks rooms with broken or missing things, blood or bodies. Until it is cleared up, such a room does nothing.',
      until: 'grades',
    },
    {
      target: "[data-guide='legend']",
      title: 'Rooms on this floor',
      text: 'Hover to find a room on the plan. Click to choose it. Red marks rooms with broken or missing things, blood or bodies. Until it is cleared up, such a room does nothing and cannot be upgraded.',
      since: 'grades',
    },
  ],
  prestige: [
    {
      target: "[data-guide='level']",
      title: 'Owner level',
      text: 'It grows with everything the tavern has earned over all rounds and never drops. This round counts once it ends. Everything guests pay counts, and what townsfolk pay counts up to the limit written here. Every new level adds something new to the ledger.',
      until: 'gold',
    },
    {
      target: "[data-guide='level']",
      title: 'Owner level',
      text: 'It grows with everything the tavern has earned over all rounds and never drops. This round counts once it ends.',
      since: 'gold',
    },
    {
      target: "[data-guide='debt']",
      title: 'A tavern someone else built',
      text: 'You owe for the rooms you did not pay for, and part of the takings goes towards that debt. Until it is paid you gain no experience. If the tavern is better than your level, only part of the takings counts even after that.',
    },
    {
      target: "[data-guide='grades']",
      title: 'Saved upgrades',
      text: 'The first upgrade of each kind that you buy stays with you. Next round you can put it into any room once, for free.',
    },
    {
      target: "[data-guide='perks']",
      title: 'What a level gives',
      text: 'Your column is lit.',
    },
  ],
  stock: [
    {
      target: "[data-guide='goods']",
      title: 'Buying post',
      text: 'Bring food here and the town pays for it at once. A manager may buy it back for the kitchen.',
    },
  ],
  kegs: [
    {
      target: '.RmhTavern__facts',
      title: 'Store',
      text: 'Pour a bottle or a mug in. The town pays for alcohol, water is free. The staff buy drink back for less, and anyone may take water.',
    },
    {
      target: "[data-guide='kegs']",
      title: 'Kegs',
      text: 'Drag a keg here and press the button to hand it in. Drink is poured into a keg beside you or into an empty one from the store.',
    },
  ],
};

export default guide;
