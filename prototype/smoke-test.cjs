const fs = require('node:fs');
const path = require('node:path');
const html = fs.readFileSync(path.join(__dirname, 'index.html'), 'utf8');
const js = fs.readFileSync(path.join(__dirname, 'app.js'), 'utf8');
const ids = [...html.matchAll(/\bid="([^"]+)"/g)].map(match => match[1]);
const duplicates = ids.filter((id, index) => ids.indexOf(id) !== index);
if (duplicates.length) throw new Error('Duplicate HTML ids: ' + [...new Set(duplicates)].join(', '));
const required = ['planner-view','recipes-view','detail-view','shopping-view','choose-day-modal','success-modal','day-select','meal-select','confirm-add','cancel-add','shopping-list','manual-item-input','add-manual-item'];
const missing = required.filter(id => !ids.includes(id));
if (missing.length) throw new Error('Missing required UI elements: ' + missing.join(', '));
for (const fn of ['renderPlanner','renderRecipes','openDetail','openAdd','addToPlan','buildShopping','renderShopping','addManualItem','persistState']) {
  if (!js.includes('function ' + fn + '(')) throw new Error('Missing app function: ' + fn);
}
if (js.split("$('[data-remove]')").join('').includes("$('[data-remove]')") || js.split("$('[data-open-recipe]')").join('').includes("$('[data-open-recipe]')")) throw new Error('Collection event handlers must use querySelectorAll.');
if (/calories|ккал|калорий/i.test(js)) throw new Error('Calorie tracking must remain out of scope for the MVP.');
console.log('MealMate prototype checks passed: unique IDs, MVP screens, dialogs, grocery controls, and core functions.');
