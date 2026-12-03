const fs = require('fs');

const dataStr = fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8');

// Search for object types or layout names
const jsonMatch = dataStr.match(/\"project\":\s*\[\s*\"([^\"]+)\"/);
console.log('Project name:', jsonMatch ? jsonMatch[1] : 'unknown');

// Find all object types / sprites
const objTypes = [];
const re = /\"name\":\s*\"([^\"]+)\"/g;
let m;
while ((m = re.exec(dataStr)) !== null) {
    if (m[1].startsWith('char_') || m[1].startsWith('b_') || m[1].startsWith('w_') || m[1].startsWith('item_') || m[1].startsWith('car_') || m[1].includes('secret') || m[1].includes('bunker') || m[1].includes('boat') || m[1].includes('island')) {
        objTypes.push(m[1]);
    }
}
console.log('Sample matched objects:', [...new Set(objTypes)].slice(0, 50));
