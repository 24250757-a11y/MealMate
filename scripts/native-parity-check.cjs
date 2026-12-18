const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const read = (relativePath) => fs.readFileSync(path.join(root, relativePath), 'utf8');
const store = read('MealMate/MealMateStore.swift');
const views = read('MealMate/ContentView.swift');
const prototype = read('prototype/app.js');
const tests = read('MealMateTests/MealMateStoreTests.swift');
const readme = read('README.md');
const pitch = read('docs/PITCH.md');

const nativeRecipes = [...store.matchAll(
  /Recipe\(\s*id: "([^"]+)", name: "([^"]+)", category: "([^"]+)",\s*minutes: (\d+), servings: (\d+),\s*description: "([^"]+)",/gs
)].map((match) => ({
  name: match[2],
  category: match[3],
  minutes: Number(match[4]),
  servings: Number(match[5]),
  description: match[6],
}));

const prototypeBlock = prototype.slice(
  prototype.indexOf('const recipes=['),
  prototype.indexOf('const days=')
);
const prototypeRecipes = [...prototypeBlock.matchAll(
  /\{id:\d+,name:'([^']+)',category:'([^']+)',time:(\d+),servings:(\d+),description:'([^']+)'/g
)].map((match) => ({
  name: match[1],
  category: match[2],
  minutes: Number(match[3]),
  servings: Number(match[4]),
  description: match[5],
}));

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

assert(nativeRecipes.length === 8, `Expected 8 native recipes, found ${nativeRecipes.length}`);
assert(prototypeRecipes.length === 8, `Expected 8 prototype recipes, found ${prototypeRecipes.length}`);

for (const expected of prototypeRecipes) {
  const actual = nativeRecipes.find((recipe) => recipe.name === expected.name);
  assert(actual, `Native catalogue is missing "${expected.name}"`);
  for (const field of ['category', 'minutes', 'servings', 'description']) {
    assert(
      actual[field] === expected[field],
      `Recipe "${expected.name}" differs in ${field}: prototype="${expected[field]}", native="${actual[field]}"`
    );
  }
}

for (const [label, condition] of [
  ['trimmed recipe search', views.includes('searchText.trimmingCharacters')],
  ['ingredient search', views.includes('recipe.ingredients.contains')],
  ['plan persistence', store.includes('defaults.set(data, forKey: planKey)')],
  ['shopping persistence', store.includes('defaults.set(data, forKey: shoppingKey)')],
  ['shopping source tracking', store.includes('sourceQuantities')],
  ['legacy shopping data decoding', store.includes('Older saved shopping entries')],
  ['removal of unused generated ingredients', store.includes('sourceQuantities.isEmpty && !$0.isManual')],
  ['direct deletion of any shopping item', views.includes('store.removeShoppingItem(item)') && store.includes('shoppingItems.remove(at: index)')],
  ['pitch linked from README', readme.includes('docs/PITCH.md')],
  ['pitch storyboard', pitch.includes('Сценарий видеопитча')],
]) {
  assert(condition, `Missing native project contract: ${label}`);
}

assert(!tests.includes('\\\\\\\\.'), 'Swift tests contain a double-escaped key path');

const testCount = [...tests.matchAll(/func test\w+\(/g)].length;
assert(testCount >= 13, `Expected at least 13 store tests, found ${testCount}`);

console.log(
  `MealMate checks passed: ${nativeRecipes.length} native recipes match the prototype; ${testCount} store tests are present; search, persistence, shopping synchronization and pitch contracts are present.`
);
