const fs = require("fs");
const text = fs.readFileSync("sources/MiniDayZ-PC-main/minidayz_1.4.1/c2runtime.js", "utf8");

// Search for bot_veteran or firearm pin on bot
const regex = /bot_veteran[a-zA-Z0-9_]*/gi;
const matches = [...new Set(text.match(regex) || [])];
console.log("Matches:", matches);
