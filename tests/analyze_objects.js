const fs = require('fs');
const d = JSON.parse(fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8'));
const prj = d.project;
const objects = prj[3];
const objNames = objects.map(o => o[0]);
console.log('Total objects:', objNames.length);
console.log('Sample objects (0..30):', objNames.slice(0, 30));
fs.writeFileSync('tests/all_c2_objects.json', JSON.stringify(objNames, null, 2));

// Filter interesting names
const interesting = {
    cars: objNames.filter(n => typeof n === 'string' && (n.includes('car') || n.includes('vehicle') || n.includes('volga') || n.includes('drive'))),
    secrets: objNames.filter(n => typeof n === 'string' && (n.includes('secret') || n.includes('easter') || n.includes('bunker') || n.includes('monolith') || n.includes('plane') || n.includes('crash'))),
    characters: objNames.filter(n => typeof n === 'string' && (n.includes('char_') || n.includes('hero') || n.includes('survivor') || n.includes('player'))),
    items: objNames.filter(n => typeof n === 'string' && (n.startsWith('item_') || n.startsWith('w_') || n.startsWith('a_') || n.startsWith('f_'))),
    infected: objNames.filter(n => typeof n === 'string' && (n.includes('zombie') || n.includes('infected') || n.includes('screamer') || n.includes('crawler') || n.includes('hazmat') || n.includes('boss'))),
    interactive: objNames.filter(n => typeof n === 'string' && (n.includes('gate') || n.includes('fence') || n.includes('barricade') || n.includes('wire') || n.includes('trap') || n.includes('boat')))
};
console.log('CATEGORIES:', JSON.stringify(interesting, null, 2));
