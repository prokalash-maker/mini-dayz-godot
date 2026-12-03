const fs = require('fs');
const d = JSON.parse(fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8'));
const prj = d.project;
prj.forEach((item, idx) => {
    if (Array.isArray(item)) {
        console.log(`prj[${idx}]: Array(len=${item.length}), sample:`, typeof item[0], item[0] ? (typeof item[0] === 'string' ? item[0] : (Array.isArray(item[0]) ? `Array(len=${item[0].length})` : item[0])) : null);
    } else {
        console.log(`prj[${idx}]:`, typeof item, item);
    }
});
