const fs = require('fs');
const path = require('path');

function scanDir(dir) {
    let results = [];
    const files = fs.readdirSync(dir);
    for (const f of files) {
        const full = path.join(dir, f);
        const stat = fs.statSync(full);
        if (stat.isDirectory()) {
            results = results.concat(scanDir(full));
        } else if (f.endsWith('.tres')) {
            const content = fs.readFileSync(full, 'utf8');
            const mId = content.match(/\bid\s*=\s*(\d+)/);
            const mName = content.match(/\bitem_name\s*=\s*&?\"([^\"]+)\"/);
            if (mId) {
                results.push({
                    id: parseInt(mId[1]),
                    name: mName ? mName[1] : f,
                    file: path.relative('item', full)
                });
            }
        }
    }
    return results;
}

const allItems = scanDir('item/res');
allItems.sort((a, b) => a.id - b.id);
console.log('Total items found:', allItems.length);
allItems.forEach(it => {
    console.log(`[${it.id.toString().padStart(3, ' ')}] ${it.name} (${it.file})`);
});
