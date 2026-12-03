const fs = require('fs');
const catalog = JSON.parse(fs.readFileSync('tests/c2_catalog.json', 'utf8'));

const keywords = ['mine', 'trap', 'pump', 'fuel', 'nvg', 'night', 'secret', 'bunker', 'boat', 'wire', 'fence', 'car', 'humvee', 'tank', 'radio', 'morphine', 'tetra', 'saline', 'heatpack'];

const results = {};
keywords.forEach(kw => {
    results[kw] = catalog.filter(c => c.firstImage.toLowerCase().includes(kw)).map(c => c.firstImage);
});

console.log('RESULTS:', JSON.stringify(results, null, 2));
