const fs = require('fs');
const d = JSON.parse(fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8'));
const prj = d.project;
console.log('Project array length:', prj.length);
// prj[2] is object types
const objectTypes = prj[2];
console.log('Object types count:', objectTypes ? objectTypes.length : 0);
if (objectTypes) {
    const names = objectTypes.map(o => o[0]);
    console.log('First 50 names:', names.slice(0, 50));
    console.log('Total names:', names.length);
    fs.writeFileSync('tests/all_obj_names.json', JSON.stringify(names, null, 2));
}
