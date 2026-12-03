const fs = require('fs');
const d = JSON.parse(fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8'));
const prj = d.project;
const objects = prj[3];

const catalog = [];
objects.forEach((obj, idx) => {
    const codeName = obj[0];
    const anims = obj[7] || [];
    const images = [];
    anims.forEach(a => {
        const frames = a[7] || [];
        frames.forEach(f => {
            if (f && f[0]) images.push(f[0]);
        });
    });
    if (images.length > 0) {
        catalog.push({
            index: idx,
            codeName: codeName,
            firstImage: images[0],
            allImages: images
        });
    }
});

console.log('Total cataloged objects:', catalog.length);
fs.writeFileSync('tests/c2_catalog.json', JSON.stringify(catalog, null, 2));

// Group by category based on filename
const categories = {};
catalog.forEach(item => {
    const fn = item.firstImage.replace('images/', '');
    let prefix = fn.split('-')[0].split('_')[0];
    if (fn.startsWith('b_')) prefix = 'building';
    else if (fn.startsWith('item_')) prefix = 'item';
    else if (fn.startsWith('char_') || fn.startsWith('hero_')) prefix = 'character';
    else if (fn.startsWith('zombie_') || fn.startsWith('infected_')) prefix = 'zombie';
    else if (fn.startsWith('car_') || fn.startsWith('vehicle_')) prefix = 'vehicle';
    else if (fn.startsWith('gui_') || fn.startsWith('ui_')) prefix = 'ui';
    else if (fn.startsWith('icon_')) prefix = 'icon';
    else if (fn.startsWith('effect_') || fn.startsWith('fx_')) prefix = 'effect';
    else prefix = 'other_' + prefix;
    
    if (!categories[prefix]) categories[prefix] = [];
    categories[prefix].push(item.firstImage);
});

for (let k in categories) {
    console.log(`Category "${k}": ${categories[k].length} objects, e.g.:`, categories[k].slice(0, 5));
}
