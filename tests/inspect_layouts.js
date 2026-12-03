const fs = require('fs');
const d = JSON.parse(fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8'));
const prj = d.project;
console.log('prj[3][0]:', JSON.stringify(prj[3][0], null, 2));
console.log('prj[4][0] (layout 0 name):', prj[4][0][0]);
console.log('All layouts:', prj[4].map(l => l[0]));
