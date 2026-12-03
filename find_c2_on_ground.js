const fs = require('fs');
const code = fs.readFileSync('sources/MiniDayZ-PC-main/minidayz_1.4.1/data.js', 'utf8');

const regex = /\["on_ground",[^\]]+\]/g;
let match;
const results = [];
while ((match = regex.exec(code)) !== null && results.length < 20) {
    results.push(match[0]);
}
console.log('Results:\n', results.join('\n'));
